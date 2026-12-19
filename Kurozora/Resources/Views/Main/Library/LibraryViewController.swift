//
//  LibraryViewController.swift
//  Kurozora
//
//  Created by Khoren Katklian on 08/05/2018.
//  Copyright © 2018 Kurozora. All rights reserved.
//

import KurozoraKit
import UIKit

class LibraryViewController: KPagedViewController, ProfileNavigable {
	// MARK: - Views
	var profileBarButtonItem: ProfileBarButtonItem?
	var sortTypeBarButtonItem = UIBarButtonItem()
	var searchBarButtonItem = UIBarButtonItem()
	var moreBarButtonItem = UIBarButtonItem()

	var toolbar = UIToolbar()
	var libraryKindBarButtonItem = UIBarButtonItem()
	var libraryKindSegmentedControl = UISegmentedControl()

	/// The strip of status symbols for jumping between the sections of the list.
	let sectionIndexScrubber = KSectionIndexScrubber()

	// MARK: - Edit-mode chrome
	/// The bar button item that exits batch-edit mode.
	var cancelEditingBarButtonItem = UIBarButtonItem()

	/// The bar button item that toggles between selecting and deselecting every item.
	var selectAllBarButtonItem = UIBarButtonItem()

	/// The bar button item that hosts the favorite, reminder and hide overflow menu.
	var batchOverflowBarButtonItem = UIBarButtonItem()

	/// The label that displays the selected-item count in the bottom toolbar.
	var selectionCountLabel = UILabel()

	/// The bar button item that hosts the move-to-status menu.
	var statusBatchBarButtonItem = UIBarButtonItem()

	/// The bar button item that hosts the destructive delete confirmation menu.
	var deleteBatchBarButtonItem = UIBarButtonItem()

	/// The right bar button items captured before entering batch-edit mode.
	var savedRightBarButtonItems: [UIBarButtonItem]?

	/// The left bar button items captured before entering batch-edit mode.
	var savedLeftBarButtonItems: [UIBarButtonItem]?

	/// A Boolean value that indicates whether batch-edit chrome is currently displayed.
	var batchEditChromeIsActive: Bool = false

	/// A Boolean value that indicates whether this controller hid the tab bar to enter edit mode.
	var didHideTabBarForEdit: Bool = false

	// MARK: - Properties
	var libraryKind: LibraryKind = UserSettings.libraryKind
	var user: User?
	var viewedUser: User? {
		return self.user ?? User.current
	}

	/// The most recent total item count reported by the visible list.
	var lastReportedTotalCount: Int = 0

	/// The provider of the viewed user's library entries.
	var entryProvider: LibraryEntryProvider?

	/// The library entries of the active kind.
	var librarySnapshot: LibraryEntrySnapshot?

	/// The view mode the current pages were built for.
	var appliedViewMode: LibraryViewMode = .pages

	/// The scroll offsets of each rebuilt page in each library kind.
	var retainedScrollOffsets: [String: [LibraryKind: CGPoint]] = [:]

	/// The view mode of the active kind.
	var viewMode: LibraryViewMode {
		return UserSettings.libraryViewMode(for: self.libraryKind)
	}

	weak var libraryViewControllerDataSource: LibraryViewControllerDataSource?
	weak var libraryViewControllerDelegate: LibraryViewControllerDelegate?

	// MARK: - View
	override func viewWillReload() {
		super.viewWillReload()

		self.reloadEntryProvider()

		DispatchQueue.main.async { [weak self] in
			guard let self = self else { return }
			self.configureUserDetails()
			self.enableActions()

			#if targetEnvironment(macCatalyst)
			self.touchBar = nil
			#endif
		}
	}

