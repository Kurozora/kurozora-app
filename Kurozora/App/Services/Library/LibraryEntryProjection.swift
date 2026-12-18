//
//  LibraryEntryProjection.swift
//  Kurozora
//
//  Created by Khoren Katklian on 07/12/2026.
//  Copyright © 2026 Kurozora. All rights reserved.
//

import KurozoraKit
import UIKit

/// The values a library cell renders for one library entry.
struct LibraryEntryProjection {
	// MARK: - Properties
	/// The identifier of the trackable the entry points at.
	let trackableID: String

	/// The library kind the entry belongs to.
	let kind: LibraryKind

	/// The library status assigned to the entry.
	let libraryStatus: LibraryStatus

	/// Whether the library's owner has favorited the trackable.
	let isFavorited: Bool

	/// Whether the library's owner has set a reminder on the trackable.
	let isReminded: Bool

	/// Whether the entry is hidden from public views of the library.
	let isHidden: Bool

	/// The library owner's rating of the trackable.
	let rating: Double?

	/// The date the entry was added to the library.
	let createdAt: Date?

	/// The date the entry was last changed.
	let updatedAt: Date?

	/// The trackable's URL-safe slug.
	let slug: String?

	/// The trackable's title.
	let title: String?

	/// The normalized key used for alphabetical ordering.
	let sortTitle: String?

	/// The trackable's tagline.
	let tagline: String?

	/// The trackable's genres joined into a localized display string.
	let genresLocalized: String?

	/// The name of the trackable's studio, publisher or developer.
	let studioName: String?

	/// The localized media-type label.
	let mediaTypeName: String?

	/// The trackable's localized status name.
	let statusName: String?

	/// The name of the trackable's TV rating.
	let tvRatingName: String?

	/// The number of episodes, chapters or editions the trackable has.
	let episodeCount: Int?

	/// The number of seasons or volumes the trackable has.
	let seasonCount: Int?

	/// The duration of an episode in seconds.
	let durationCount: Int?

	/// The popularity ranking of the trackable.
	let popularityRank: Int?

	/// The public average rating of the trackable.
	let publicRating: Double?

	/// The trackable's next broadcast or publication date.
	let airingDate: Date?

	/// The time of day the trackable airs or publishes in Japan.
	let airTime: String?

	/// The date the trackable first aired or published.
	let firstAired: Date?

	/// The trackable's poster.
	let poster: Media?

	/// The trackable's banner.
	let banner: Media?

	/// The moment the entry next airs or publishes.
	var nextAiringDate: Date? {
		return LocalLibraryEntry.nextAiringDate(
			kind: self.kind,
			trackableID: self.trackableID,
			userSlug: User.current?.attributes.slug,
			airingDate: self.airingDate,
			inferredAiringDate: LocalTrackable.inferredAiringDate(
				airingDate: self.airingDate,
				firstAired: self.firstAired,
				airTime: self.airTime,
				durationCount: self.durationCount,
				episodeCount: self.episodeCount
			),
			in: PersistenceController.shared.viewContext
		)
	}

	/// The media-type label and the owner's rating on one line.
	var informationStringShort: String {
		var information = self.mediaTypeName ?? ""
		if let score = self.rating, score > 0 {
			if !information.isEmpty {
				information += " · "
			}
			information += "☆ \(score)"
		}
		return information
	}

	// MARK: - Initializers
	/// Creates a projection of the given local library entry.
	///
	/// - Parameter entry: The local library entry to project.
	init(entry: LocalLibraryEntry) {
		let trackable = entry.trackable

		self.trackableID = entry.trackableID
		self.kind = entry.kind
		self.libraryStatus = entry.libraryStatus
		self.isFavorited = entry.isFavorited
		self.isReminded = entry.isReminded
		self.isHidden = entry.isHidden
		self.rating = entry.review?.score?.doubleValue
		self.createdAt = entry.createdAt
		self.updatedAt = entry.updatedAt

		self.slug = trackable?.slug
		self.title = trackable?.title
		self.sortTitle = trackable?.sortTitle
		self.tagline = trackable?.tagline
		self.genresLocalized = trackable?.genresLocalized
		self.studioName = trackable?.studioName
		self.mediaTypeName = trackable?.mediaTypeName
		self.statusName = trackable?.statusName
		self.tvRatingName = trackable?.tvRatingName
		self.episodeCount = trackable?.episodeCount?.intValue
		self.seasonCount = trackable?.seasonCount?.intValue
		self.durationCount = trackable?.durationCount?.intValue
		self.popularityRank = trackable?.popularityRank?.intValue
		self.publicRating = trackable?.publicRating?.doubleValue
		self.airingDate = trackable?.airingDate
		self.airTime = trackable?.airTime
		self.firstAired = trackable?.firstAired
		self.poster = trackable?.poster?.media
		self.banner = trackable?.banner?.media
	}

