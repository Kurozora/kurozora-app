//
//  GameAttributes+UIKit.swift
//  Kurozora
//
//  Created by Khoren Katklian on 01/03/2023.
//  Copyright © 2023 Kurozora. All rights reserved.
//

import KurozoraKit
import UIKit

@MainActor extension Game.Attributes {
	// MARK: - Properties
	/// Returns a string containing all the necessary information of a game. If one of the informations is missing then that particular part is omitted.
	///
	/// ```swift
	/// "Full Game · R15+ · 25 editions · 25 minutes · Spring 2016"
	/// ```
	var informationString: String {
		var informationString = "\(self.type.name) · \(self.tvRating.name)"

		// Add the edition count
		if self.editionCount != 0 {
			informationString += " · " + L10n.editionCount(self.editionCount)
		}

		// Add the duration
		informationString += " · \(self.duration)"

		// Add the year
		if let publicationYear = self.startedAt?.components.year {
			informationString += " · "
			if let publicationSeason = self.publicationSeason {
				informationString += "\(publicationSeason) "
			}
			informationString += "\(publicationYear)"
		}

		return informationString
	}

	/// Returns a short version of the game information. If one of the informations is missing then that particular part is omitted.
	///
	/// ```swift
	/// "Full Game · ✓ 25% · ☆ 5"
	/// ```
	var informationStringShort: String {
		var informationString = ""
		informationString += "\(self.type.name)"

		// TODO: Add completion percentage to the short information string
//		if let completionPercentage = self.completionPercentage {
//			informationString += " · ✓ \(completionPercentage)/\(self.episodeCount)"
//		}

		return informationString
	}

	/// Returns the date the game will be published on.
	var publicationDate: Date? {
		guard let publicationDay = self.publicationDay, let publicationTime = self.publicationTime else { return nil }
		return Date(from: "\(publicationDay) at \(publicationTime)")
	}

	/// A string describing when the game is published.
	var publicationString: String? {
		let date: Date?

		if let nextPublicationAt = self.publicationDate {
			date = nextPublicationAt
		} else if let publicationTime = self.publicationTime {
			date = self.startedAt?.settingTime(from: publicationTime)
		} else {
			date = self.startedAt
		}

		guard let publicationAt = date else { return nil }
		let dateFormatter = DateFormatter.app
		dateFormatter.setLocalizedDateFormatFromTemplate("EEEE")

		let timeString = DateFormatter.broadcastTime.string(from: publicationAt)
		let weekdayString = dateFormatter.string(from: publicationAt)

		return L10n.scheduleDayTime(weekdayString, timeString)
	}

	// MARK: - Functions
	/// Set the poster.
	///
	/// If the game has no poster image, then a placeholder game poster image is used.
	///
	/// - Parameter imageView: The image view on which to set the poster image.
	func posterImage(imageView: UIImageView) {
		imageView.image = nil

		if let backgroundColor = self.poster?.backgroundColor {
			imageView.backgroundColor = UIColor(hexString: backgroundColor)
		} else {
			imageView.theme_backgroundColor = KThemePicker.tableViewCellBackgroundColor.rawValue
		}

		imageView.setImage(with: self.poster, in: .poster, placeholder: .Placeholders.showPoster)
	}

	/// Set the banner.
	///
	/// If the game has no banner image, then a placeholder game banner image is used.
	///
	/// - Parameter imageView: The image view on which to set the banner image.
	func bannerImage(imageView: UIImageView) {
		imageView.image = nil

		if let backgroundColor = self.banner?.backgroundColor {
			imageView.backgroundColor = UIColor(hexString: backgroundColor)
		} else {
			imageView.theme_backgroundColor = KThemePicker.tableViewCellBackgroundColor.rawValue
		}

		if let banner = self.banner {
			imageView.setImage(with: banner, in: .banner, placeholder: .Placeholders.showBanner)
		} else {
			imageView.setImage(with: self.poster, in: .poster, placeholder: .Placeholders.showBanner)
		}
	}

	/// The line naming the title's genres and when it lands.
	var trailerMetaLine: String {
		var parts: [String] = []

		if let genres = self.genres, !genres.isEmpty {
			parts.append(genres.prefix(3).joined(separator: ", "))
		}

		if let startedAt = self.startedAt {
			parts.append(startedAt.monthAndYear)
		}

		return parts.joined(separator: " · ")
	}

}
