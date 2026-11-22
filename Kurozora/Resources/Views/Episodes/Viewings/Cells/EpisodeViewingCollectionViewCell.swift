//
//  EpisodeViewingCollectionViewCell.swift
//  Kurozora
//
//  Created by Khoren Katklian on 22/11/2026.
//  Copyright © 2026 Kurozora. All rights reserved.
//

import UIKit

/// A row of an episode's viewing history.
class EpisodeViewingCollectionViewCell: ViewingGroupedCollectionViewCell {
	// MARK: - Properties
	/// The date of the viewing.
	private var dateString = ""

	/// The order and source of the viewing.
	private var detailsString: String?

	// MARK: - Functions
	/// Configures the cell with the given viewing details.
	///
	/// - Parameters:
	///    - dateString: The date of the viewing.
	///    - detailsString: The order and source of the viewing.
	func configure(dateString: String, detailsString: String?) {
		self.dateString = dateString
		self.detailsString = detailsString
		self.accessories = [
			.disclosureIndicator(options: UICellAccessory.DisclosureIndicatorOptions(tintColor: KThemePicker.tableViewCellChevronColor.colorValue))
		]
		self.setNeedsUpdateConfiguration()
	}

	override func updateConfiguration(using state: UICellConfigurationState) {
		super.updateConfiguration(using: state)

		let isEmphasized = state.isHighlighted || state.isSelected

		var contentConfiguration = UIListContentConfiguration.subtitleCell().updated(for: state)
		contentConfiguration.text = self.dateString
		contentConfiguration.secondaryText = self.detailsString
		contentConfiguration.textProperties.font = .preferredFont(forTextStyle: .body)
		contentConfiguration.textProperties.color = isEmphasized ? KThemePicker.tableViewCellSelectedTitleTextColor.colorValue : KThemePicker.tableViewCellTitleTextColor.colorValue
		contentConfiguration.secondaryTextProperties.font = .preferredFont(forTextStyle: .subheadline)
		contentConfiguration.secondaryTextProperties.color = isEmphasized ? KThemePicker.tableViewCellSelectedSubTextColor.colorValue : KThemePicker.tableViewCellSubTextColor.colorValue
		self.contentConfiguration = contentConfiguration
	}
}
