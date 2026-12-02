//
//  GameDetailsCollectionViewController+UICollectionViewDelegate.swift
//  Kurozora
//
//  Created by Khoren Katklian on 01/03/2023.
//  Copyright © 2023 Kurozora. All rights reserved.
//

import KurozoraKit
import UIKit

extension GameDetailsCollectionViewController {
	override func collectionView(_ collectionView: UICollectionView, didSelectItemAt indexPath: IndexPath) {
		switch self.snapshot.sectionIdentifiers[indexPath.section] {
		case .badge:
			guard let gameDetailBadge = GameDetail.Badge(rawValue: indexPath.item) else { return }
			switch gameDetailBadge {
			case .rating:
				guard let sectionIndex = self.snapshot.indexOfSection(SectionLayoutKind.rating) else { return }
				collectionView.safeScrollToItem(at: IndexPath(row: 0, section: sectionIndex), at: .centeredVertically, animated: true)
				return
			case .season:
				if self.game?.attributes.startedAt != nil, self.game?.attributes.publicationSeason != nil {
					self.show(.seasonalBrowseSegue, sender: nil)
				} else if let sectionIndex = self.snapshot.indexOfSection(SectionLayoutKind.information) {
					collectionView.safeScrollToItem(at: IndexPath(row: GameDetail.Information.publicationDates.rawValue, section: sectionIndex), at: .centeredVertically, animated: true)
				}
				return
			case .rank:
				self.show(.topChartsSegue, sender: nil)
				return
			case .tvRating:
				guard let gameIdentity = self.gameIdentity else { return }
				self.show(.parentalGuideSegue, sender: gameIdentity)
				return
			case .studio:
				guard let sectionIndex = self.snapshot.indexOfSection(SectionLayoutKind.moreByStudio) else { return }
				let indexPath = IndexPath(row: 0, section: sectionIndex)
				self.show(.gamesListSegue, sender: indexPath)
				return
			case .country:
				guard let sectionIndex = self.snapshot.indexOfSection(SectionLayoutKind.information) else { return }
				collectionView.safeScrollToItem(at: IndexPath(row: GameDetail.Information.countryOfOrigin.rawValue, section: sectionIndex), at: .centeredVertically, animated: true)
				return
			case .language:
				guard let sectionIndex = self.snapshot.indexOfSection(SectionLayoutKind.information) else { return }
				collectionView.safeScrollToItem(at: IndexPath(row: GameDetail.Information.languages.rawValue, section: sectionIndex), at: .centeredVertically, animated: true)
				return
			}
		case .information:
			guard GameDetail.Information(rawValue: indexPath.item) == .languages else { return }
			guard let gameIdentity = self.gameIdentity else { return }
			self.presentLanguages(for: .game(gameIdentity))
		case .countdown:
			guard let sectionIndex = self.snapshot.indexOfSection(SectionLayoutKind.information) else { return }
			collectionView.safeScrollToItem(at: IndexPath(row: GameDetail.Information.publication.rawValue, section: sectionIndex), at: .centeredVertically, animated: true)
		case .cast:
			guard
				let cast = self.cachedItem(at: indexPath) as? Cast,
				let character = cast.relationships.characters.data.first
			else { return }
			self.show(.characterDetailsSegue, sender: character)
		case .staff:
			guard let person = self.staff[safe: indexPath.item]?.relationships.person.data.first else { return }
			self.show(.personDetailsSegue, sender: person)
		case .studios:
			guard let studio = self.cachedItem(at: indexPath) as? Studio else { return }
			self.show(.studioDetailsSegue, sender: studio)
		case .moreByStudio:
			guard let game = self.cachedItem(at: indexPath) as? Game else { return }
			self.show(.gameDetailsSegue, sender: game)
		case .relatedGames:
			guard let game = self.relatedGames[safe: indexPath.item]?.game else { return }
			self.show(.gameDetailsSegue, sender: game)
		case .relatedShows:
			guard let show = self.relatedShows[safe: indexPath.item]?.show else { return }
			self.show(.showDetailsSegue, sender: show)
		case .relatedLiteratures:
			guard let literature = self.relatedLiteratures[safe: indexPath.item]?.literature else { return }
			self.show(.literatureDetailsSegue, sender: literature)
		case .reviews:
			guard let itemKind = self.dataSource.itemIdentifier(for: indexPath) else { return }
			switch itemKind {
			case .review(let review):
				self.present(.reviewDetailsSegue, sender: self.reviews.first { $0.id == review.id } ?? review)
			default: break
			}
		default: return
		}
	}

	// MARK: - Managing Context Menus
	override func collectionView(_ collectionView: UICollectionView, contextMenuConfigurationForItemAt indexPath: IndexPath, point: CGPoint) -> UIContextMenuConfiguration? {
		let collectionViewCell = collectionView.cellForItem(at: indexPath)

		switch self.snapshot.sectionIdentifiers[indexPath.section] {
		case .header, .badge, .countdown, .synopsis, .rateAndReview, .rating, .information, .sosumi:
			return nil
		case .reviews:
			guard let itemKind = self.dataSource.itemIdentifier(for: indexPath) else { return nil }
			switch itemKind {
			case .review(let review):
				let currentReview = self.reviews.first { $0.id == review.id } ?? review
				return currentReview.contextMenuConfiguration(in: self, userInfo: nil, sourceView: collectionViewCell?.contentView, barButtonItem: nil)
			default:
				return nil
			}
		case .cast:
			guard let cast = self.cachedItem(at: indexPath) as? Cast else { return nil }
			return cast.contextMenuConfiguration(in: self, userInfo: ["indexPath": indexPath], sourceView: collectionViewCell?.contentView, barButtonItem: nil)
		case .staff:
			guard let person = self.staff[safe: indexPath.item]?.relationships.person.data.first else { return nil }
			return person.contextMenuConfiguration(in: self, userInfo: ["indexPath": indexPath], sourceView: collectionViewCell?.contentView, barButtonItem: nil)
		case .studios:
			guard let studio = self.cachedItem(at: indexPath) as? Studio else { return nil }
			return studio.contextMenuConfiguration(in: self, userInfo: ["indexPath": indexPath], sourceView: collectionViewCell?.contentView, barButtonItem: nil)
		case .moreByStudio:
			guard let game = self.cachedItem(at: indexPath) as? Game else { return nil }
			return game.contextMenuConfiguration(in: self, userInfo: ["indexPath": indexPath], sourceView: collectionViewCell?.contentView, barButtonItem: nil)
		case .relatedGames:
			return self.relatedGames[indexPath.item].game.contextMenuConfiguration(in: self, userInfo: ["indexPath": indexPath], sourceView: collectionViewCell?.contentView, barButtonItem: nil)
		case .relatedShows:
			return self.relatedShows[indexPath.item].show.contextMenuConfiguration(in: self, userInfo: ["indexPath": indexPath], sourceView: collectionViewCell?.contentView, barButtonItem: nil)
		case .relatedLiteratures:
			return self.relatedLiteratures[indexPath.item].literature.contextMenuConfiguration(in: self, userInfo: ["indexPath": indexPath], sourceView: collectionViewCell?.contentView, barButtonItem: nil)
		}
	}
}
