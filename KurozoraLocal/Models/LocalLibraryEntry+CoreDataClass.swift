//
//  LocalLibraryEntry+CoreDataClass.swift
//  Kurozora
//
//  Created by Khoren Katklian on 13/06/2026.
//  Copyright © 2026 Kurozora. All rights reserved.
//

import CoreData
import KurozoraKit

@objc(LocalLibraryEntry)
class LocalLibraryEntry: NSManagedObject {
	// MARK: - Properties
	/// The library kind this entry belongs to.
	var kind: LibraryKind {
		get { LibraryKind(rawValue: Int(self.kindRaw)) ?? .shows }
		set { self.kindRaw = Int64(newValue.rawValue) }
	}

	/// The library status assigned to the entry.
	var libraryStatus: LibraryStatus {
		get { LibraryStatus(rawValue: Int(self.status)) ?? .none }
		set { self.status = Int64(newValue.rawValue) }
	}

	/// The `remoteID` prefix marking a row created offline, ahead of the server assigning a real identifier.
	static let localRemoteIDPrefix = "local-"

	/// The source URLs of the entry's stored art.
	var artURLStrings: [String] {
		return self.trackable?.artURLStrings ?? []
	}

	/// The moment the entry next airs or publishes.
	var nextAiringDate: Date? {
		return Self.nextAiringDate(
			kind: self.kind,
			trackableID: self.trackableID,
			userSlug: self.userSlug,
			airingDate: self.trackable?.airingDate,
			inferredAiringDate: self.trackable?.inferredAiringDate,
			in: self.managedObjectContext
		)
	}

	// MARK: - Functions
	/// Returns the moment a trackable next airs or publishes.
	///
	/// - Parameters:
	///    - kind: The library kind of the trackable.
	///    - trackableID: The identifier of the trackable.
	///    - userSlug: The account slug whose stored episodes are searched.
	///    - airingDate: The trackable's next broadcast or publication date.
	///    - inferredAiringDate: The trackable's inferred next airing.
	///    - context: The managed object context holding the stored episodes.
	///
	/// - Returns: The next airing date.
	static func nextAiringDate(kind: LibraryKind, trackableID: String, userSlug: String?, airingDate: Date?, inferredAiringDate: @autoclosure () -> Date?, in context: NSManagedObjectContext?) -> Date? {
		if kind == .shows,
		   let userSlug,
		   let context,
		   let nextEpisodeDate = LocalEpisodeSnapshot.upcoming(forTrackableIDs: [trackableID], userSlug: userSlug, in: context).first?.startedAt {
			return nextEpisodeDate
		}

		if let airingDate, airingDate > Date() {
			return airingDate
		}

		return inferredAiringDate()
	}

	/// Upserts an entry from a sync delta row into the given context.
	///
	/// - Parameters:
	///    - row: The sync delta row.
	///    - userSlug: The account slug owning the row.
	///    - context: The managed object context.
	///
	/// - Returns: The upserted `LocalLibraryEntry`.
	@discardableResult
	static func apply(_ row: LibrarySyncEntry, userSlug: String, in context: NSManagedObjectContext) -> LocalLibraryEntry? {
		let kind = LibraryKind(rawValue: row.kind) ?? .shows

		if row.deletedAt != nil {
			Self.delete(remoteID: row.id, userSlug: userSlug, kind: kind, in: context)
			return nil
		}

		let entry = Self.fetch(remoteID: row.id, userSlug: userSlug, kind: kind, in: context)
			?? LocalLibraryEntry(context: context)

		entry.userSlug = userSlug
		entry.kindRaw = Int64(kind.rawValue)
		entry.remoteID = row.id
		entry.trackableID = row.trackableID
		entry.status = Int64(row.status)
		entry.rewatchCount = Int64(row.rewatchCount)
		entry.isHidden = row.isHidden
		entry.startedAt = row.startedAt.map { Date(timeIntervalSince1970: TimeInterval($0)) }
		entry.endedAt = row.endedAt.map { Date(timeIntervalSince1970: TimeInterval($0)) }
		entry.createdAt = row.createdAt.map { Date(timeIntervalSince1970: TimeInterval($0)) }
		entry.updatedAt = row.updatedAt.map { Date(timeIntervalSince1970: TimeInterval($0)) }
		entry.deletedAt = nil

		entry.isFavorited = row.isFavorited
		entry.favoritedAt = row.favoritedAt.map { Date(timeIntervalSince1970: TimeInterval($0)) }
		entry.isReminded = row.isReminded
		entry.remindedAt = row.remindedAt.map { Date(timeIntervalSince1970: TimeInterval($0)) }

		LocalReview.apply(row.review, to: entry, in: context)

		entry.trackable = LocalTrackable.fetch(trackableID: row.trackableID, kind: kind, in: context)

		Self.deleteLocalPlaceholder(userSlug: userSlug, kind: kind, trackableID: row.trackableID, excludingRemoteID: row.id, in: context)

		return entry
	}

