//
//  LibraryListCollectionViewController+DataLoading.swift
//  Kurozora
//
//  Created by Khoren Katklian on 19/04/2026.
//  Copyright © 2026 Kurozora. All rights reserved.
//

import KurozoraKit
import UIKit

extension LibraryListCollectionViewController {
	/// The active library status named for the active kind.
	var localizedLibraryStatus: String {
		switch self.libraryKind {
		case .shows:
			return self.libraryStatus.showStringValue
		case .literatures:
			return self.libraryStatus.literatureStringValue
		case .games:
			return self.libraryStatus.gameStringValue
		}
	}

	/// Whether the entries of the active kind are still loading.
	var isLoadingEntries: Bool {
		return self.viewedUser != nil && self.librarySnapshot?.kind != self.libraryKind
	}

	/// Switches the page to the given library kind.
	///
	/// - Parameter libraryKind: The library kind to show.
	func updateLibraryKind(_ libraryKind: LibraryKind) {
		if self.isViewLoaded, libraryKind != self.libraryKind {
			self.scrollOffsets[self.libraryKind] = self.collectionView.contentOffset
			self.pendingScrollOffset = self.scrollOffsets[libraryKind]
		}

		self.libraryKind = libraryKind

		switch self.viewMode {
		case .pages:
			let (sortType, sortOption) = UserSettings.librarySortTypes[libraryKind]?[self.libraryStatus] ?? (LibrarySortType.none, LibrarySortOption.none)
			self.libraryCellStyle = UserSettings.libraryCellStyle(for: libraryKind, status: self.libraryStatus)
			self.libraryColumnPreferences = UserSettings.libraryColumnPreferences(for: libraryKind, status: self.libraryStatus)
			self.libraryCompactTitleVisibility = UserSettings.libraryCompactTitleVisibility(for: libraryKind, status: self.libraryStatus)
			self.librarySortType = sortType
			self.librarySortTypeOption = sortOption
		case .list:
			let (sortType, sortOption) = UserSettings.libraryListSort(for: libraryKind)
			self.libraryCellStyle = UserSettings.libraryListCellStyle(for: libraryKind)
			self.libraryCompactTitleVisibility = UserSettings.libraryListCompactTitleVisibility(for: libraryKind)
			self.librarySortType = sortType
			self.librarySortTypeOption = sortOption
		}

		self.reloadEntries()

		guard self.isViewLoaded else { return }

		self.refreshTableHeader()
		self.collectionView.collectionViewLayout.invalidateLayout()
		self.configureEmptyDataView()
		self.applyEntries(reconfiguring: [])
	}

	/// Rebuilds the page's entries and sections from the library snapshot.
	func reloadEntries() {
		guard let librarySnapshot = self.librarySnapshot, librarySnapshot.kind == self.libraryKind else {
			self.entrySections = []
			self.entries = []
			return
		}

		switch self.viewMode {
		case .pages:
			let entries = librarySnapshot.entries(status: self.libraryStatus, sortType: self.librarySortType, sortOption: self.librarySortTypeOption)
			self.entrySections = [(status: self.libraryStatus, entries: entries)]
			self.entries = entries
		case .list:
			self.entrySections = LibraryStatus.all.compactMap { status in
				let entries = librarySnapshot.entries(status: status, sortType: self.librarySortType, sortOption: self.librarySortTypeOption)
				return entries.isEmpty ? nil : (status: status, entries: entries)
			}
			self.entries = self.entrySections.flatMap(\.entries)
		}
	}

	/// Applies the page's entries to the data source.
	///
	/// - Parameter trackableIDs: The trackable identifiers of the entries to reconfigure.
	func applyEntries(reconfiguring trackableIDs: Set<String>) {
		if !self.isViewingOtherUser {
			self.refreshSyncStatus()
		}

		self.updateSyncStatusVisibility()

		let isLoading = self.isLoadingEntries
		var itemSnapshot = NSDiffableDataSourceSnapshot<SectionLayoutKind, ItemKind>()

		switch self.viewMode {
		case .pages:
			itemSnapshot.appendSections([.main])
			itemSnapshot.appendItems(self.entries.map { ItemKind.entry($0.trackableID) }, toSection: .main)
		case .list:
			let collapsedStatuses = self.collapsedStatuses[self.libraryKind] ?? []

			for entrySection in self.entrySections {
				let section = SectionLayoutKind.status(entrySection.status)
				itemSnapshot.appendSections([section])

				if !collapsedStatuses.contains(entrySection.status) {
					itemSnapshot.appendItems(entrySection.entries.map { ItemKind.entry($0.trackableID) }, toSection: section)
				}
			}
		}

		let items = itemSnapshot.itemIdentifiers

		if !isLoading, self.appliedLibraryKind == self.libraryKind {
			let appliedItems = Set(self.dataSource.snapshot().itemIdentifiers)
			let currentItems = Set(items)
			let reconfiguredItems = trackableIDs
				.map { ItemKind.entry($0) }
				.filter { appliedItems.contains($0) && currentItems.contains($0) }

			itemSnapshot.reconfigureItems(reconfiguredItems)
			self.dataSource.apply(itemSnapshot, animatingDifferences: true)
		} else {
			self.dataSource.applySnapshotUsingReloadData(itemSnapshot)
		}

		self.appliedLibraryKind = isLoading ? nil : self.libraryKind
		self.totalLibraryItemsCount = self.entries.count

		if self.isPageVisible {
			self.delegate?.libraryListViewController(updateTotalCount: self.totalLibraryItemsCount)
		}

		if self.viewMode == .list {
			self.reconfigureStatusHeaders()
			self.delegate?.libraryListViewController(self, didUpdateSectionStatuses: self.entrySections.map(\.status))
		}

		self.restorePendingScrollOffset()

		self._prefersActivityIndicatorHidden = !isLoading
		self.toggleEmptyDataView()
	}

