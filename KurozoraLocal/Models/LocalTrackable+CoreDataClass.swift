//
//  LocalTrackable+CoreDataClass.swift
//  Kurozora
//
//  Created by Khoren Katklian on 13/09/2026.
//  Copyright © 2026 Kurozora. All rights reserved.
//

import CoreData
import KurozoraKit

@objc(LocalTrackable)
class LocalTrackable: NSManagedObject {
	// MARK: - Properties
	/// The library kind the trackable belongs to.
	var kind: LibraryKind {
		get { LibraryKind(rawValue: Int(self.kindRaw)) ?? .shows }
		set { self.kindRaw = Int64(newValue.rawValue) }
	}

	/// The trackable's poster.
	var poster: LocalMedia? {
		return LocalMedia.first(in: .poster, of: self.media)
	}

	/// The trackable's banner.
	var banner: LocalMedia? {
		return LocalMedia.first(in: .banner, of: self.media)
	}

	/// The source URLs of the trackable's stored art.
	var artURLStrings: [String] {
		return [self.poster?.url, self.banner?.url].compactMap(\.self)
	}

	/// The next airing inferred from the last known airing and the episode count.
	var inferredAiringDate: Date? {
		return Self.inferredAiringDate(
			airingDate: self.airingDate,
			firstAired: self.firstAired,
			airTime: self.airTime,
			durationCount: self.durationCount?.intValue,
			episodeCount: self.episodeCount?.intValue
		)
	}

	// MARK: - Functions
	/// Returns the next airing inferred from the last known airing and the episode count.
	///
	/// - Parameters:
	///    - airingDate: The last known broadcast or publication date.
	///    - firstAired: The date the trackable first aired.
	///    - airTime: The time of day the trackable airs in Japan.
	///    - durationCount: The duration of an episode in seconds.
	///    - episodeCount: The number of episodes the trackable has.
	///
	/// - Returns: The inferred next airing date.
	static func inferredAiringDate(airingDate: Date?, firstAired: Date?, airTime: String?, durationCount: Int?, episodeCount: Int?) -> Date? {
		let premiereDate = Self.premiereDate(firstAired: firstAired, airTime: airTime)
		guard let anchorDate = airingDate ?? premiereDate else { return nil }

		let secondsInWeek: TimeInterval = 7 * 24 * 60 * 60
		let elapsed = Date().timeIntervalSince(anchorDate) - TimeInterval(durationCount ?? 0)
		let weeksPassed = elapsed > 0 ? (elapsed / secondsInWeek).rounded(.up) : 0
		let nextDate = anchorDate.addingTimeInterval(weeksPassed * secondsInWeek)

		if let premiereDate, let episodeCount, episodeCount > 0 {
			let episodeNumber = Int((nextDate.timeIntervalSince(premiereDate) / secondsInWeek).rounded()) + 1

			if episodeNumber > episodeCount {
				return nil
			}
		}

		return nextDate
	}

	/// Returns the moment a trackable first aired.
	///
	/// - Parameters:
	///    - firstAired: The date the trackable first aired.
	///    - airTime: The time of day the trackable airs in Japan.
	///
	/// - Returns: The premiere date and time.
	private static func premiereDate(firstAired: Date?, airTime: String?) -> Date? {
		guard let firstAired, let airTime else { return nil }

		let timeComponents = airTime.split(separator: ":").compactMap { Int($0) }
		guard timeComponents.count >= 2 else { return nil }

		var utcCalendar = Calendar(identifier: .gregorian)
		utcCalendar.timeZone = TimeZone(identifier: "UTC") ?? .current

		var japanCalendar = Calendar(identifier: .gregorian)
		japanCalendar.timeZone = TimeZone(identifier: "Asia/Tokyo") ?? .current

		var premiereComponents = utcCalendar.dateComponents([.year, .month, .day], from: firstAired)
		premiereComponents.hour = timeComponents[0]
		premiereComponents.minute = timeComponents[1]

		return japanCalendar.date(from: premiereComponents)
	}

