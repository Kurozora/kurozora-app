//
//  LibraryViewController+EditMode.swift
//  Kurozora
//
//  Created by Khoren Katklian on 27/04/2026.
//  Copyright © 2026 Kurozora. All rights reserved.
//

import KurozoraKit
import UIKit

extension LibraryViewController {
	// MARK: - Properties
	/// A boolean value that indicates whether the batch toolbar items should be visually clustered.
	private var shouldClusterBatchToolbarItems: Bool {
		return self.traitCollection.horizontalSizeClass == .regular
	}

	// MARK: - View
	override func setEditing(_ editing: Bool, animated: Bool) {
		super.setEditing(editing, animated: animated)

		(self.currentViewController as? LibraryListCollectionViewController)?.setEditing(editing, animated: animated)

		if editing {
			self.enterBatchEditChrome(animated: animated)
		} else {
			self.exitBatchEditChrome(animated: animated)
		}
	}

	// MARK: - Chrome
	/// Activates the batch-edit chrome.
	///
	/// Saves the current bar items, swaps in select-all, cancel and overflow controls, hides
	/// the kind toolbar and tab bar, and reveals the bottom toolbar populated with batch actions.
	///
	/// - Parameter animated: A boolean value that indicates whether the chrome change is animated.
	func enterBatchEditChrome(animated: Bool) {
		guard !self.batchEditChromeIsActive else { return }
		self.batchEditChromeIsActive = true

		self.savedRightBarButtonItems = self.navigationItem.rightBarButtonItems
		self.savedLeftBarButtonItems = self.navigationItem.leftBarButtonItems

		self.refreshSelectAllBarButtonItem(allSelected: false, hasItems: (self.currentViewController as? LibraryListCollectionViewController)?.totalLibraryItemsCount ?? 0 > 0)
		self.navigationItem.leftBarButtonItems = [self.selectAllBarButtonItem]
		self.navigationItem.rightBarButtonItems = [self.cancelEditingBarButtonItem, self.batchOverflowBarButtonItem]

		self.toolbar.isHidden = true
		self.bar.isHidden = true
		self.bar.isUserInteractionEnabled = false
		self.isScrollEnabled = false

		if !(self.tabBarController?.tabBar.isHidden ?? true) {
			self.didHideTabBarForEdit = true
			if #available(iOS 18.0, *) {
				self.tabBarController?.setTabBarHidden(true, animated: animated)
			} else {
				self.tabBarController?.tabBar.isHidden = true
				self.view.setNeedsLayout()
				self.view.layoutIfNeeded()
			}
		}

