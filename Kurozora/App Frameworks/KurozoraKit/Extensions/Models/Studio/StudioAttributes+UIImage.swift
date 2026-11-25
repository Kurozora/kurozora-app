//
//  StudioAttributes+UIImage.swift
//  Kurozora
//
//  Created by Khoren Katklian on 22/05/2022.
//  Copyright © 2022 Kurozora. All rights reserved.
//

import KurozoraKit
import UIKit

extension Studio.Attributes {
	// MARK: - Properties
	/// Returns a placeholder `UIImage` for the studio's profile using the studio's initials if available, otherwise a placeholder studio image is returned.
	///
	/// - Returns: a placeholder `UIImage` for the studio's profile using the studio's initials if available, otherwise a placeholder profile image is returned.
	var profilePlaceholderImage: UIImage {
		let studioNameInitials = self.name.initials
		return studioNameInitials.toImage(withFrameSize: CGRect(x: 0, y: 0, width: 300, height: 300), placeholder: .Placeholders.studioProfile)
	}

	/// Returns a placeholder `UIImage` for the studio's banner.
	///
	/// - Returns: a placeholder `UIImage` studio's banner.
	var bannerPlaceholderImage: UIImage {
		return .Placeholders.studioProfile
	}

	/// Returns a placeholder `UIImage` for the studio's logo.
	///
	/// - Returns: a placeholder `UIImage` studio's logo.
	var logoPlaceholderImage: UIImage {
		return .Placeholders.studioProfile
	}

	// MARK: - Functions
	/// Set the studio's profile image.
	///
	/// If the studio has no profile image set, then a placeholder image is applied.
	///
	/// - Parameter imageView: The image view on which to set the profile image.
	func profileImage(imageView: UIImageView) {
		imageView.setImage(with: self.profile?.url ?? "", placeholder: self.profilePlaceholderImage)
	}

	/// Set the studio's banner image.
	///
	/// If the studio has no banner image set, then a placeholder image is applied.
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
			imageView.setImage(with: banner, in: .banner, placeholder: self.bannerPlaceholderImage)
		} else {
			imageView.setImage(with: self.profile?.url ?? self.logo?.url ?? "", placeholder: self.bannerPlaceholderImage)
		}
	}

	/// Set the studio's banner image.
	///
	/// If the studio has no banner image set, then a placeholder image is applied.
	///
	/// - Parameter imageView: The image view on which to set the banner image.
	func logoImage(imageView: UIImageView) {
		imageView.image = nil

		if let backgroundColor = self.profile?.backgroundColor {
			imageView.backgroundColor = UIColor(hexString: backgroundColor)
		} else {
			imageView.theme_backgroundColor = KThemePicker.tableViewCellBackgroundColor.rawValue
		}

		imageView.setImage(with: self.logo?.url ?? "", placeholder: self.logoPlaceholderImage)
	}
}
