//
//  LibraryEntrySnapshot.swift
//  Kurozora
//
//  Created by Khoren Katklian on 18/12/2026.
//  Copyright © 2026 Kurozora. All rights reserved.
//

import Foundation
import KurozoraKit

/// The library entries of one kind.
struct LibraryEntrySnapshot {
	// MARK: - Properties
	/// The library kind of the entries.
	let kind: LibraryKind

	/// The entries of every status, one per trackable.
	let entries: [LibraryEntryProjection]

	/// The trackable identifiers of the entries changed since the previous snapshot.
	let changedTrackableIDs: Set<String>

	/// The entries keyed by trackable identifier.
	private let entriesByTrackableID: [String: LibraryEntryProjection]

	// MARK: - Initializers
	/// Creates a snapshot of the given entries.
	///
	/// - Parameters:
	///    - kind: The library kind of the entries.
	///    - entries: The entries of every status.
	///    - changedTrackableIDs: The trackable identifiers of the entries changed since the previous snapshot.
	init(kind: LibraryKind, entries: [LibraryEntryProjection], changedTrackableIDs: Set<String> = []) {
		var uniqueEntries: [LibraryEntryProjection] = []
		var entriesByTrackableID: [String: LibraryEntryProjection] = [:]

		for entry in entries where entriesByTrackableID[entry.trackableID] == nil {
			entriesByTrackableID[entry.trackableID] = entry
			uniqueEntries.append(entry)
		}

		self.kind = kind
		self.entries = uniqueEntries
		self.changedTrackableIDs = changedTrackableIDs
		self.entriesByTrackableID = entriesByTrackableID
	}

	// MARK: - Functions
	/// Returns the entry of the given trackable.
	///
	/// - Parameter trackableID: The identifier of the trackable.
	///
	/// - Returns: The entry of the trackable.
	func entry(forTrackableID trackableID: String) -> LibraryEntryProjection? {
		return self.entriesByTrackableID[trackableID]
	}

	/// Returns the entries with the given status in the given order.
	///
	/// - Parameters:
	///    - status: The library status to keep.
	///    - sortType: The sort type to order by.
	///    - sortOption: The sort option that refines the sort type.
	///
	/// - Returns: The filtered and sorted entries.
	func entries(status: LibraryStatus, sortType: LibrarySortType, sortOption: LibrarySortOption) -> [LibraryEntryProjection] {
		let filteredEntries = self.filteredEntries(status: status)

		switch sortType {
		case .none:
			return Self.sorted(filteredEntries, by: \.updatedAt, ascending: false, comparing: Self.compare)
		case .alphabetically:
			return Self.sorted(filteredEntries, by: \.sortTitle, ascending: sortOption != .descending) { lhs, rhs in
				lhs.localizedCaseInsensitiveCompare(rhs)
			}
		case .popularity:
			return Self.sorted(filteredEntries, by: \.popularityRank, ascending: sortOption != .least, comparing: Self.compare)
		case .date:
			return Self.sorted(filteredEntries, by: \.createdAt, ascending: sortOption == .oldest, comparing: Self.compare)
		case .rating:
			return Self.sorted(filteredEntries, by: \.publicRating, ascending: sortOption == .worst, comparing: Self.compare)
		case .myRating:
			return Self.sorted(filteredEntries, by: \.rating, ascending: sortOption == .worst, comparing: Self.compare)
		}
	}

	/// Returns the entry count per media type of the given status.
	///
	/// - Parameter status: The library status to count.
	///
	/// - Returns: The counts keyed by localized media type name.
	func mediaTypeCounts(status: LibraryStatus) -> [String: Int] {
		return Self.mediaTypeCounts(of: self.filteredEntries(status: status))
	}

	/// Returns the entry count per media type of every status.
	///
	/// - Returns: The counts keyed by localized media type name.
	func mediaTypeCounts() -> [String: Int] {
		return Self.mediaTypeCounts(of: self.entries)
	}

	/// Returns the entry count per media type of the given entries.
	///
	/// - Parameter entries: The entries to count.
	///
	/// - Returns: The counts keyed by localized media type name.
	private static func mediaTypeCounts(of entries: [LibraryEntryProjection]) -> [String: Int] {
		return entries.reduce(into: [:]) { counts, entry in
			guard let name = entry.mediaTypeName, !name.isEmpty else { return }
			counts[name, default: 0] += 1
		}
	}

	/// Returns the entries with the given status.
	///
	/// - Parameter status: The library status to keep.
	///
	/// - Returns: The entries with the status.
	private func filteredEntries(status: LibraryStatus) -> [LibraryEntryProjection] {
		return status == .none ? self.entries : self.entries.filter { $0.libraryStatus == status }
	}

	/// Returns the entries ordered by the given value with missing values ordered as SQLite orders `NULL`.
	///
	/// - Parameters:
	///    - entries: The entries to sort.
	///    - value: The key path of the value to order by.
	///    - ascending: A Boolean that indicates whether the order is ascending.
	///    - compare: The function that orders two present values.
	///
	/// - Returns: The sorted entries.
	private static func sorted<Value>(_ entries: [LibraryEntryProjection], by value: KeyPath<LibraryEntryProjection, Value?>, ascending: Bool, comparing compare: (Value, Value) -> ComparisonResult) -> [LibraryEntryProjection] {
		return entries.sorted { lhs, rhs in
			let order: ComparisonResult

			switch (lhs[keyPath: value], rhs[keyPath: value]) {
			case (nil, nil):
				order = .orderedSame
			case (nil, _):
				order = .orderedAscending
			case (_, nil):
				order = .orderedDescending
			case (let lhsValue?, let rhsValue?):
				order = compare(lhsValue, rhsValue)
			}

			switch order {
			case .orderedAscending:
				return ascending
			case .orderedDescending:
				return !ascending
			case .orderedSame:
				return lhs.trackableID < rhs.trackableID
			}
		}
	}

	/// Returns the order of two comparable values.
	///
	/// - Parameters:
	///    - lhs: The first value.
	///    - rhs: The second value.
	///
	/// - Returns: The order of the values.
	private static func compare<Value: Comparable>(_ lhs: Value, _ rhs: Value) -> ComparisonResult {
		if lhs < rhs {
			return .orderedAscending
		}

		if lhs > rhs {
			return .orderedDescending
		}

		return .orderedSame
	}
}