		self.toolbarItems = self.makeBatchToolbarItems()
		self.refreshBatchActionToolbar(selectedIndexPaths: [])
		self.navigationController?.setToolbarHidden(false, animated: animated)
		self.applyEditModeContentInsets(active: true)
	}

	/// Deactivates the batch-edit chrome.
	///
	/// Restores the saved bar items, re-shows the kind toolbar and tab bar, and hides the
	/// bottom toolbar.
	///
	/// - Parameter animated: A boolean value that indicates whether the chrome change is animated.
	func exitBatchEditChrome(animated: Bool) {
		guard self.batchEditChromeIsActive else { return }
		self.batchEditChromeIsActive = false

		self.navigationItem.leftBarButtonItems = self.savedLeftBarButtonItems
		self.navigationItem.rightBarButtonItems = self.savedRightBarButtonItems

		self.toolbar.isHidden = (self.viewedUser == nil)
		self.bar.isHidden = false
		self.bar.isUserInteractionEnabled = true
		self.isScrollEnabled = true

		if self.didHideTabBarForEdit {
			self.didHideTabBarForEdit = false

			if #available(iOS 18.0, *) {
				self.tabBarController?.setTabBarHidden(false, animated: animated)
			} else {
				self.tabBarController?.tabBar.isHidden = false
				self.view.setNeedsLayout()
				self.view.layoutIfNeeded()
			}
		}

		self.navigationController?.setToolbarHidden(true, animated: animated)
		self.toolbarItems = nil
		self.applyEditModeContentInsets(active: false)
	}

	/// Updates each list page's content insets to reflect which bars are visible.
	///
	/// - Parameter active: A boolean value that indicates whether the batch-edit chrome is active.
	private func applyEditModeContentInsets(active: Bool) {
		let topInset: CGFloat = active ? 0.0 : 50.0
		let bottomInset: CGFloat = active ? 0.0 : 60.0

		for viewController in self.viewControllers {
			guard let listViewController = viewController as? LibraryListCollectionViewController else { continue }
			listViewController.collectionView.contentInset.top = topInset
			listViewController.collectionView.contentInset.bottom = bottomInset
			listViewController.collectionView.scrollIndicatorInsets = listViewController.collectionView.contentInset
		}
	}

	/// Returns the bar button items that populate the bottom toolbar in batch-edit mode.
	///
	/// The layout adapts to the horizontal size class: regular widths cluster the actions
	/// around a centered count label, while compact widths spread them across the toolbar.
	///
	/// - Returns: An ordered list of bar button items including flexible spacers.
	func makeBatchToolbarItems() -> [UIBarButtonItem] {
		let countItem = UIBarButtonItem(customView: self.selectionCountLabel)
		if #available(iOS 26.0, macOS 26.0, tvOS 26.0, visionOS 26.0, watchOS 26.0, *) {
			countItem.hidesSharedBackground = true
		}

		if self.shouldClusterBatchToolbarItems {
			return [
				.flexibleSpace(),
				self.statusBatchBarButtonItem,
				countItem,
				self.deleteBatchBarButtonItem,
				.flexibleSpace(),
			]
		}

		return [
			self.statusBatchBarButtonItem,
			.flexibleSpace(),
			countItem,
			.flexibleSpace(),
			self.deleteBatchBarButtonItem,
		]
	}

	/// Updates the select-all bar button item's title, action and enabled state.
	///
	/// - Parameters:
	///    - allSelected: A boolean value that indicates whether every item is selected.
	///    - hasItems: A boolean value that indicates whether the current page has any selectable items.
	private func refreshSelectAllBarButtonItem(allSelected: Bool, hasItems: Bool) {
		self.selectAllBarButtonItem.title = allSelected ? L10n.deselectAll : L10n.selectAll
		self.selectAllBarButtonItem.isEnabled = hasItems
		self.selectAllBarButtonItem.primaryAction = UIAction(title: self.selectAllBarButtonItem.title ?? "") { [weak self] _ in
			guard let currentSection = self?.currentViewController as? LibraryListCollectionViewController else { return }
			if allSelected {
				currentSection.deselectAllVisibleItems()
			} else {
				currentSection.selectAllItems()
			}
		}
	}

	// MARK: - Selection observation
	/// Refreshes the batch toolbar and select-all control to reflect the current selection.
	///
	/// - Parameters:
	///    - viewController: The list whose selection changed.
	///    - selectedIndexPaths: The set of currently-selected index paths.
	func libraryListViewController(_ viewController: LibraryListCollectionViewController, didUpdateSelection selectedIndexPaths: [IndexPath]) {
		guard self.batchEditChromeIsActive else { return }

		self.refreshBatchActionToolbar(selectedIndexPaths: selectedIndexPaths)

		let itemCount = viewController.entries.count
		let allSelected = itemCount > 0 && selectedIndexPaths.count >= itemCount
		self.refreshSelectAllBarButtonItem(allSelected: allSelected, hasItems: itemCount > 0)
	}

	// MARK: - Toolbar verbs
	/// Updates the count label and rebuilds the menus on the batch toolbar items.
	///
	/// - Parameter selectedIndexPaths: The set of currently-selected index paths.
	private func refreshBatchActionToolbar(selectedIndexPaths: [IndexPath]) {
		let count = selectedIndexPaths.count
		let hasSelection = count > 0

		self.selectionCountLabel.text = hasSelection ? L10n.itemsSelected(count) : L10n.selectItems

		self.statusBatchBarButtonItem.isEnabled = hasSelection
		self.deleteBatchBarButtonItem.isEnabled = hasSelection
		self.batchOverflowBarButtonItem.isEnabled = hasSelection

		guard let currentSection = self.currentViewController as? LibraryListCollectionViewController else {
			return
		}

		let selectedEntries = selectedIndexPaths.compactMap { currentSection.projection(at: $0) }

		self.statusBatchBarButtonItem.menu = self.makeBatchStatusMenu(selectedEntries: selectedEntries)
		self.batchOverflowBarButtonItem.menu = self.makeBatchOverflowMenu(selectedEntries: selectedEntries)
		self.deleteBatchBarButtonItem.menu = self.makeBatchDeleteMenu(selectedEntries: selectedEntries)
	}

	/// Returns the overflow menu containing the favorite, reminder and hide toggles.
	///
	/// - Parameter selectedEntries: The selected entries.
	///
	/// - Returns: A menu with one element per available batch action.
	private func makeBatchOverflowMenu(selectedEntries: [LibraryEntryProjection]) -> UIMenu {
		let anyUnfavorited = selectedEntries.contains { !$0.isFavorited }
		let favoriteTrackableIDs = selectedEntries.filter { $0.isFavorited != anyUnfavorited }.map(\.trackableID)
		let favoriteTitle = anyUnfavorited ? L10n.favorite : L10n.unfavorite
		let favoriteImage = UIImage(systemName: anyUnfavorited ? "heart" : "heart.slash")
		let favoriteAction = UIAction(title: favoriteTitle, image: favoriteImage) { [weak self] _ in
			self?.performBatchFavoriteUpdate(trackableIDs: favoriteTrackableIDs, favorited: anyUnfavorited)
		}

		var children: [UIMenuElement] = [favoriteAction]

		if self.libraryKind == .shows {
			let anyUnreminded = selectedEntries.contains { !$0.isReminded }
			let reminderTrackableIDs = selectedEntries.filter { $0.isReminded != anyUnreminded }.map(\.trackableID)
			let reminderTitle = anyUnreminded ? L10n.remindMe : L10n.stopReminding
			let reminderImage = UIImage(systemName: anyUnreminded ? "bell" : "bell.slash")
			let reminderAction = UIAction(title: reminderTitle, image: reminderImage) { [weak self] _ in
				self?.performBatchReminderUpdate(trackableIDs: reminderTrackableIDs, reminded: anyUnreminded)
			}
			children.append(reminderAction)
		}

		let anyVisible = selectedEntries.contains { !$0.isHidden }
		let hideTrackableIDs = selectedEntries.map(\.trackableID)
		let hideTitle = anyVisible ? L10n.hide : L10n.reveal
		let hideImage = UIImage(systemName: anyVisible ? "eye.slash" : "eye")
		let hideAction = UIAction(title: hideTitle, image: hideImage) { [weak self] _ in
			self?.performBatchHideToggle(trackableIDs: hideTrackableIDs, hide: anyVisible)
		}
		children.append(hideAction)

		return UIMenu(title: "", children: children)
	}

	/// Returns a menu listing every library status the selected items can be moved to.
	///
	/// - Parameter selectedEntries: The selected entries.
	///
	/// - Returns: A menu with one action per library status.
	private func makeBatchStatusMenu(selectedEntries: [LibraryEntryProjection]) -> UIMenu {
		let trackableIDs = selectedEntries.map(\.trackableID)
		let actions = LibraryStatus.all.map { status -> UIAction in
			let title: String
			switch self.libraryKind {
			case .shows: title = status.showStringValue
			case .literatures: title = status.literatureStringValue
			case .games: title = status.gameStringValue
			}
			return UIAction(title: title) { [weak self] _ in
				self?.performBatchStatusChange(to: status, trackableIDs: trackableIDs)
			}
		}
		return UIMenu(title: L10n.moveTo, children: actions)
	}

	/// Returns a destructive confirmation menu for removing the selected items from the library.
	///
	/// - Parameter selectedEntries: The selected entries.
	///
	/// - Returns: A destructive menu containing the delete confirmation action.
	private func makeBatchDeleteMenu(selectedEntries: [LibraryEntryProjection]) -> UIMenu {
		let trackableIDs = selectedEntries.map(\.trackableID)
		let count = trackableIDs.count
		let buttonTitle: String = L10n.deleteItems(count)
		let message: String = L10n.deleteItemsConfirmation(count)

		let confirmAction = UIAction(title: buttonTitle, image: UIImage(systemName: "trash"), attributes: .destructive) { [weak self] _ in
			self?.performBatchDelete(trackableIDs: trackableIDs)
		}
		return UIMenu(title: message, options: .destructive, children: [confirmAction])
	}

	// MARK: - Batch operations
	/// Moves the given items to the given library status.
	///
	/// - Parameters:
	///    - newStatus: The library status to move the items to.
	///    - trackableIDs: The trackable identifiers of the items.
	private func performBatchStatusChange(to newStatus: LibraryStatus, trackableIDs: [String]) {
		guard let slug = User.current?.attributes.slug else { return }

		Task { [weak self] in
			guard let self = self else { return }

			for trackableID in trackableIDs {
				await LibraryOutbox.shared.enqueueSetStatus(newStatus, trackableID: trackableID, userSlug: slug, kind: self.libraryKind, seed: nil)
			}

			self.setEditing(false, animated: true)
		}
	}

	/// Sets the favorite state of the given items to the given value.
	///
	/// - Parameters:
	///    - trackableIDs: The trackable identifiers of the items.
	///    - favorited: The target favorite state to apply to the items.
	private func performBatchFavoriteUpdate(trackableIDs: [String], favorited: Bool) {
		guard !trackableIDs.isEmpty else { return }
		guard let slug = User.current?.attributes.slug else { return }

		Task { [weak self] in
			guard let self = self else { return }

			for trackableID in trackableIDs {
				await LibraryOutbox.shared.enqueueSetFavorite(favorited, trackableID: trackableID, userSlug: slug, kind: self.libraryKind)
			}

			self.setEditing(false, animated: true)
		}
	}

	/// Sets the reminder state of the given items to the given value.
	///
	/// - Parameters:
	///    - trackableIDs: The trackable identifiers of the items.
	///    - reminded: The target reminder state to apply to the items.
	private func performBatchReminderUpdate(trackableIDs: [String], reminded: Bool) {
		guard !trackableIDs.isEmpty else { return }
		guard let slug = User.current?.attributes.slug else { return }

		Task { [weak self] in
			guard let self = self else { return }

			for trackableID in trackableIDs {
				await LibraryOutbox.shared.enqueueSetReminder(reminded, trackableID: trackableID, userSlug: slug, kind: self.libraryKind)
			}

			if reminded, self.libraryKind == .shows {
				WorkflowController.shared.requestNotificationAuthorizationIfNeeded()
			}

			self.setEditing(false, animated: true)
		}
	}

	/// Sets the hidden state of the given items to the given value.
	///
	/// - Parameters:
	///    - trackableIDs: The trackable identifiers of the items.
	///    - hide: A boolean value that indicates whether the items should be hidden.
	private func performBatchHideToggle(trackableIDs: [String], hide: Bool) {
		guard let slug = User.current?.attributes.slug else { return }
		guard !trackableIDs.isEmpty else { return }

		Task { [weak self] in
			guard let self = self else { return }

			for trackableID in trackableIDs {
				await LibraryOutbox.shared.enqueueSetHidden(hide, trackableID: trackableID, userSlug: slug, kind: self.libraryKind)
			}

			self.setEditing(false, animated: true)
		}
	}

	/// Removes the given items from the library and exits edit mode.
	///
	/// - Parameter trackableIDs: The trackable identifiers of the items.
	private func performBatchDelete(trackableIDs: [String]) {
		guard let slug = User.current?.attributes.slug else { return }
		guard !trackableIDs.isEmpty else { return }

		Task { [weak self] in
			guard let self = self else { return }

			for trackableID in trackableIDs {
				await LibraryOutbox.shared.enqueueRemove(trackableID: trackableID, userSlug: slug, kind: self.libraryKind)
			}

			self.setEditing(false, animated: true)
		}
	}
}
