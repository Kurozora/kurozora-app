//
//  EpisodeAttributes+UIKit.swift
//  Kurozora
//
//  Created by Khoren Katklian on 19/12/2021.
//  Copyright © 2021 Kurozora. All rights reserved.
//

import KurozoraKit
import UIKit

@MainActor extension Episode.Attributes {
	// MARK: - Properties
	/// Returns a string containing all the necessary information of a show. If one of the informations is missing then that particular part is omitted.
	///
	/// ```swift
	/// "PG-12 · 50 minutes · S1E1 · April 4, 2016"
	/// ```
	var informationString: String {
		var informationString = "\(self.tvRating?.name ?? "PG-12") · \(self.duration)"

		// Add the season and episode number
		informationString += " · S\(self.seasonNumber)E\(self.number)"

		// Add the start date
		if let startedAt = self.startedAt {
			informationString += " · \(startedAt.formatted(.dateTime.month(.wide).day().year()))"
		}

		return informationString
	}

	/// The season and episode numbers of the episode.
	var seasonEpisodeString: String {
		var seasonEpisodeString = "S\(self.seasonNumber) · E\(self.number)"
		if self.numberTotal != self.number {
			seasonEpisodeString += " (E\(self.numberTotal))"
		}
		return seasonEpisodeString
	}

	// MARK: - Functions
	/// Set the poster.
	///
	/// If the episode has no poster image, then a placeholder episode poster image is used.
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
	/// If the episode has no banner image, then a placeholder episode banner image is used.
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
			imageView.setImage(with: banner, in: .banner, placeholder: .Placeholders.episodeBanner)
		} else {
			imageView.setImage(with: self.poster, in: .poster, placeholder: .Placeholders.episodeBanner)
		}
	}
}
