//
//  EpisodeViewingEditorCollectionViewController+KCollectionViewDelegateLayout.swift
//  Kurozora
//
//  Created by Khoren Katklian on 22/11/2026.
//  Copyright © 2026 Kurozora. All rights reserved.
//

import UIKit

extension EpisodeViewingEditorCollectionViewController {
	override func createLayout() -> UICollectionViewLayout? {
		return UICollectionViewCompositionalLayout { _, layoutEnvironment in
			var listConfiguration = UICollectionLayoutListConfiguration(appearance: .insetGrouped)
			listConfiguration.backgroundColor = .clear
			listConfiguration.separatorConfiguration.color = KThemePicker.separatorColor.colorValue

			return NSCollectionLayoutSection.list(using: listConfiguration, layoutEnvironment: layoutEnvironment)
		}
	}
}
