//
//  LibraryViewController+Actions.swift
//  Kurozora
//
//  Created by Khoren Katklian on 19/04/2026.
//  Copyright © 2026 Kurozora. All rights reserved.
//

import KurozoraKit
import UIKit

extension LibraryViewController {
	/// Enables or disables the navigation bar items in response to the current sign-in state.
	func enableActions() {
		self.moreBarButtonItem.menu = self.viewedUser?.makeLibraryContextMenu(in: self, userInfo: [
			"includeUser": self.user != nil,
			"index": self.currentIndex,
			"libraryKind": self.libraryKind.rawValue,
		], sourceView: nil, barButtonItem: self.moreBarButtonItem)
		self.populateSortActions()

		if self.viewedUser == nil {
			self.toolbar.isHidden = true

			self.navigationItem.rightBarButtonItems = nil
			self.navigationItem.leftBarButtonItems = nil
		} else if self.viewedUser != User.current {
			self.toolbar.isHidden = false

			self.navigationItem.rightBarButtonItems = [
				self.moreBarButtonItem
			]

			self.navigationItem.leftItemsSupplementBackButton = true
			self.navigationItem.leftBarButtonItems = [
				self.sortTypeBarButtonItem
			]
		} else {
			self.toolbar.isHidden = false

			var rightItems: [UIBarButtonItem] = []

			if let profileBarButtonItem = self.profileBarButtonItem {
				rightItems.append(profileBarButtonItem)
			}

			rightItems.append(self.moreBarButtonItem)
			self.navigationItem.rightBarButtonItems = rightItems

			self.navigationItem.leftItemsSupplementBackButton = true
			self.navigationItem.leftBarButtonItems = [
				self.sortTypeBarButtonItem,
				self.searchBarButtonItem
			]
		}
	}

	/// Presents a search screen locked to the library scope as a sheet.
	func presentLibrarySearch() {
		Task { [weak self] in
			guard let self = self else { return }
			let signedIn = await WorkflowController.shared.isSignedIn(on: self)
			guard signedIn else { return }

			let searchResultsCollectionViewController = SearchResultsCollectionViewController()
			searchResultsCollectionViewController.searchViewKind = .library

			let kNavigationController = KNavigationController(rootViewController: searchResultsCollectionViewController)
			kNavigationController.modalPresentationStyle = .pageSheet
			self.present(kNavigationController, animated: true)
		}
	}

	/// Rebuilds the layout menu so that its checkmarks reflect the currently visible page's persisted cell style.
	///
	/// - Parameter index: The index of the status page whose layout menu should be shown.
	func updateLayoutMenuAction(for index: Int?) {
		guard let index = index, let viewedUser = self.viewedUser else { return }

		self.moreBarButtonItem.menu = viewedUser.makeLibraryContextMenu(in: self, userInfo: [
			"includeUser": self.user != nil,
			"index": index,
			"libraryKind": self.libraryKind.rawValue,
		], sourceView: nil, barButtonItem: self.moreBarButtonItem)
	}

	/// Updates the sort button's title and icon so they describe the active sort selection.
	///
	/// - Parameters:
	///    - sortType: The sort type currently in effect.
	///    - option: The sort option that refines the sort type.
	func updateSortTypeBarButtonItem(sortType: LibrarySortType, option: LibrarySortOption) {
		self.sortTypeBarButtonItem.title = L10n.sortingBy(sortType.stringValue, option: option.stringValue)
		self.sortTypeBarButtonItem.image = sortType == .none
			? UIImage(systemName: "line.3.horizontal.decrease.circle")
			: UIImage(systemName: "line.3.horizontal.decrease.circle.fill")
	}

	/// Pushes the given column preferences into the currently visible library status page.
	///
	/// - Parameter preferences: The updated column preferences to apply and persist.
	func applyColumnPreferencesToCurrentSection(_ preferences: LibraryColumnPreferences) {
		guard let currentSection = self.currentViewController as? LibraryListCollectionViewController else {
			return
		}

		currentSection.applyColumnPreferences(preferences, reloadVisibleRows: true)
	}

	/// Pushes the given compact-layout title visibility into the currently visible library status page.
	///
	/// - Parameter visibility: The updated compact-layout title visibility to apply and persist.
	func applyCompactTitleVisibilityToCurrentSection(_ visibility: LibraryCompactTitleVisibility) {
		guard let currentSection = self.currentViewController as? LibraryListCollectionViewController else {
			return
		}

		currentSection.applyCompactTitleVisibility(visibility)
	}

	/// Rebuilds the more-button's menu so its checkmarks reflect the latest column preferences.
	func refreshMoreButtonMenu() {
		self.updateLayoutMenuAction(for: self.currentIndex)
	}

