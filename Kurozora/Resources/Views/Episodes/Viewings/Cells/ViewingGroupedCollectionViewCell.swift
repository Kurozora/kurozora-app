//
//  ViewingGroupedCollectionViewCell.swift
//  Kurozora
//
//  Created by Khoren Katklian on 22/11/2026.
//  Copyright © 2026 Kurozora. All rights reserved.
//

import UIKit

/// A themed row of an inset grouped viewing list.
class ViewingGroupedCollectionViewCell: UICollectionViewListCell {
	override func updateConfiguration(using state: UICellConfigurationState) {
		var backgroundConfiguration = UIBackgroundConfiguration.listGroupedCell().updated(for: state)
		backgroundConfiguration.backgroundColor = state.isHighlighted || state.isSelected ? KThemePicker.tableViewCellSelectedBackgroundColor.colorValue : KThemePicker.tableViewCellBackgroundColor.colorValue
		self.backgroundConfiguration = backgroundConfiguration
	}
}
