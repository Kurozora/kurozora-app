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
		let (sortType, sortOption) = UserSettings.librarySortTypes[libraryKind]?[self.libraryStatus] ?? (LibrarySortType.none, LibrarySortOption.none)

		self.libraryKind = libraryKind
		self.libraryCellStyle = UserSettings.libraryCellStyle(for: libraryKind, status: self.libraryStatus)
		self.libraryColumnPreferences = UserSettings.libraryColumnPreferences(for: libraryKind, status: self.libraryStatus)
		self.libraryCompactTitleVisibility = UserSettings.libraryCompactTitleVisibility(for: libraryKind, status: self.libraryStatus)
		self.librarySortType = sortType
		self.librarySortTypeOption = sortOption
		self.entries = self.makeEntries()

		guard self.isViewLoaded else { return }

		self.refreshTableHeader()
		self.collectionView.collectionViewLayout.invalidateLayout()
		self.configureEmptyDataView()
		self.applyEntries(reconfiguring: [])
	}

	/// Returns the entries of the page in display order.
	///
	/// - Returns: The sorted entries of the page's status.
	func makeEntries() -> [LibraryEntryProjection] {
		guard let librarySnapshot = self.librarySnapshot, librarySnapshot.kind == self.libraryKind else { return [] }
		return librarySnapshot.entries(status: self.libraryStatus, sortType: self.librarySortType, sortOption: self.librarySortTypeOption)
	}

	/// Applies the page's entries to the data source.
	///
	/// - Parameter trackableIDs: The trackable identifiers of the entries to reconfigure.
	func applyEntries(reconfiguring trackableIDs: Set<String>) {
		let isLoading = self.isLoadingEntries
		let items = self.entries.map { ItemKind.entry($0.trackableID) }

		var itemSnapshot = NSDiffableDataSourceSnapshot<SectionLayoutKind, ItemKind>()
		itemSnapshot.appendSections([.main])
		itemSnapshot.appendItems(items, toSection: .main)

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

		if !self.isViewingOtherUser {
			self.refreshSyncStatus()
		}

		self._prefersActivityIndicatorHidden = !isLoading
		self.toggleEmptyDataView()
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
