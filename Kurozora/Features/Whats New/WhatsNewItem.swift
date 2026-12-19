//
//  WhatsNewItem.swift
//  Kurozora
//
//  Created by Khoren Katklian on 19/12/2026.
//  Copyright © 2026 Kurozora. All rights reserved.
//

import UIKit

/// A feature shown on the What's New screen.
struct WhatsNewItem {
	// MARK: - Properties
	/// The name of the feature.
	let title: String

	/// The description of the feature.
	let subtitle: String

	/// The symbol of the feature.
	let image: UIImage

	// MARK: - Functions
	/// Creates an item showing the given symbol beside its title and description.
	///
	/// - Parameters:
	///    - title: The name of the feature.
	///    - subtitle: The description of the feature.
	///    - image: The symbol of the feature.
	///
	/// - Returns: The item for the feature.
	static func image(title: String, subtitle: String, image: UIImage) -> WhatsNewItem {
		return WhatsNewItem(title: title, subtitle: subtitle, image: image)
	}
}
