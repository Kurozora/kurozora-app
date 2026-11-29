//
//  AiringSlot.swift
//  Kurozora
//
//  Created by Khoren Katklian on 13/09/2026.
//  Copyright © 2026 Kurozora. All rights reserved.
//

import Foundation
import KurozoraKit

/// A show's upcoming broadcast.
struct AiringSlot {
	// MARK: - Properties
	/// The identifier of the show.
	let showID: String

	/// The name of the show.
	let showTitle: String

	/// The identifier of the earliest episode the broadcast carries.
	let episodeID: String

	/// The identifiers of every episode the broadcast carries, earliest first.
	let episodeIDs: [String]

	/// The number of the earliest episode within its season.
	let episodeNumber: Int

	/// The URLs of the art the reminder shows, most specific first.
	let artURLStrings: [String]

	/// The moment the broadcast starts.
	let airingDate: Date

	/// The identifier the scheduled reminder carries.
	var identifier: String {
		return "\(AiringNotificationScheduler.episodeIdentifierPrefix)\(self.episodeID)"
	}

	/// The message the reminder carries.
	var body: String {
		guard self.episodeIDs.count > 1 else {
			return L10n.newEpisodeOutNow(self.episodeNumber, self.showTitle)
		}

		return L10n.newEpisodesOutNow(self.episodeIDs.count, self.showTitle)
	}

	/// The payload the reminder routes on.
	var userInfo: [String: Any] {
		return [
			"SHOW_ID": self.showID,
			"EPISODE_ID": self.episodeID,
			"EPISODE_IDS": self.episodeIDs,
			"path": "\(Scheme.episode.rawValue)/\(self.episodeID)"
		]
	}
}
