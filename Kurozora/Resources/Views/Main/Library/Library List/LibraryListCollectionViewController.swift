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
			self.entries = self.makeEntries()

			guard self.isViewLoaded else { return }
			self.applyEntries(reconfiguring: self.librarySnapshot?.changedTrackableIDs ?? [])
		}
	}

	/// The entries of the page in display order.
	var entries: [LibraryEntryProjection] = []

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

	private var lastEffectiveCellStyle: LibraryCellStyle?

	weak var delegate: LibraryListViewControllerDelegate?

	/// The top inset that keeps the kind bar clear of the list.
	static let baseTopInset: CGFloat = 50.0

	/// The sync status shown above the list.
	let syncStatusView = LibrarySyncStatusView()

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

		self.collectionView.contentInset.top = Self.baseTopInset
		self.collectionView.contentInset.bottom = 60
		self.collectionView.scrollIndicatorInsets = self.collectionView.contentInset
		self.collectionView.allowsMultipleSelectionDuringEditing = true

		self.enableRefreshControl()
		self.configureSyncStatusView()

		#if !targetEnvironment(macCatalyst)
		self.refreshControl?.attributedTitle = NSAttributedString(string: L10n.pullToRefreshLibrary(self.localizedLibraryStatus.lowercased()))
		#endif

		self.configureDataSource()
		self.applyEntries(reconfiguring: [])
	}

	override func viewWillAppear(_ animated: Bool) {
		super.viewWillAppear(animated)

		self.isPageVisible = true

		if self.user == nil {
			UserSettings.set(self.sectionIndex, forKey: .libraryPage)
		}

		self.configureEmptyDataView()
		self.toggleEmptyDataView()

		(tabmanParent as? LibraryViewController)?.libraryViewControllerDelegate = self
		(tabmanParent as? LibraryViewController)?.libraryViewControllerDataSource = self

		if let index = self.sectionIndex {
			self.delegate?.libraryListViewController(willScrollTo: index)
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

		self.layoutSyncStatusView()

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

			#if !targetEnvironment(macCatalyst)
			self.refreshControl?.attributedTitle = NSAttributedString(string: L10n.refreshingLibrary(self.localizedLibraryStatus.lowercased()))
			#endif

			await self.delegate?.libraryListViewControllerDidRequestRefresh(self)

			#if !targetEnvironment(macCatalyst)
			self.refreshControl?.endRefreshing()
			self.refreshControl?.attributedTitle = NSAttributedString(string: L10n.pullToRefreshLibrary(self.localizedLibraryStatus.lowercased()))
			#endif
		}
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
		guard !self.entries.isEmpty else { return }

		for index in self.entries.indices {
			let indexPath = IndexPath(item: index, section: 0)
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