	override func viewDidLoad() {
		super.viewDidLoad()

		self.navigationItem.title = L10n.library

		self.configureView()

		self.enableActions()
		self.reloadEntryProvider()

		NotificationCenter.default.addObserver(self, selector: #selector(self.handleLibrarySyncProgressDidChange), name: .KLibrarySyncProgressDidChange, object: nil)
		NotificationCenter.default.addObserver(self, selector: #selector(self.handleReachabilityDidChange), name: .reachabilityChanged, object: nil)
	}

	/// Re-labels the profile bar button item when connectivity changes.
	@objc private func handleReachabilityDidChange() {
		Task { @MainActor [weak self] in
			guard let self = self else { return }
			self.updateProfileBarButtonItemLabel()
		}
	}

	/// Re-renders the navigation subtitle when sync progress changes.
	@objc private func handleLibrarySyncProgressDidChange() {
		Task { @MainActor [weak self] in
			guard let self = self else { return }
			self.updateNavigationSubtitle()
		}
	}

	override func viewWillAppear(_ animated: Bool) {
		super.viewWillAppear(animated)

		self.navigationController?.navigationBar.standardAppearance.shadowColor = .clear
		self.navigationController?.navigationBar.compactAppearance?.shadowColor = .clear
		self.navigationController?.navigationItem.leftItemsSupplementBackButton = true
	}

	override func viewWillTransition(to size: CGSize, with coordinator: any UIViewControllerTransitionCoordinator) {
		super.viewWillTransition(to: size, with: coordinator)

		coordinator.animate(alongsideTransition: { [weak self] _ in
			guard let self = self, self.batchEditChromeIsActive else { return }
			self.toolbarItems = self.makeBatchToolbarItems()
		})
	}

	// MARK: - Functions
	/// Configures the view with the user's details.
	func configureUserDetails() {
		self.profileBarButtonItem?.configure(for: User.current)
	}

	// MARK: - KPagedViewController
	override func initializeViewControllers(with count: Int) -> [UIViewController] {
		self.appliedViewMode = self.viewedUser != nil ? self.viewMode : .pages

		return (0 ..< count).map { index in
			let libraryListCollectionViewController = LibraryListCollectionViewController()
			libraryListCollectionViewController.viewMode = self.appliedViewMode
			libraryListCollectionViewController.libraryStatus = LibraryStatus.all[index]
			libraryListCollectionViewController.sectionIndex = self.appliedViewMode == .pages ? index : nil
			libraryListCollectionViewController.sectionIndexWidth = self.appliedViewMode == .list ? self.sectionIndexScrubber.intrinsicContentSize.width : 0.0
			libraryListCollectionViewController.user = self.user
			libraryListCollectionViewController.delegate = self
			libraryListCollectionViewController.updateLibraryKind(self.libraryKind)
			libraryListCollectionViewController.scrollOffsets = self.retainedScrollOffsets[libraryListCollectionViewController.scrollRetentionKey] ?? [:]
			libraryListCollectionViewController.pendingScrollOffset = libraryListCollectionViewController.scrollOffsets[self.libraryKind]
			libraryListCollectionViewController.librarySnapshot = self.librarySnapshot
			return libraryListCollectionViewController
		}
	}

	override func numberOfViewControllers() -> Int {
		guard self.viewedUser != nil, self.viewMode == .pages else { return 1 }
		return LibraryStatus.all.count
	}

	override func defaultPageIndex() -> Int {
		guard self.viewedUser != nil, self.appliedViewMode == .pages else { return 0 }
		return UserSettings.libraryPage
	}

	override func pillBarTitle(at index: Int) -> String {
		switch self.libraryKind {
		case .shows:
			return LibraryStatus.all[index].showStringValue
		case .literatures:
			return LibraryStatus.all[index].literatureStringValue
		case .games:
			return LibraryStatus.all[index].gameStringValue
		}
	}

	override func configurePillBarVisibility() {
		self.pillBar.isHidden = self.viewedUser == nil || self.viewControllers.count <= 1
		self.sectionIndexScrubber.isHidden = self.appliedViewMode != .list
	}

	override func pageSafeAreaInsets() -> UIEdgeInsets {
		guard !self.batchEditChromeIsActive else { return .zero }

		switch self.appliedViewMode {
		case .pages:
			return UIEdgeInsets(top: 50.0, left: 0.0, bottom: 60.0, right: 0.0)
		case .list:
			return UIEdgeInsets(top: 50.0, left: 0.0, bottom: 0.0, right: 0.0)
		}
	}

	override func pagedViewController(didSelectPageAt index: Int) {
		let libraryListCollectionViewController = self.currentViewController as? LibraryListCollectionViewController
		self.libraryViewControllerDelegate = libraryListCollectionViewController
		self.libraryViewControllerDataSource = libraryListCollectionViewController

		self.updateLayoutMenuAction(for: index)
		self.populateSortActions()
	}
}
