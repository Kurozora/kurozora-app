//
//  LibraryIndexStore.swift
//  Kurozora
//
//  Created by Khoren Katklian on 07/12/2026.
//  Copyright © 2026 Kurozora. All rights reserved.
//

import KurozoraKit
import UIKit

/// An in-memory store of the library indexes of other users.
@MainActor
final class LibraryIndexStore {
	// MARK: - Properties
	/// The shared library index store.
	static let shared = LibraryIndexStore()

	/// The fetched indexes keyed by viewer, owner and kind.
	private let cache = NSCache<NSString, CacheEntry>()

	/// The index requests in flight keyed by viewer, owner and kind.
	private var inFlightTasks: [String: Task<[LibraryEntryProjection], Error>] = [:]

	// MARK: - Initializers
	private init() {}

	// MARK: - Functions
	/// Returns the library index of the given user for the given kind.
	///
	/// - Parameters:
	///    - user: The user whose library is indexed.
	///    - kind: The library kind to index.
	///
	/// - Returns: The user's library entries of the kind.
	///
	/// - Throws: The error the index request failed with.
	func index(forUser user: User, kind: LibraryKind) async throws -> [LibraryEntryProjection] {
		let key = Self.cacheKey(viewerID: User.current?.id.rawValue, ownerID: user.id.rawValue, kind: kind)

		if let inFlightTask = self.inFlightTasks[key] {
			return try await inFlightTask.value
		}

		let cachedEntry = self.cache.object(forKey: key as NSString)
		let task = Task<[LibraryEntryProjection], Error> {
			let response = try await KService
				.libraryIndex(forUser: UserIdentity(id: user.id), kind: kind)
				.response(ifNoneMatch: cachedEntry?.etag)

			switch response {
			case .notModified:
				return cachedEntry?.entries ?? []
			case .modified(let indexResponse, let etag):
				let entries = Self.projections(from: indexResponse.data.relationships)
				self.cache.setObject(CacheEntry(etag: etag, entries: entries), forKey: key as NSString)
				return entries
			}
		}

		self.inFlightTasks[key] = task
		defer {
			self.inFlightTasks[key] = nil
		}

		return try await task.value
	}

	/// Returns the entries with the given status in the given order.
	///
	/// - Parameters:
	///    - entries: The entries to filter and sort.
	///    - status: The library status to keep.
	///    - sortType: The sort type to order by.
	///    - sortOption: The sort option that refines the sort type.
	///
	/// - Returns: The filtered and sorted entries.
	static func entries(from entries: [LibraryEntryProjection], status: LibraryStatus, sortType: LibrarySortType, sortOption: LibrarySortOption) -> [LibraryEntryProjection] {
		let filteredEntries = status == .none ? entries : entries.filter { $0.libraryStatus == status }

		switch sortType {
		case .none:
			return Self.sorted(filteredEntries, by: \.updatedAt, ascending: false, areInIncreasingOrder: <)
		case .alphabetically:
			return Self.sorted(filteredEntries, by: \.sortTitle, ascending: sortOption != .descending) { lhs, rhs in
				lhs.localizedCaseInsensitiveCompare(rhs) == .orderedAscending
			}
		case .popularity:
			return Self.sorted(filteredEntries, by: \.popularityRank, ascending: sortOption != .least, areInIncreasingOrder: <)
		case .date:
			return Self.sorted(filteredEntries, by: \.createdAt, ascending: sortOption == .oldest, areInIncreasingOrder: <)
		case .rating:
			return Self.sorted(filteredEntries, by: \.publicRating, ascending: sortOption == .worst, areInIncreasingOrder: <)
		case .myRating:
			return Self.sorted(filteredEntries, by: \.rating, ascending: sortOption == .worst, areInIncreasingOrder: <)
		}
	}

	/// Returns the entries ordered by the given value with missing values ordered as SQLite orders `NULL`.
	///
	/// - Parameters:
	///    - entries: The entries to sort.
	///    - value: The key path of the value to order by.
	///    - ascending: A Boolean that indicates whether the order is ascending.
	///    - areInIncreasingOrder: The predicate that orders two present values.
	///
	/// - Returns: The sorted entries.
	private static func sorted<Value>(_ entries: [LibraryEntryProjection], by value: KeyPath<LibraryEntryProjection, Value?>, ascending: Bool, areInIncreasingOrder: (Value, Value) -> Bool) -> [LibraryEntryProjection] {
		return entries.sorted { lhs, rhs in
			switch (lhs[keyPath: value], rhs[keyPath: value]) {
			case (nil, nil):
				return false
			case (nil, _):
				return ascending
			case (_, nil):
				return !ascending
			case (let lhsValue?, let rhsValue?):
				return ascending ? areInIncreasingOrder(lhsValue, rhsValue) : areInIncreasingOrder(rhsValue, lhsValue)
			}
		}
	}

	/// Returns one projection per trackable for the given index rows.
	///
	/// - Parameter relationships: The rows of a library index.
	///
	/// - Returns: The projections of the index rows.
	private static func projections(from relationships: LibraryIndexRelationships) -> [LibraryEntryProjection] {
		let trackablesByID = Dictionary(relationships.trackables.map { ($0.id, $0) }) { first, _ in first }
		var seenTrackableIDs = Set<String>()

		return relationships.entries.compactMap { entry in
			guard let trackable = trackablesByID[entry.trackableID], seenTrackableIDs.insert(entry.trackableID).inserted else { return nil }
			return LibraryEntryProjection(entry: entry, trackable: trackable)
		}
	}

	/// Returns the cache key of a library index.
	///
	/// - Parameters:
	///    - viewerID: The identifier of the signed-in user.
	///    - ownerID: The identifier of the library's owner.
	///    - kind: The library kind of the index.
	///
	/// - Returns: The cache key.
	private static func cacheKey(viewerID: String?, ownerID: String, kind: LibraryKind) -> String {
		return "\(viewerID ?? "guest")|\(ownerID)|\(kind.rawValue)"
	}
}

// MARK: - CacheEntry
extension LibraryIndexStore {
	/// A fetched library index and its entity tag.
	private final class CacheEntry {
		// MARK: - Properties
		/// The entity tag of the response the index came from.
		let etag: String?

		/// The entries of the index.
		let entries: [LibraryEntryProjection]

		// MARK: - Initializers
		/// Creates a cache entry with the given entity tag and entries.
		///
		/// - Parameters:
		///    - etag: The entity tag of the response the index came from.
		///    - entries: The entries of the index.
		init(etag: String?, entries: [LibraryEntryProjection]) {
			self.etag = etag
			self.entries = entries
		}
	}
}