	/// Scrolls back to where the person left the active kind.
	func restorePendingScrollOffset() {
		guard
			let pendingScrollOffset = self.pendingScrollOffset,
			self.collectionView.window != nil,
			self.collectionView.bounds.height > 0.0,
			!self.isLoadingEntries,
			self.appliedLibraryKind == self.libraryKind
		else { return }

		self.pendingScrollOffset = nil

		self.collectionView.layoutIfNeeded()

		let adjustedContentInset = self.collectionView.adjustedContentInset
		let minimumOffsetY = -adjustedContentInset.top
		let maximumOffsetY = max(minimumOffsetY, self.collectionView.contentSize.height - self.collectionView.bounds.height + adjustedContentInset.bottom)

		self.didParkSyncStatus = true
		self.collectionView.contentOffset.y = min(max(pendingScrollOffset.y, minimumOffsetY), maximumOffsetY)
	}
}

// MARK: - Empty Data View
extension LibraryListCollectionViewController {
	/// Fades the empty-data view in or out based on whether the collection has any items.
	func toggleEmptyDataView() {
		if self.isLoadingEntries {
			self.collectionView.backgroundView?.alpha = 0
		} else if self.entries.isEmpty || self.viewedUser == nil {
			self.collectionView.backgroundView?.animateFadeIn()
		} else {
			self.collectionView.backgroundView?.animateFadeOut()
		}
	}

	/// Populates the empty-data view with a title, detail and optional sign-in action
	/// appropriate to the current library kind and signed-in state.
	override func configureEmptyDataView() {
		let titleString: String
		var subtitleString: String
		let image: UIImage
		let buttonTitle: String
		let buttonAction: (() -> Void)?
		let libraryStatus: String

		switch self.libraryKind {
		case .shows:
			libraryStatus = self.libraryStatus.showStringValue
			titleString = L10n.noItemsTitle(L10n.shows)
			subtitleString = if self.viewedUser == User.current {
				L10n.addItemToList(L10n.show.lowercased(with: .current), libraryStatus.lowercased())
			} else {
				L10n.userHasNoInList(self.viewedUser?.attributes.username ?? "", L10n.shows.lowercased(with: .current), libraryStatus.lowercased())
			}
			image = .Empty.libraryAnime
		case .literatures:
			libraryStatus = self.libraryStatus.literatureStringValue
			titleString = L10n.noItemsTitle(L10n.literatures)
			subtitleString = if self.viewedUser == User.current {
				L10n.addItemToList(L10n.literature.lowercased(with: .current), libraryStatus.lowercased())
			} else {
				L10n.userHasNoInList(self.viewedUser?.attributes.username ?? "", L10n.literatures.lowercased(with: .current), libraryStatus.lowercased())
			}
			image = .Empty.libraryManga
		case .games:
			libraryStatus = self.libraryStatus.gameStringValue
			titleString = L10n.noItemsTitle(L10n.games)
			subtitleString = if self.viewedUser == User.current {
				L10n.addItemToList(L10n.game.lowercased(with: .current), libraryStatus.lowercased())
			} else {
				L10n.userHasNoInList(self.viewedUser?.attributes.username ?? "", L10n.games.lowercased(with: .current), libraryStatus.lowercased())
			}
			image = .Empty.libraryGame
		}

		if self.viewMode == .list {
			subtitleString = ""
		}

		if self.viewedUser == nil {
			subtitleString = L10n.librarySignedOutDetail
			buttonTitle = L10n.signIn
			buttonAction = {
				let signInTableViewController = SignInTableViewController()
				let kNavigationController = KNavigationController(rootViewController: signInTableViewController)
				self.present(kNavigationController, animated: true)
			}
		} else {
			buttonTitle = ""
			buttonAction = nil
		}

		self.emptyBackgroundView.configureImageView(image: image)
		self.emptyBackgroundView.configureLabels(title: titleString, detail: subtitleString)
		self.emptyBackgroundView.configureButton(title: buttonTitle, handler: buttonAction)

		self.collectionView.backgroundView?.alpha = 0
	}

	/// Enables or disables the pull-to-refresh control based on the signed-in state.
	func enableRefreshControl() {
		self._prefersRefreshControlDisabled = self.viewedUser == nil
	}
}