	/// Removes an offline-add placeholder row once the server row for the same trackable has landed.
	private static func deleteLocalPlaceholder(userSlug: String, kind: LibraryKind, trackableID: String, excludingRemoteID: String, in context: NSManagedObjectContext) {
		let request = LocalLibraryEntry.fetchRequest()
		request.predicate = NSPredicate(
			format: "userSlug == %@ AND kindRaw == %d AND trackableID == %@ AND remoteID BEGINSWITH %@ AND remoteID != %@",
			userSlug,
			Int64(kind.rawValue),
			trackableID,
			LocalLibraryEntry.localRemoteIDPrefix,
			excludingRemoteID
		)
		guard let placeholders = try? context.fetch(request) else { return }
		for placeholder in placeholders {
			context.delete(placeholder)
		}
	}

	/// Removes the library entry matching the given remote identity, if present.
	///
	/// - Parameters:
	///    - remoteID: The server-side primary key of the entry.
	///    - userSlug: The account slug owning the entry.
	///    - kind: The library kind of the entry.
	///    - context: The managed object context.
	static func delete(remoteID: String, userSlug: String, kind: LibraryKind, in context: NSManagedObjectContext) {
		guard let existing = Self.fetch(remoteID: remoteID, userSlug: userSlug, kind: kind, in: context) else { return }
		let artURLStrings = existing.artURLStrings

		context.delete(existing)
		Self.purgeUnreferencedArt(artURLStrings, in: context)
	}

	/// Deletes the stored art for the given URLs no remaining entry uses.
	///
	/// - Parameters:
	///    - urlStrings: The art URLs of a deleted entry.
	///    - context: The managed object context the entry was deleted from.
	static func purgeUnreferencedArt(_ urlStrings: [String], in context: NSManagedObjectContext) {
		#if !os(watchOS)
		let orphanedURLStrings = Set(urlStrings.filter { urlString in
			!urlString.isEmpty && !Self.isArtReferenced(urlString, in: context)
		})
		guard !orphanedURLStrings.isEmpty else { return }

		Task.detached(priority: .utility) {
			await LibraryArtStore.shared.remove(urlStrings: orphanedURLStrings)
		}
		#endif
	}

	/// Whether an entry other than the deleted one still uses the given art URL.
	///
	/// - Parameters:
	///    - urlString: The art URL to look for.
	///    - context: The managed object context to search.
	///
	/// - Returns: `true` when a live entry references the URL.
	private static func isArtReferenced(_ urlString: String, in context: NSManagedObjectContext) -> Bool {
		let request = LocalMedia.fetchRequest()
		request.predicate = NSPredicate(format: "url == %@ AND trackable != nil", urlString)
		let matches = (try? context.fetch(request)) ?? []

		return matches.contains { media in
			guard let trackable = media.trackable, !media.isDeleted, !trackable.isDeleted else { return false }
			let entries = (trackable.entries as? Set<LocalLibraryEntry>) ?? []

			return entries.contains { !$0.isDeleted }
		}
	}

	/// Returns a sort key derived from the supplied title, lowercased with the leading English article stripped.
	///
	/// - Parameter value: The candidate title or sort key from the server.
	///
	/// - Returns: A normalised sort key.
	static func normalizedSortKey(_ value: String?) -> String? {
		guard let trimmed = value?.trimmingCharacters(in: .whitespacesAndNewlines), !trimmed.isEmpty else { return nil }
		let lowered = trimmed.lowercased()
		for prefix in ["the ", "a ", "an "] where lowered.hasPrefix(prefix) {
			return String(lowered.dropFirst(prefix.count))
		}
		return lowered
	}

	/// Fetches the entry matching the given identity, if present.
	private static func fetch(remoteID: String, userSlug: String, kind: LibraryKind, in context: NSManagedObjectContext) -> LocalLibraryEntry? {
		let request = LocalLibraryEntry.fetchRequest()
		request.predicate = NSPredicate(
			format: "userSlug == %@ AND kindRaw == %d AND remoteID == %@",
			userSlug,
			Int64(kind.rawValue),
			remoteID
		)
		request.fetchLimit = 1
		return try? context.fetch(request).first
	}
}
