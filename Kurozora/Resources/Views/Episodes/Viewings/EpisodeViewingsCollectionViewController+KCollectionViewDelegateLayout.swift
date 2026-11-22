//
//  EpisodeViewingsCollectionViewController+KCollectionViewDelegateLayout.swift
//  Kurozora
//
//  Created by Khoren Katklian on 22/11/2026.
//  Copyright © 2026 Kurozora. All rights reserved.
//

import UIKit

extension EpisodeViewingsCollectionViewController {
	override func createLayout() -> UICollectionViewLayout? {
		return UICollectionViewCompositionalLayout { [weak self] _, layoutEnvironment in
			var listConfiguration = UICollectionLayoutListConfiguration(appearance: .insetGrouped)
			listConfiguration.backgroundColor = .clear
			listConfiguration.separatorConfiguration.color = KThemePicker.separatorColor.colorValue
			listConfiguration.trailingSwipeActionsConfigurationProvider = { [weak self] indexPath in
				self?.trailingSwipeActionsConfiguration(at: indexPath)
			}

			return NSCollectionLayoutSection.list(using: listConfiguration, layoutEnvironment: layoutEnvironment)
		}
	}
}