	/// Changes the layout of the currently visible library status page.
	///
	/// - Parameter libraryCellStyle: The newly selected ``LibraryCellStyle``.
	func changeLayout(to libraryCellStyle: LibraryCellStyle) {
		guard let currentSection = self.currentViewController as? LibraryListCollectionViewController else { return }

		currentSection.libraryCellStyle = libraryCellStyle
		currentSection.persistLibraryCellStyle()

		self.updateLayoutMenuAction(for: self.currentIndex)

		UIView.animate(withDuration: 0.2) {
			currentSection.collectionView.reloadData()
		}
	}

	/// Rebuilds the sort menu, reflecting the sort value reported by the data source.
	func populateSortActions() {
		var menuItems: [UIMenuElement] = []

		LibrarySortType.all.forEach { [weak self] sortType in
			guard let self = self else {
				return
			}

			var subMenuItems: [UIAction] = []
			let sortTypeSelected = self.libraryViewControllerDataSource?.sortValue() == sortType

			for option in sortType.optionValue {
				let sortOptionSelected = self.libraryViewControllerDataSource?.sortOptionValue() == option
				let actionIsOn = sortTypeSelected && sortOptionSelected

				let action = UIAction(title: option.stringValue, image: option.imageValue, state: actionIsOn ? .on : .off) { _ in
					self.libraryViewControllerDelegate?.sortLibrary(by: sortType, option: option)
					self.populateSortActions()
				}
				subMenuItems.append(action)
			}

			let submenu = UIMenu(title: sortType.stringValue, image: sortType.imageValue, children: subMenuItems)
			menuItems.append(submenu)
		}

		if let sortValue = self.libraryViewControllerDataSource?.sortValue(), sortValue != .none {
			let stopSortingAction = UIAction(title: L10n.stopSorting, image: UIImage(systemName: "xmark.circle.fill"), attributes: .destructive) { [weak self] _ in
				guard let self = self else {
					return
				}

				self.libraryViewControllerDelegate?.sortLibrary(by: .none, option: .none)
				self.populateSortActions()
			}
			let stopSortingMenu = UIMenu(title: "", options: .displayInline, children: [stopSortingAction])

			menuItems.append(stopSortingMenu)
		}

		self.sortTypeBarButtonItem.menu = UIMenu(title: "", children: menuItems)
	}

	#if targetEnvironment(macCatalyst)
	/// Scrolls the pager to the page chosen from the Touch Bar tab picker.
	///
	/// - Parameter touchBarItem: The picker that emitted the selection change.
	@objc func goToSelectedView(_ touchBarItem: NSPickerTouchBarItem) {
		self.scrollToPage(at: touchBarItem.selectedIndex, animated: true)
	}
	#endif

	/// Handles selection changes in the library-kind segmented control.
	///
	/// - Parameter libraryKind: The newly selected library kind.
	func libraryKindSegmentedControlDidChange(to libraryKind: LibraryKind) {
		let previousLibraryKind = self.libraryKind
		self.libraryKind = libraryKind

		if self.user == nil {
			UserSettings.set(libraryKind.rawValue, forKey: .libraryKind)
		}

		self.updateSectionIndexScrubberSections()

		let viewMode = self.viewedUser != nil ? self.viewMode : .pages

		if viewMode != self.appliedViewMode {
			self.retainScrollOffsets(of: previousLibraryKind)
			self.reloadData()
		} else {
			self.reloadPillBarTitles()

			for viewController in self.viewControllers {
				guard let libraryListCollectionViewController = viewController as? LibraryListCollectionViewController else { continue }
				libraryListCollectionViewController.updateLibraryKind(libraryKind)
			}
		}

		self.loadLibrarySnapshot()
		self.populateSortActions()
		self.refreshMoreButtonMenu()
	}

	/// Switches the active kind to the given view mode.
	///
	/// - Parameter viewMode: The view mode to show.
	func changeViewMode(to viewMode: LibraryViewMode) {
		guard viewMode != self.appliedViewMode else { return }

		UserSettings.setLibraryViewMode(viewMode, for: self.libraryKind)
		self.retainScrollOffsets(of: self.libraryKind)
		self.reloadData()

		#if targetEnvironment(macCatalyst)
		self.touchBar = nil
		#endif
	}

	/// Keeps the scroll offsets of the current pages for the pages that replace them.
	///
	/// - Parameter libraryKind: The library kind the current pages show.
	func retainScrollOffsets(of libraryKind: LibraryKind) {
		for viewController in self.viewControllers {
			guard let libraryListCollectionViewController = viewController as? LibraryListCollectionViewController else { continue }

			var scrollOffsets = libraryListCollectionViewController.scrollOffsets

			if libraryListCollectionViewController.isViewLoaded {
				scrollOffsets[libraryKind] = libraryListCollectionViewController.collectionView.contentOffset
			}

			self.retainedScrollOffsets[libraryListCollectionViewController.scrollRetentionKey] = scrollOffsets
		}
	}

