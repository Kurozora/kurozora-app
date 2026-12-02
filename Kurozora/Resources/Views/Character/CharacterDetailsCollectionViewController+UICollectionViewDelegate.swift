//
//  CharacterDetailsCollectionViewController+UICollectionViewDelegate.swift
//  Kurozora
//
//  Created by Khoren Katklian on 24/02/2021.
//  Copyright © 2021 Kurozora. All rights reserved.
//

import KurozoraKit
import UIKit

extension CharacterDetailsCollectionViewController {
	override func collectionView(_ collectionView: UICollectionView, didSelectItemAt indexPath: IndexPath) {
		switch self.snapshot.sectionIdentifiers[indexPath.section] {
		case .shows:
			guard let show = self.cachedItem(at: indexPath) as? Show else { return }
			self.show(.showDetailsSegue, sender: show)
		case .episodes:
			guard let episode = self.cachedItem(at: indexPath) as? Episode else { return }
			self.show(.episodeDetailsSegue, sender: episode)
		case .literatures:
			guard let literature = self.cachedItem(at: indexPath) as? Literature else { return }
			self.show(.literatureDetailsSegue, sender: literature)
		case .games:
			guard let game = self.cachedItem(at: indexPath) as? Game else { return }
			self.show(.gameDetailsSegue, sender: game)
		case .people:
			guard let person = self.cachedItem(at: indexPath) as? Person else { return }
			self.show(.personDetailsSegue, sender: person)
		case .reviews:
			guard let review = self.review(at: indexPath) else { return }
			self.present(.reviewDetailsSegue, sender: review)
		default: break
		}
	}

	// MARK: - Managing Context Menus
	override func collectionView(_ collectionView: UICollectionView, contextMenuConfigurationForItemAt indexPath: IndexPath, point: CGPoint) -> UIContextMenuConfiguration? {
		let collectionViewCell = collectionView.cellForItem(at: indexPath)

		switch self.snapshot.sectionIdentifiers[indexPath.section] {
		case .reviews:
			guard let review = self.review(at: indexPath) else { return nil }
			return review.contextMenuConfiguration(in: self, userInfo: nil, sourceView: collectionViewCell?.contentView, barButtonItem: nil)
		case .shows:
			guard let show = self.cachedItem(at: indexPath) as? Show else { return nil }
			return show.contextMenuConfiguration(in: self, userInfo: ["indexPath": indexPath], sourceView: collectionViewCell?.contentView, barButtonItem: nil)
		case .episodes:
			guard let episode = self.cachedItem(at: indexPath) as? Episode else { return nil }
			return episode.contextMenuConfiguration(in: self, userInfo: ["indexPath": indexPath], sourceView: collectionViewCell?.contentView, barButtonItem: nil)
		case .literatures:
			guard let literature = self.cachedItem(at: indexPath) as? Literature else { return nil }
			return literature.contextMenuConfiguration(in: self, userInfo: ["indexPath": indexPath], sourceView: collectionViewCell?.contentView, barButtonItem: nil)
		case .games:
			guard let game = self.cachedItem(at: indexPath) as? Game else { return nil }
			return game.contextMenuConfiguration(in: self, userInfo: ["indexPath": indexPath], sourceView: collectionViewCell?.contentView, barButtonItem: nil)
		case .people:
			guard let person = self.cachedItem(at: indexPath) as? Person else { return nil }
			return person.contextMenuConfiguration(in: self, userInfo: ["indexPath": indexPath], sourceView: collectionViewCell?.contentView, barButtonItem: nil)
		default: break
		}

		return nil
	}
}
