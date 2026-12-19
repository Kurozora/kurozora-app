//
//  LibraryListCollectionViewController.swift
//  Kurozora
//
//  Created by Khoren Katklian on 08/05/2018.
//  Copyright © 2018 Kurozora. All rights reserved.
//

import KurozoraKit
import UIKit

class LibraryListCollectionViewController: KCollectionViewController, TypedSegueHandling {
	// MARK: - Properties
	/// The library entries of the active kind.
	var librarySnapshot: LibraryEntrySnapshot? {
		didSet {
			self.reloadEntries()

			guard self.isViewLoaded else { return }
			self.applyEntries(reconfiguring: self.librarySnapshot?.changedTrackableIDs ?? [])
		}
	}

	/// The way the page presents its entries.
	var viewMode: LibraryViewMode = .pages

	/// The entries of the page in display order.
	var entries: [LibraryEntryProjection] = []

	/// The sections of the page with their status and entries in display order.
	var entrySections: [(status: LibraryStatus, entries: [LibraryEntryProjection])] = []

	/// The statuses whose sections are folded in each library kind.
	var collapsedStatuses: [LibraryKind: Set<LibraryStatus>] = [:]

	/// The scroll offset of each library kind left during this session.
	var scrollOffsets: [LibraryKind: CGPoint] = [:]

	/// The scroll offset to restore once the entries of the active kind are applied.
	var pendingScrollOffset: CGPoint?

	/// The width the section index covers at the trailing edge of the list.
	var sectionIndexWidth: CGFloat = 0.0

	/// The interaction letting the status header at the top edge shape the scroll edge effect.
	var statusHeaderEdgeInteraction: UIInteraction?

	/// The library kind of the entries last applied to the data source.
	var appliedLibraryKind: LibraryKind?

	var sectionIndex: Int?
	var totalLibraryItemsCount: Int = 0
	var libraryKind: LibraryKind = UserSettings.libraryKind
	var libraryStatus: LibraryStatus = .none
	var librarySortType: LibrarySortType = .none
	var librarySortTypeOption: LibrarySortOption = .none {
		didSet {
			guard self.isPageVisible else { return }
			self.delegate?.libraryListViewController(updateSortWith: self.librarySortType, sortOption: self.librarySortTypeOption)
		}
	}

	var libraryCellStyle: LibraryCellStyle = .detailed
	var libraryColumnPreferences: LibraryColumnPreferences = .defaultShared
	var libraryCompactTitleVisibility: LibraryCompactTitleVisibility = .always

	/// A Boolean value that indicates whether the controller's view is currently the visible page.
	var isPageVisible: Bool = false

	/// The number of items shown on the page.
	var selectableItemCount: Int {
		return self.dataSource?.snapshot().numberOfItems ?? 0
	}

	/// The key the library keeps the page's scroll offsets under.
	var scrollRetentionKey: String {
		switch self.viewMode {
		case .pages:
			return "pages.\(self.libraryStatus.rawValue)"
		case .list:
			return "list"
		}
	}

	private var lastEffectiveCellStyle: LibraryCellStyle?

	weak var delegate: LibraryListViewControllerDelegate?

	/// The per-media-type counts shown in the sync status.
	var syncStatusStats: String = ""

	/// The sync sentence shown in the sync status.
	var syncStatusText: String = ""

	/// A Boolean value that indicates whether the layout includes the sync status.
	var showsSyncStatus: Bool = false

	/// Whether the list has been scrolled past the sync status.
	var didParkSyncStatus = false

	var dataSource: UICollectionViewDiffableDataSource<SectionLayoutKind, ItemKind>!
	var snapshot: NSDiffableDataSourceSnapshot<SectionLayoutKind, ItemKind>!

	var user: User?
	var viewedUser: User? {
		return self.user ?? User.current
	}

	/// Whether the list shows the library of a user other than the signed-in one.
	var isViewingOtherUser: Bool {
		return self.viewedUser != nil && self.viewedUser != User.current
	}

	var _prefersRefreshControlDisabled = false {
		didSet {
			self.setNeedsRefreshControlAppearanceUpdate()
		}
	}
	override var prefersRefreshControlDisabled: Bool {
		return self._prefersRefreshControlDisabled
	}

	var _prefersActivityIndicatorHidden = false {
		didSet {
			self.setNeedsActivityIndicatorAppearanceUpdate()
		}
	}
	override var prefersActivityIndicatorHidden: Bool {
		return self._prefersActivityIndicatorHidden
	}

	// MARK: - View
	override func viewWillReload() {
		super.viewWillReload()

		DispatchQueue.main.async { [weak self] in
			guard let self = self else { return }
			self.enableRefreshControl()
		}
	}

