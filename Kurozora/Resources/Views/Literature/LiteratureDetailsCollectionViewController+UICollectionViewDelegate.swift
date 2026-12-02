//
//  LiteratureDetailsCollectionViewController+UICollectionViewDelegate.swift
//  Kurozora
//
//  Created by Khoren Katklian on 01/02/2023.
//  Copyright © 2023 Kurozora. All rights reserved.
//

import UIKit
import KurozoraKit

extension LiteratureDetailsCollectionViewController {
	override func collectionView(_ collectionView: UICollectionView, didSelectItemAt indexPath: IndexPath) {
		switch self.snapshot.sectionIdentifiers[indexPath.section] {
		case .badge:
			guard let literatureDetailBadge = LiteratureDetail.Badge(rawValue: indexPath.item) else { return }
			switch literatureDetailBadge {
			case .rating:
				guard let sectionIndex = self.snapshot.indexOfSection(SectionLayoutKind.rating) else { return }
				collectionView.safeScrollToItem(at: IndexPath(row: 0, section: sectionIndex), at: .centeredVertically, animated: true)
				return
			case .season:
				if self.literature?.attributes.startedAt != nil, self.literature?.attributes.publicationSeason != nil {
					self.show(.seasonalBrowseSegue, sender: nil)
				} else if let sectionIndex = self.snapshot.indexOfSection(SectionLayoutKind.information) {
					collectionView.safeScrollToItem(at: IndexPath(row: LiteratureDetail.Information.publicationDates.rawValue, section: sectionIndex), at: .centeredVertically, animated: true)
				}
				return
			case .rank:
				self.show(.topChartsSegue, sender: nil)
				return
			case .tvRating:
				guard let literatureIdentity = self.literatureIdentity else { return }
				self.show(.parentalGuideSegue, sender: literatureIdentity)
				return
			case .studio:
				guard let sectionIndex = self.snapshot.indexOfSection(SectionLayoutKind.moreByStudio) else { return }
				let indexPath = IndexPath(row: 0, section: sectionIndex)
				self.show( .literaturesListSegue, sender: indexPath)
				return
			case .country:
				guard let sectionIndex = self.snapshot.indexOfSection(SectionLayoutKind.information) else { return }
				collectionView.safeScrollToItem(at: IndexPath(row: LiteratureDetail.Information.countryOfOrigin.rawValue, section: sectionIndex), at: .centeredVertically, animated: true)
				return
			case .language:
				guard let sectionIndex = self.snapshot.indexOfSection(SectionLayoutKind.information) else { return }
				collectionView.safeScrollToItem(at: IndexPath(row: LiteratureDetail.Information.languages.rawValue, section: sectionIndex), at: .centeredVertically, animated: true)
				return
			}
		case .information:
			guard LiteratureDetail.Information(rawValue: indexPath.item) == .languages else { return }
			guard let literatureIdentity = self.literatureIdentity else { return }
			self.presentLanguages(for: .literature(literatureIdentity))
		case .countdown:
			guard let sectionIndex = self.snapshot.indexOfSection(SectionLayoutKind.information) else { return }
			collectionView.safeScrollToItem(at: IndexPath(row: LiteratureDetail.Information.publication.rawValue, section: sectionIndex), at: .centeredVertically, animated: true)
		case .cast:
			guard let cast = self.cachedItem(at: indexPath) as? Cast else { return }
			guard let character = cast.relationships.characters.data.first else { return }
			self.show( .characterDetailsSegue, sender: character)
		case .staff:
			guard let person = self.staff[safe: indexPath.item]?.relationships.person.data.first else { return }
			self.show(.personDetailsSegue, sender: person)
		case .studios:
			guard let studio = self.cachedItem(at: indexPath) as? Studio else { return }
			self.show( .studioDetailsSegue, sender: studio)
		case .moreByStudio:
			guard let literature = self.cachedItem(at: indexPath)  as? Literature else { return }
			self.show( .literatureDetailsSegue, sender: literature)
		case .relatedLiteratures:
			guard let literature = self.relatedLiteratures[safe: indexPath.item]?.literature else { return }
			self.show( .literatureDetailsSegue, sender: literature)
		case .relatedShows:
			guard let show = self.relatedShows[safe: indexPath.item]?.show else { return }
			self.show( .showDetailsSegue, sender: show)
		case .relatedGames:
			guard let game = self.relatedGames[safe: indexPath.item]?.game else { return }
			self.show( .gameDetailsSegue, sender: game)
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
			guard let literature = self.cachedItem(at: indexPath) as? Literature else { return nil }
			return literature.contextMenuConfiguration(in: self, userInfo: ["indexPath": indexPath], sourceView: collectionViewCell?.contentView, barButtonItem: nil)
		case .relatedLiteratures:
			return self.relatedLiteratures[indexPath.item].literature.contextMenuConfiguration(in: self, userInfo: ["indexPath": indexPath], sourceView: collectionViewCell?.contentView, barButtonItem: nil)
		case .relatedShows:
			return self.relatedShows[indexPath.item].show.contextMenuConfiguration(in: self, userInfo: ["indexPath": indexPath], sourceView: collectionViewCell?.contentView, barButtonItem: nil)
		case .relatedGames:
			return self.relatedGames[indexPath.item].game.contextMenuConfiguration(in: self, userInfo: ["indexPath": indexPath], sourceView: collectionViewCell?.contentView, barButtonItem: nil)
		default: break
		}

		return nil
	}
}
