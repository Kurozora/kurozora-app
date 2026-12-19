//
//  DetailHeaderConfiguration.swift
//  Kurozora
//
//  Created by Khoren Katklian on 12/09/2026.
//  Copyright © 2026 Kurozora. All rights reserved.
//

import KurozoraKit
import UIKit

/// The values a detail header presents.
struct DetailHeaderConfiguration {
	// MARK: - Properties
	/// The library kind of the presented item.
	let libraryKind: LibraryKind

	/// The item's title.
	let title: String

	/// The line of tags shown below the title.
	let tags: String?

	/// The name of the item's airing or publishing status.
	let statusName: String?

	/// The color of the item's airing or publishing status.
	let statusColorHex: String?

	/// The item's overall rank.
	let rank: Int

	/// The source URL of the item's poster.
	let posterURLString: String

	/// The item's poster.
	let poster: Media?

	/// The item's banner.
	let banner: Media?

	/// The color behind the item's poster.
	let posterBackgroundColorHex: String?

	/// The color space of the color behind the item's poster.
	let posterColorSpace: ColorSpace?

	/// The source URL of the item's banner.
	let bannerURLString: String

	/// The color behind the item's banner.
	let bannerBackgroundColorHex: String?

	/// The color space of the color behind the item's banner.
	let bannerColorSpace: ColorSpace?

	/// The URL of the item's trailer.
	let trailerURLString: String?

	/// The item's synopsis.
	let synopsis: String?

	// MARK: - Initializers
	/// Creates a configuration presenting the given show.
	///
	/// - Parameter show: The show to present.
	init(show: Show) {
		self.libraryKind = .shows
		self.title = show.attributes.title
		self.tags = show.attributes.informationString
		self.statusName = show.attributes.status.name
		self.statusColorHex = show.attributes.status.color
		self.rank = show.attributes.stats?.rankTotal ?? 0
		self.posterURLString = show.attributes.poster?.url ?? ""
		self.poster = show.attributes.poster
		self.banner = show.attributes.banner
		self.posterBackgroundColorHex = show.attributes.poster?.backgroundColor
		self.posterColorSpace = show.attributes.poster?.colorSpace
		self.bannerURLString = show.attributes.banner?.url ?? show.attributes.poster?.url ?? ""
		self.bannerBackgroundColorHex = show.attributes.banner?.backgroundColor
		self.bannerColorSpace = show.attributes.banner?.colorSpace
		self.trailerURLString = show.attributes.videoUrl
		self.synopsis = show.attributes.synopsis
	}

	/// Creates a configuration presenting the given literature.
	///
	/// - Parameter literature: The literature to present.
	init(literature: Literature) {
		self.libraryKind = .literatures
		self.title = literature.attributes.title
		self.tags = literature.attributes.informationString
		self.statusName = literature.attributes.status.name
		self.statusColorHex = literature.attributes.status.color
		self.rank = literature.attributes.stats?.rankTotal ?? 0
		self.posterURLString = literature.attributes.poster?.url ?? ""
		self.poster = literature.attributes.poster
		self.banner = literature.attributes.banner
		self.posterBackgroundColorHex = literature.attributes.poster?.backgroundColor
		self.posterColorSpace = literature.attributes.poster?.colorSpace
		self.bannerURLString = literature.attributes.banner?.url ?? literature.attributes.poster?.url ?? ""
		self.bannerBackgroundColorHex = literature.attributes.banner?.backgroundColor
		self.bannerColorSpace = literature.attributes.banner?.colorSpace
		self.trailerURLString = nil
		self.synopsis = literature.attributes.synopsis
	}

	/// Creates a configuration presenting the given game.
	///
	/// - Parameter game: The game to present.
	init(game: Game) {
		self.libraryKind = .games
		self.title = game.attributes.title
		self.tags = game.attributes.informationString
		self.statusName = game.attributes.status.name
		self.statusColorHex = game.attributes.status.color
		self.rank = game.attributes.stats?.rankTotal ?? 0
		self.posterURLString = game.attributes.poster?.url ?? ""
		self.poster = game.attributes.poster
		self.banner = game.attributes.banner
		self.posterBackgroundColorHex = game.attributes.poster?.backgroundColor
		self.posterColorSpace = game.attributes.poster?.colorSpace
		self.bannerURLString = game.attributes.banner?.url ?? game.attributes.poster?.url ?? ""
		self.bannerBackgroundColorHex = game.attributes.banner?.backgroundColor
		self.bannerColorSpace = game.attributes.banner?.colorSpace
		self.trailerURLString = nil
		self.synopsis = game.attributes.synopsis
	}

	/// Creates a configuration presenting the given cached library entry.
	///
	/// - Parameter entry: The cached library entry to present.
	init(entry: LocalLibraryEntry) {
		let trackable = entry.trackable

		self.libraryKind = entry.kind
		self.title = trackable?.title ?? ""
		self.tags = LibraryEntryProjection(entry: entry).informationStringShort
		self.statusName = trackable?.statusName
		self.statusColorHex = AiringStatusStore.shared.colorHex(forStatusName: trackable?.statusName)
		self.rank = trackable?.popularityRank?.intValue ?? 0
		self.posterURLString = trackable?.poster?.url ?? ""
		self.poster = trackable?.poster?.media
		self.banner = trackable?.banner?.media
		self.posterBackgroundColorHex = trackable?.poster?.backgroundColor
		self.posterColorSpace = trackable?.poster?.media.colorSpace
		self.bannerURLString = trackable?.banner?.url ?? trackable?.poster?.url ?? ""
		self.bannerBackgroundColorHex = trackable?.banner?.backgroundColor ?? trackable?.poster?.backgroundColor
		self.bannerColorSpace = (trackable?.banner ?? trackable?.poster)?.media.colorSpace
		self.trailerURLString = nil
		self.synopsis = nil
	}

}
