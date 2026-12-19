//
//  LibraryListCollectionViewController+Types.swift
//  Kurozora
//
//  Created by Khoren Katklian on 19/04/2026.
//  Copyright © 2026 Kurozora. All rights reserved.
//

import KurozoraKit
import UIKit

/// A set of methods for receiving messages from a ``LibraryListCollectionViewController`` instance.
protocol LibraryListViewControllerDelegate: AnyObject {
	/// Tells the delegate that the sort selection changed.
	///
	/// - Parameters:
	///    - sortType: The sort type the list is now sorted by.
	///    - sortOption: The sort option that refines the sort type, such as ascending or descending.
	func libraryListViewController(updateSortWith sortType: LibrarySortType, sortOption: LibrarySortOption)

	/// Tells the delegate that the total number of items in the library has changed.
	///
	/// - Parameter totalCount: The updated total item count for the current status page.
	func libraryListViewController(updateTotalCount totalCount: Int)

	/// Tells the delegate that the user's selection in the library list has changed.
	///
	/// - Parameters:
	///    - viewController: The list whose selection changed.
	///    - selectedIndexPaths: The set of currently-selected index paths.
	func libraryListViewController(_ viewController: LibraryListCollectionViewController, didUpdateSelection selectedIndexPaths: [IndexPath])

	/// Asks the delegate to refresh the library.
	///
	/// - Parameter viewController: The list that requested the refresh.
	func libraryListViewControllerDidRequestRefresh(_ viewController: LibraryListCollectionViewController) async

	/// Tells the delegate which statuses have a section in the list.
	///
	/// - Parameters:
	///    - viewController: The list whose sections changed.
	///    - statuses: The statuses with a section, in display order.
	func libraryListViewController(_ viewController: LibraryListCollectionViewController, didUpdateSectionStatuses statuses: [LibraryStatus])
}

// MARK: - SectionLayoutKind
extension LibraryListCollectionViewController {
	/// The sections rendered by the library list collection view.
	enum SectionLayoutKind: nonisolated Hashable {
		/// The single section of a status page.
		case main

		/// The section of a status in the list of every status.
		case status(_ status: LibraryStatus)
	}
}

// MARK: - ItemKind
extension LibraryListCollectionViewController {
	/// The list of available library list item kinds.
	enum ItemKind: nonisolated Hashable {
		/// The item refers to the library entry of a trackable.
		case entry(_ trackableID: String)
	}
}

// MARK: - LibraryViewControllerDataSource
extension LibraryListCollectionViewController: LibraryViewControllerDataSource {
	/// The sort type currently applied to the library list.
	///
	/// - Returns: The ``LibrarySortType`` in effect for this status page.
	func sortValue() -> LibrarySortType {
		return self.librarySortType
	}

	/// The sort option currently refining the sort type.
	///
	/// - Returns: The ``LibrarySortOption`` in effect for this status page.
	func sortOptionValue() -> LibrarySortOption {
		return self.librarySortTypeOption
	}
}

// MARK: - LibraryViewControllerDelegate
extension LibraryListCollectionViewController: LibraryViewControllerDelegate {
	/// Applies a new sort selection to the page's entries.
	///
	/// - Parameters:
	///    - sortType: The new sort type to apply.
	///    - option: The new sort option that refines the sort type.
	func sortLibrary(by sortType: LibrarySortType, option: LibrarySortOption) {
		self.librarySortType = sortType
		self.librarySortTypeOption = option
		self.reloadEntries()

		if self.viewMode == .list, self.user == nil {
			UserSettings.setLibraryListSort(sortType, option: option, for: self.libraryKind)
		}

		guard self.isViewLoaded else { return }
		self.applyEntries(reconfiguring: [])
	}
}