	/// Creates a projection of the given library index rows.
	///
	/// - Parameters:
	///    - entry: The library entry row.
	///    - trackable: The trackable row the entry points at.
	init(entry: LibrarySyncEntry, trackable: LibrarySyncTrackable) {
		self.trackableID = entry.trackableID
		self.kind = LibraryKind(rawValue: entry.kind) ?? .shows
		self.libraryStatus = LibraryStatus(rawValue: entry.status) ?? .none
		self.isFavorited = entry.isFavorited
		self.isReminded = entry.isReminded
		self.isHidden = entry.isHidden
		self.rating = entry.review?.score
		self.createdAt = entry.createdAt.map { Date(timeIntervalSince1970: TimeInterval($0)) }
		self.updatedAt = entry.updatedAt.map { Date(timeIntervalSince1970: TimeInterval($0)) }

		self.slug = trackable.slug
		self.title = trackable.title
		self.sortTitle = LocalTrackable.normalizedSortKey(trackable.sortTitle ?? trackable.title)
		self.tagline = trackable.tagline
		self.genresLocalized = trackable.genresLocalized
		self.studioName = trackable.studioName
		self.mediaTypeName = trackable.mediaTypeName
		self.statusName = trackable.statusName
		self.tvRatingName = trackable.tvRatingName
		self.episodeCount = trackable.episodeCount
		self.seasonCount = trackable.seasonCount
		self.durationCount = trackable.durationCount
		self.popularityRank = trackable.popularityRank
		self.publicRating = trackable.publicRating
		self.airingDate = trackable.airingDate.map { Date(timeIntervalSince1970: TimeInterval($0)) }
		self.airTime = trackable.airTime
		self.firstAired = trackable.firstAired.map { Date(timeIntervalSince1970: TimeInterval($0)) }
		self.poster = trackable.poster
		self.banner = trackable.banner
	}

	// MARK: - Functions
	/// Sets the poster image on the given image view.
	///
	/// - Parameter imageView: The image view on which to set the poster.
	func posterImage(imageView: UIImageView?) {
		guard let imageView = imageView else { return }
		imageView.image = nil

		if let backgroundColor = self.poster?.backgroundColor {
			imageView.backgroundColor = UIColor(hexString: backgroundColor)
		} else {
			imageView.theme_backgroundColor = KThemePicker.tableViewCellBackgroundColor.rawValue
		}

		imageView.setLibraryImage(with: self.poster?.url ?? "", media: self.poster, in: .poster, placeholder: .Placeholders.showPoster)
	}

	/// Sets the banner image on the given image view.
	///
	/// - Parameter imageView: The image view on which to set the banner.
	func bannerImage(imageView: UIImageView?) {
		guard let imageView = imageView else { return }
		imageView.image = nil

		if let backgroundColor = self.banner?.backgroundColor ?? self.poster?.backgroundColor {
			imageView.backgroundColor = UIColor(hexString: backgroundColor)
		} else {
			imageView.theme_backgroundColor = KThemePicker.tableViewCellBackgroundColor.rawValue
		}

		if let banner = self.banner {
			imageView.setLibraryImage(with: banner.url, media: banner, in: .banner, placeholder: .Placeholders.showBanner)
		} else {
			imageView.setLibraryImage(with: self.poster?.url ?? "", media: self.poster, in: .poster, placeholder: .Placeholders.showBanner)
		}
	}
}