	/// Shows the statuses of the active kind in the section index.
	func updateSectionIndexScrubberSections() {
		self.sectionIndexScrubber.setSections(
			images: LibraryStatus.all.map { $0.image(for: self.libraryKind) },
			titles: LibraryStatus.all.map { $0.stringValue(for: self.libraryKind) }
		)
	}
}

// MARK: - Library Entries
extension LibraryViewController {
	/// Replaces the entry provider with one for the viewed user and loads the active kind.
	func reloadEntryProvider() {
		self.librarySnapshot = nil
		self.pushLibrarySnapshot(nil)

		guard let viewedUser = self.viewedUser else {
			self.entryProvider = nil
			return
		}

		let entryProvider = LibraryEntryProvider(user: viewedUser)
		entryProvider.onChange = { [weak self, weak entryProvider] snapshot in
			guard let self, let entryProvider else { return }
			self.applyLibrarySnapshot(snapshot, from: entryProvider)
		}
		self.entryProvider = entryProvider

		self.loadLibrarySnapshot()
	}

	/// Loads the entries of the active kind and pushes them to every page.
	func loadLibrarySnapshot() {
		guard let entryProvider = self.entryProvider else { return }
		let libraryKind = self.libraryKind

		Task { [weak self] in
			let snapshot: LibraryEntrySnapshot

			do {
				snapshot = try await entryProvider.snapshot(for: libraryKind)
			} catch {
				print("Library load failed: \(error.localizedDescription)")
				snapshot = LibraryEntrySnapshot(kind: libraryKind, entries: [])
			}

			self?.applyLibrarySnapshot(snapshot, from: entryProvider)
		}
	}

	/// Stores the given snapshot and pushes it to every page.
	///
	/// - Parameters:
	///    - snapshot: The snapshot to apply.
	///    - entryProvider: The provider the snapshot came from.
	private func applyLibrarySnapshot(_ snapshot: LibraryEntrySnapshot, from entryProvider: LibraryEntryProvider) {
		guard entryProvider === self.entryProvider, snapshot.kind == self.libraryKind else { return }

		self.librarySnapshot = snapshot
		self.pushLibrarySnapshot(snapshot)
	}

	/// Hands the given snapshot to every page.
	///
	/// - Parameter snapshot: The snapshot to hand over.
	private func pushLibrarySnapshot(_ snapshot: LibraryEntrySnapshot?) {
		for viewController in self.viewControllers {
			guard let libraryListCollectionViewController = viewController as? LibraryListCollectionViewController else { continue }
			libraryListCollectionViewController.librarySnapshot = snapshot
		}
	}
}

// MARK: - LibraryListViewControllerDelegate
extension LibraryViewController: LibraryListViewControllerDelegate {
	func libraryListViewController(updateSortWith sortType: LibrarySortType, sortOption: LibrarySortOption) {
		self.updateSortTypeBarButtonItem(sortType: sortType, option: sortOption)
	}

	func libraryListViewController(updateTotalCount totalCount: Int) {
		self.lastReportedTotalCount = totalCount
		self.updateNavigationSubtitle()
	}

	func libraryListViewControllerDidRequestRefresh(_ viewController: LibraryListCollectionViewController) async {
		await self.entryProvider?.refresh(kind: self.libraryKind)
	}

	func libraryListViewController(_ viewController: LibraryListCollectionViewController, didUpdateSectionStatuses statuses: [LibraryStatus]) {
		guard self.appliedViewMode == .list else { return }

		let indices = statuses.compactMap { LibraryStatus.all.firstIndex(of: $0) }
		self.sectionIndexScrubber.setEnabledIndices(Set(indices))
	}

	/// Renders the item count as the navigation subtitle.
	func updateNavigationSubtitle() {
		let syncProgress = LibrarySyncProgress.shared
		let isOwnLibrary = self.viewedUser == User.current
		let syncingCount = isOwnLibrary && syncProgress.isSyncing ? (syncProgress.expectedCount ?? syncProgress.appliedCount) : 0
		let totalCount = self.lastReportedTotalCount

		if #available(iOS 26.0, macOS 26.0, tvOS 26.0, visionOS 26.0, watchOS 9.0, *) {
			if syncingCount > 0 {
				self.navigationItem.subtitle = L10n.syncingItemsCount(syncingCount)
			} else {
				self.navigationItem.subtitle = L10n.itemsCount(totalCount)
			}
		} else {
			if syncingCount > 0 {
				self.navigationItem.title = "\(L10n.library) (\(L10n.syncingItemsCount(syncingCount)))"
			} else {
				self.navigationItem.title = "\(L10n.library) (\(totalCount))"
			}
		}
	}

	/// Presents the offline settings.
	func presentOfflineSettings() {
		let offlineSettingsViewController = OfflineSettingsTableViewController()
		let navigationController = KNavigationController(rootViewController: offlineSettingsViewController)
		navigationController.modalPresentationStyle = .formSheet

		self.present(navigationController, animated: true)
	}
}
