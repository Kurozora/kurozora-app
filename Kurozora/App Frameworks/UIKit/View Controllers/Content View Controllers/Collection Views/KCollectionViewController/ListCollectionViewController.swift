//
//  ListCollectionViewController.swift
//  Kurozora
//
//  Created by Khoren Katklian on 18/04/2026.
//  Copyright © 2026 Kurozora. All rights reserved.
//

import KurozoraKit
import UIKit

/// A base collection view controller for paginated, identity-backed lists.
class ListCollectionViewController: KCollectionViewController {
	// MARK: - Properties
	/// The URL of the next page of results, or `nil` when the list is exhausted.
	var nextPageCursor: PageCursor?

	/// A Boolean value that indicates whether a fetch request is in progress.
	var isRequestInProgress: Bool = false {
		didSet {
			if self.isRequestInProgress {
				self.cursorAtFetchStart = self.nextPageCursor
			}
		}
	}

	/// The cursor the fetch in progress started from.
	private var cursorAtFetchStart: PageCursor?

	// End of list
	/// The view shown under the list once its last page loads.
	private let endOfListView = EndOfListView()

	/// The bottom inset added to reveal the end-of-list view.
	private var endOfListInset: CGFloat = 0

	/// The observation that keeps the end-of-list view under the content.
	private var contentSizeObservation: NSKeyValueObservation?

	// Refresh control
	var _prefersRefreshControlDisabled = false {
		didSet {
			self.setNeedsRefreshControlAppearanceUpdate()
		}
	}

	override var prefersRefreshControlDisabled: Bool {
		return self._prefersRefreshControlDisabled
	}

	// Activity indicator
	/// The storage for ``prefersActivityIndicatorHidden``.
	var _prefersActivityIndicatorHidden = false {
		didSet {
			self.setNeedsActivityIndicatorAppearanceUpdate()
		}
	}

	override var prefersActivityIndicatorHidden: Bool {
		return self._prefersActivityIndicatorHidden
	}

	// Subclass hooks
	/// The image displayed in the empty-data view.
	var emptyStateImage: UIImage? { UIImage() }

	/// The title displayed in the empty-data view.
	var emptyStateTitle: String { "" }

	/// The detail text displayed in the empty-data view.
	var emptyStateDetail: String { "" }

	/// A Boolean value that indicates whether the list already has data loaded.
	var hasLoadedInitialData: Bool { false }

	// MARK: - View lifecycle
	override func viewWillReload() {
		super.viewWillReload()

		self.handleRefreshControl()
	}

	override func viewDidLoad() {
		super.viewDidLoad()

		#if DEBUG
		self._prefersRefreshControlDisabled = false
		#else
		self._prefersRefreshControlDisabled = true
		#endif

		self.configureEndOfListView()
		self.configureDataSource()

		if self.hasLoadedInitialData {
			self.endFetch()
		} else {
			Task { [weak self] in
				guard let self = self else { return }
				await self.fetchItems()
			}
		}
	}

	// MARK: Functions
	override func reloadLocalization() {
		super.reloadLocalization()
		self.endOfListView.reloadText()
		self.layoutEndOfListView()
	}

	/// Fetches the next page of items.
	func fetchItems() async {}

	// Refresh
	override func handleRefreshControl() {
		self.nextPageCursor = nil

		Task { [weak self] in
			guard let self = self else { return }
			await self.fetchItems()

			#if !targetEnvironment(macCatalyst)
			self.refreshControl?.endRefreshing()
			#endif
		}
	}

	// Empty state
	override func configureEmptyDataView() {
		if let image = self.emptyStateImage {
			self.emptyBackgroundView.configureImageView(image: image)
		}
		self.emptyBackgroundView.configureLabels(title: self.emptyStateTitle, detail: self.emptyStateDetail)

		self.collectionView.backgroundView?.alpha = 0
	}

	/// Fades the empty-data view in or out based on the current item count.
	///
	/// Call this method after updating the data source to reflect the new state.
	func toggleEmptyDataView() {
		if self.collectionView.numberOfItems == 0 {
			self.collectionView.backgroundView?.animateFadeIn()
		} else {
			self.collectionView.backgroundView?.animateFadeOut()
		}
	}

	/// Ends the current fetch cycle.
	func endFetch() {
		self.isRequestInProgress = false
		self.updateDataSource()
		self._prefersActivityIndicatorHidden = true
		self.toggleEmptyDataView()
		self.setEndOfListViewHidden(self.cursorAtFetchStart == nil || self.nextPageCursor != nil || self.collectionView.numberOfItems == 0)

		#if DEBUG
		#if !targetEnvironment(macCatalyst)
		self.refreshControl?.endRefreshing()
		#endif
		#endif
	}

	// End of list
	/// Adds the end-of-list view under the collection view's content.
	private func configureEndOfListView() {
		self.endOfListView.isHidden = true
		self.collectionView.addSubview(self.endOfListView)
		self.contentSizeObservation = self.collectionView.observe(\.contentSize, options: [.new]) { [weak self] _, _ in
			MainActor.assumeIsolated {
				self?.layoutEndOfListView()
			}
		}
	}

	/// Shows or hides the end-of-list view.
	///
	/// - Parameter isHidden: Whether the view is hidden.
	private func setEndOfListViewHidden(_ isHidden: Bool) {
		guard self.endOfListView.isHidden != isHidden else { return }

		if !isHidden {
			self.endOfListView.shuffleSticker()
		}

		self.endOfListView.isHidden = isHidden
		self.layoutEndOfListView()
	}

	/// Places the end-of-list view under the content and insets the content to reveal it.
	private func layoutEndOfListView() {
		let width = self.collectionView.bounds.width
		let height = self.endOfListView.isHidden ? 0 : self.endOfListView.fittingHeight(forWidth: width)

		if height > 0 {
			self.endOfListView.frame = CGRect(x: 0, y: self.collectionView.contentSize.height, width: width, height: height)
		}

		if self.endOfListInset != height {
			self.collectionView.contentInset.bottom += height - self.endOfListInset
			self.endOfListInset = height
		}
	}

	// Pagination
	/// Requests the next page when `indexPath` crosses the pagination threshold.
	///
	/// - Parameters:
	///   - indexPath: The index path about to be displayed.
	///   - totalItems: The number of items currently loaded.
	func paginateIfNeeded(at indexPath: IndexPath, totalItems: Int) {
		guard totalItems > 0, self.nextPageCursor != nil else { return }

		let lastIndex = totalItems - 1
		var threshold = lastIndex / 8
		threshold = min(threshold, 15)
		threshold = lastIndex - threshold
		threshold = max(threshold, 1)

		if indexPath.item >= threshold {
			Task { [weak self] in
				guard let self = self else { return }
				await self.fetchItems()
			}
		}
	}
}