	override func viewDidLoad() {
		super.viewDidLoad()

		self.collectionView.allowsMultipleSelectionDuringEditing = true

		self.enableRefreshControl()
		self.configureSyncStatusView()
		self.updateRefreshControlTitle(isRefreshing: false)

		self.configureDataSource()
		self.applyEntries(reconfiguring: [])
	}

	override func viewWillAppear(_ animated: Bool) {
		super.viewWillAppear(animated)

		self.isPageVisible = true

		if self.user == nil, self.viewMode == .pages {
			UserSettings.set(self.sectionIndex, forKey: .libraryPage)
		}

		self.delegate?.libraryListViewController(updateSortWith: self.librarySortType, sortOption: self.librarySortTypeOption)
		self.delegate?.libraryListViewController(updateTotalCount: self.totalLibraryItemsCount)
	}

	override func viewWillDisappear(_ animated: Bool) {
		super.viewWillDisappear(animated)

		self.isPageVisible = false
	}

	override func viewDidLayoutSubviews() {
		super.viewDidLayoutSubviews()

		self.restorePendingScrollOffset()
		self.parkSyncStatusIfNeeded()
		self.updateStatusHeaderEdgeEffect()

		guard self.dataSource != nil else {
			return
		}

		let newEffective = self.effectiveCellStyleForCurrentEnvironment()
		guard newEffective != self.lastEffectiveCellStyle else {
			return
		}

		self.lastEffectiveCellStyle = newEffective

		DispatchQueue.main.async { [weak self] in
			self?.collectionView.reloadData()
		}
	}

	// MARK: - Functions
	override func handleRefreshControl() {
		Task { [weak self] in
			guard let self = self else { return }

			self.updateRefreshControlTitle(isRefreshing: true)
			await self.delegate?.libraryListViewControllerDidRequestRefresh(self)

			#if !targetEnvironment(macCatalyst)
			self.refreshControl?.endRefreshing()
			#endif

			self.updateRefreshControlTitle(isRefreshing: false)
		}
	}

	/// Titles the refresh control with the page's status.
	///
	/// - Parameter isRefreshing: A Boolean value that indicates whether the page is refreshing.
	func updateRefreshControlTitle(isRefreshing: Bool) {
		#if !targetEnvironment(macCatalyst)
		guard self.viewMode == .pages else { return }

		let status = self.localizedLibraryStatus.lowercased()
		let title = isRefreshing ? L10n.refreshingLibrary(status) : L10n.pullToRefreshLibrary(status)
		self.refreshControl?.attributedTitle = NSAttributedString(string: title)
		#endif
	}

	// MARK: - Segue
	override func makeDestination(for identifier: any SegueIdentifier) -> UIViewController? {
		guard let identifier = identifier as? SegueIdentifiers else { return nil }

		switch identifier {
		case .showDetailsSegue: return ShowDetailsCollectionViewController()
		case .literatureDetailsSegue: return LiteratureDetailsCollectionViewController()
		case .gameDetailsSegue: return GameDetailsCollectionViewController()
		}
	}

	/// Selects every item on the page and notifies the delegate of the resulting selection.
	func selectAllItems() {
		for item in self.dataSource.snapshot().itemIdentifiers {
			guard let indexPath = self.dataSource.indexPath(for: item) else { continue }
			self.collectionView.selectItem(at: indexPath, animated: false, scrollPosition: [])
		}

		self.delegate?.libraryListViewController(self, didUpdateSelection: self.collectionView.indexPathsForSelectedItems ?? [])
	}

	/// Deselects every selected item and notifies the delegate of the empty selection.
	func deselectAllVisibleItems() {
		self.collectionView.indexPathsForSelectedItems?.forEach { indexPath in
			self.collectionView.deselectItem(at: indexPath, animated: false)
		}
		self.delegate?.libraryListViewController(self, didUpdateSelection: [])
	}

	override func prepare(for identifier: any SegueIdentifier, destination: UIViewController, sender: Any?) {
		guard let identifier = identifier as? SegueIdentifiers else { return }
		guard let entry = sender as? LibraryEntryProjection else { return }
		let itemID = KurozoraItemID(entry.trackableID)

		switch identifier {
		case .showDetailsSegue:
			guard let showDetailsCollectionViewController = destination as? ShowDetailsCollectionViewController else { return }
			showDetailsCollectionViewController.showIdentity = ShowIdentity(id: itemID)
		case .literatureDetailsSegue:
			guard let literatureDetailCollectionViewController = destination as? LiteratureDetailsCollectionViewController else { return }
			literatureDetailCollectionViewController.literatureIdentity = LiteratureIdentity(id: itemID)
		case .gameDetailsSegue:
			guard let gameDetailCollectionViewController = destination as? GameDetailsCollectionViewController else { return }
			gameDetailCollectionViewController.gameIdentity = GameIdentity(id: itemID)
		}
	}
}