	/// Upserts the trackable a sync delta row describes.
	///
	/// - Parameters:
	///    - row: The sync delta row.
	///    - context: The managed object context.
	///
	/// - Returns: The upserted `LocalTrackable`.
	@discardableResult
	static func apply(_ row: LibrarySyncTrackable, in context: NSManagedObjectContext) -> LocalTrackable {
		let kind = LibraryKind(rawValue: row.kind) ?? .shows
		let trackable = Self.fetch(trackableID: row.id, kind: kind, in: context) ?? LocalTrackable(context: context)

		trackable.kindRaw = Int64(kind.rawValue)
		trackable.trackableID = row.id
		trackable.slug = row.slug
		trackable.title = row.title
		trackable.sortTitle = Self.normalizedSortKey(row.sortTitle ?? row.title)
		trackable.tagline = row.tagline
		trackable.updateMedia(poster: row.poster, banner: row.banner)
		trackable.genresLocalized = row.genresLocalized
		trackable.studioName = row.studioName
		trackable.mediaTypeID = row.mediaTypeID.map { NSNumber(value: $0) }
		trackable.mediaTypeName = row.mediaTypeName
		trackable.statusID = row.statusID.map { NSNumber(value: $0) }
		trackable.statusName = row.statusName
		trackable.airingDate = row.airingDate.map { Date(timeIntervalSince1970: TimeInterval($0)) }
		trackable.airTime = row.airTime
		trackable.durationCount = row.durationCount.map { NSNumber(value: $0) }
		trackable.popularityRank = row.popularityRank.map { NSNumber(value: $0) }
		trackable.publicRating = row.publicRating.map { NSNumber(value: $0) }
		trackable.tvRatingID = row.tvRatingID.map { NSNumber(value: $0) }
		trackable.tvRatingName = row.tvRatingName
		trackable.sourceID = row.sourceID.map { NSNumber(value: $0) }
		trackable.countryOfOrigin = row.countryOfOrigin
		trackable.isNSFW = row.isNSFW.map { NSNumber(value: $0) }
		trackable.scheduleDay = row.scheduleDay.map { NSNumber(value: $0) }
		trackable.scheduleSeason = row.scheduleSeason.map { NSNumber(value: $0) }
		trackable.episodeCount = row.episodeCount.map { NSNumber(value: $0) }
		trackable.seasonCount = row.seasonCount.map { NSNumber(value: $0) }
		trackable.firstAired = row.firstAired.map { Date(timeIntervalSince1970: TimeInterval($0)) }
		trackable.lastAired = row.lastAired.map { Date(timeIntervalSince1970: TimeInterval($0)) }

		return trackable
	}

	/// Stores the given poster and banner as the trackable's media.
	///
	/// - Parameters:
	///    - poster: The trackable's poster.
	///    - banner: The trackable's banner.
	func updateMedia(poster: Media?, banner: Media?) {
		guard let context = self.managedObjectContext else { return }

		LocalMedia.upsert(poster, in: .poster, replacing: self.poster, in: context)?.trackable = self
		LocalMedia.upsert(banner, in: .banner, replacing: self.banner, in: context)?.trackable = self
	}

	/// Returns the trackable matching the given identity.
	///
	/// - Parameters:
	///    - trackableID: The server-side primary key of the trackable.
	///    - kind: The library kind of the trackable.
	///    - context: The managed object context.
	///
	/// - Returns: The matching `LocalTrackable`.
	static func fetch(trackableID: String, kind: LibraryKind, in context: NSManagedObjectContext) -> LocalTrackable? {
		let request = LocalTrackable.fetchRequest()
		request.predicate = NSPredicate(format: "kindRaw == %d AND trackableID == %@", Int64(kind.rawValue), trackableID)
		request.fetchLimit = 1

		return (try? context.fetch(request))?.first
	}

	/// Returns a sort key derived from the supplied title.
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
}
