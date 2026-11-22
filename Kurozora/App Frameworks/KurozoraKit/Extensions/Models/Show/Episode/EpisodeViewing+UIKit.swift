//
//  EpisodeViewing+UIKit.swift
//  Kurozora
//
//  Created by Khoren Katklian on 22/11/2026.
//  Copyright © 2026 Kurozora. All rights reserved.
//

import KurozoraKit
import UIKit

@MainActor extension EpisodeViewing {
	/// The date of the viewing as shown to the user.
	var dateString: String {
		guard let watchedAt = self.attributes.watchedAt else { return L10n.dateUnknown }

		switch self.attributes.datePrecision {
		case .exact:
			let formatter = DateFormatter.app
			formatter.dateStyle = .medium
			formatter.timeStyle = .short
			return formatter.string(from: watchedAt)
		case .day:
			let formatter = DateFormatter.app
			formatter.timeZone = Self.storedDayTimeZone
			formatter.dateStyle = .medium
			formatter.timeStyle = .none
			return formatter.string(from: watchedAt)
		case .unknown:
			return L10n.dateUnknown
		}
	}

	/// The source of the viewing as shown to the user.
	var sourceString: String? {
		switch self.attributes.source {
		case .manual:
			return L10n.viewingSourceManual
		case .scrobble:
			return L10n.viewingSourceScrobble
		case .import:
			return L10n.viewingSourceImport
		case .unknown:
			return nil
		}
	}

	/// The date the viewing editor starts with.
	var editableDate: Date? {
		guard let watchedAt = self.attributes.watchedAt else { return nil }

		switch self.attributes.datePrecision {
		case .exact:
			return watchedAt
		case .day:
			var storedCalendar = Calendar(identifier: .gregorian)
			storedCalendar.timeZone = Self.storedDayTimeZone

			var userCalendar = Calendar(identifier: .gregorian)
			userCalendar.timeZone = .app

			var dateComponents = storedCalendar.dateComponents([.year, .month, .day], from: watchedAt)
			dateComponents.hour = 12
			return userCalendar.date(from: dateComponents)
		case .unknown:
			return nil
		}
	}

	/// The timezone of the day stored for a viewing without a time.
	private static var storedDayTimeZone: TimeZone {
		return TimeZone(secondsFromGMT: 0) ?? .current
	}
}
