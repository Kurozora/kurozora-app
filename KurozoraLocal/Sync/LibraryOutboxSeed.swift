//
//  LibraryOutboxSeed.swift
//  Kurozora
//
//  Created by Khoren Katklian on 26/07/2026.
//  Copyright © 2026 Kurozora. All rights reserved.
//

import Foundation
import KurozoraKit

/// A denormalized display snapshot used to seed a placeholder `LocalLibraryEntry` created offline.
nonisolated struct LibraryOutboxSeed: Codable, Sendable {
	var title: String?
	var sortTitle: String?
	var tagline: String?
	var poster: Media?
	var banner: Media?
	var genresLocalized: String?
	var statusName: String?
	var airingDate: Date?
	var durationCount: Int?
	var mediaTypeName: String?
	var popularityRank: Int?
	var publicRating: Double?
	var slug: String?
}

// MARK: - Show
extension LibraryOutboxSeed {
	/// Builds the display snapshot for a show being added to the library.
	///
	/// - Parameter show: The show the snapshot describes.
	init(show: Show) {
		self.init(
			title: show.attributes.title,
			sortTitle: LocalLibraryEntry.normalizedSortKey(show.attributes.title),
			tagline: show.attributes.tagline,
			poster: show.attributes.poster,
			banner: show.attributes.banner,
			genresLocalized: show.attributes.genres?.joined(separator: ", "),
			statusName: show.attributes.status.name,
			airingDate: show.attributes.nextBroadcastAt,
			durationCount: show.attributes.durationCount,
			mediaTypeName: show.attributes.type.name,
			popularityRank: show.attributes.stats?.rankTotal,
			publicRating: show.attributes.stats?.ratingAverage,
			slug: show.attributes.slug
		)
	}
}

// MARK: - Literature
extension LibraryOutboxSeed {
	/// Builds the display snapshot for a literature being added to the library.
	///
	/// - Parameter literature: The literature the snapshot describes.
	init(literature: Literature) {
		self.init(
			title: literature.attributes.title,
			sortTitle: LocalLibraryEntry.normalizedSortKey(literature.attributes.title),
			tagline: literature.attributes.tagline,
			poster: literature.attributes.poster,
			banner: literature.attributes.banner,
			genresLocalized: literature.attributes.genres?.joined(separator: ", "),
			statusName: literature.attributes.status.name,
			airingDate: literature.attributes.nextPublicationAt,
			durationCount: literature.attributes.durationCount,
			mediaTypeName: literature.attributes.type.name,
			popularityRank: literature.attributes.stats?.rankTotal,
			publicRating: literature.attributes.stats?.ratingAverage,
			slug: literature.attributes.slug
		)
	}
}
