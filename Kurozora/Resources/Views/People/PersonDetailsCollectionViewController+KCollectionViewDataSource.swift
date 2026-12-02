//
//  PersonDetailsCollectionViewController+KCollectionViewDataSource.swift
//  Kurozora
//
//  Created by Khoren Katklian on 18/01/2021.
//  Copyright © 2021 Kurozora. All rights reserved.
//

import KurozoraKit
import UIKit

extension PersonDetailsCollectionViewController {
	override func registerCells(for collectionView: UICollectionView) -> [UICollectionViewCell.Type] {
		return [
			ProfileHeaderCollectionViewCell.self,
			TextViewCollectionViewCell.self,
			RatingCollectionViewCell.self,
			RatingSentimentCollectionViewCell.self,
			RatingBarCollectionViewCell.self,
			ReviewCollectionViewCell.self,
			TapToRateCollectionViewCell.self,
			WriteAReviewCollectionViewCell.self,
			InformationCollectionViewCell.self
		]
	}

	override func registerNibs(for collectionView: UICollectionView) -> [UICollectionReusableView.Type] {
		return [TitleHeaderCollectionReusableView.self]
	}

	override func configureDataSource() {
		let smallCellRegistration = self.getConfiguredSmallCell()
		let episodeCellRegistration = self.getConfiguredEpisodeCell()
		let gameCellRegistration = self.getConfiguredGameCell()
		let characterCellRegistration = self.getConfiguredCharacterCell()
		let relationshipCellRegistration = self.getConfiguredRelationshipCell()

		self.dataSource = UICollectionViewDiffableDataSource<SectionLayoutKind, ItemKind>(collectionView: collectionView) { [weak self] (collectionView: UICollectionView, indexPath: IndexPath, itemKind: ItemKind) -> UICollectionViewCell? in
			guard let self = self else { return nil }

			switch itemKind {
			case .person(let person):
				let profileHeaderCollectionViewCell = collectionView.dequeueReusableCell(withReuseIdentifier: ProfileHeaderCollectionViewCell.self, for: indexPath)
				profileHeaderCollectionViewCell?.configure(using: person)
				profileHeaderCollectionViewCell?.mediaViewerDelegate = self
				return profileHeaderCollectionViewCell
			case .about:
				let textViewCollectionViewCell = collectionView.dequeueReusableCell(withReuseIdentifier: TextViewCollectionViewCell.reuseID, for: indexPath) as? TextViewCollectionViewCell
				textViewCollectionViewCell?.delegate = self
				textViewCollectionViewCell?.textViewCollectionViewCellType = .about
				textViewCollectionViewCell?.textViewContent = self.person.attributes.about
				return textViewCollectionViewCell
			case .rating(let personDetailRating):
				let ratingCollectionViewCell = collectionView.dequeueReusableCell(withReuseIdentifier: personDetailRating.identifierString, for: indexPath)

				if let stats = self.person.attributes.stats {
					switch personDetailRating {
					case .average:
						(ratingCollectionViewCell as? RatingCollectionViewCell)?.configure(using: stats)
					case .sentiment:
						(ratingCollectionViewCell as? RatingSentimentCollectionViewCell)?.configure(using: stats)
					case .favoriteShare:
						(ratingCollectionViewCell as? RatingSentimentCollectionViewCell)?.configureFavoriteShare(using: stats)
					case .bar:
						(ratingCollectionViewCell as? RatingBarCollectionViewCell)?.configure(using: stats)
					}
				}
				return ratingCollectionViewCell
			case .rateAndReview(let personDetailRateAndReview):
				let rateAndReviewCollectionViewCell = collectionView.dequeueReusableCell(withReuseIdentifier: personDetailRateAndReview.identifierString, for: indexPath)

				switch personDetailRateAndReview {
				case .tapToRate:
					(rateAndReviewCollectionViewCell as? TapToRateCollectionViewCell)?.delegate = self
					(rateAndReviewCollectionViewCell as? TapToRateCollectionViewCell)?.configure(using: self.libraryAttributes?.rating)
				case .writeAReview:
					(rateAndReviewCollectionViewCell as? WriteAReviewCollectionViewCell)?.delegate = self
				}
				return rateAndReviewCollectionViewCell
			case .review(let review):
				let currentReview = self.reviews.first { $0.id == review.id } ?? review
				let reviewCollectionViewCell = collectionView.dequeueReusableCell(withReuseIdentifier: ReviewCollectionViewCell.self, for: indexPath)
				reviewCollectionViewCell?.delegate = self
				reviewCollectionViewCell?.configureCell(using: currentReview, isElevated: currentReview.attributes.isElevated)
				return reviewCollectionViewCell
			case .information(let personDetailInformation):
				let informationCollectionViewCell = collectionView.dequeueReusableCell(withReuseIdentifier: InformationCollectionViewCell.self, for: indexPath)
				informationCollectionViewCell?.configure(using: self.person, for: personDetailInformation)
				return informationCollectionViewCell
			case .characterIdentity:
				return collectionView.dequeueConfiguredReusableCell(using: characterCellRegistration, for: indexPath, item: itemKind)
			case .showIdentity, .literatureIdentity:
				return collectionView.dequeueConfiguredReusableCell(using: smallCellRegistration, for: indexPath, item: itemKind)
			case .episodeIdentity:
				return collectionView.dequeueConfiguredReusableCell(using: episodeCellRegistration, for: indexPath, item: itemKind)
			case .gameIdentity:
				return collectionView.dequeueConfiguredReusableCell(using: gameCellRegistration, for: indexPath, item: itemKind)
			case .personRelationship:
				return collectionView.dequeueConfiguredReusableCell(using: relationshipCellRegistration, for: indexPath, item: itemKind)
			}
		}

		self.dataSource.supplementaryViewProvider = { [weak self] (collectionView: UICollectionView, kind: String, indexPath: IndexPath) -> UICollectionReusableView? in
			guard let self = self else { return nil }
			let personDetailSection = self.snapshot.sectionIdentifiers[indexPath.section]
			let titleHeaderCollectionReusableView = collectionView.dequeueReusableSupplementaryView(ofKind: kind, withClass: TitleHeaderCollectionReusableView.self, for: indexPath)
			titleHeaderCollectionReusableView.delegate = self
			titleHeaderCollectionReusableView.configure(withTitle: personDetailSection.stringValue, showsSeeAllButton: personDetailSection.segueIdentifier != nil)
			return titleHeaderCollectionReusableView
		}
	}

	override func updateDataSource() {
		self.snapshot = NSDiffableDataSourceSnapshot<SectionLayoutKind, ItemKind>()

		SectionLayoutKind.allCases.forEach { personDetailSection in
			switch personDetailSection {
			case .header:
				self.snapshot.appendSections([personDetailSection])
				self.snapshot.appendItems([.person(self.person)], toSection: personDetailSection)
			case .about:
				if let about = self.person.attributes.about, !about.isEmpty {
					self.snapshot.appendSections([personDetailSection])
					self.snapshot.appendItems([.about], toSection: personDetailSection)
				}
			case .rating:
				self.snapshot.appendSections([personDetailSection])
				let ratingItems: [ItemKind] = PersonDetail.Rating.allCases.map { personDetailRating in
					.rating(personDetailRating)
				}
				self.snapshot.appendItems(ratingItems, toSection: personDetailSection)
			case .rateAndReview:
				self.snapshot.appendSections([personDetailSection])
				let rateAndReviewItems: [ItemKind] = PersonDetail.RateAndReview.allCases.map { personDetailRateAndReview in
					.rateAndReview(personDetailRateAndReview)
				}
				self.snapshot.appendItems(rateAndReviewItems, toSection: personDetailSection)
			case .reviews:
				if !self.reviews.isEmpty {
					self.snapshot.appendSections([personDetailSection])
					let reviewItems: [ItemKind] = self.reviews.map { review in
						.review(review)
					}
					self.snapshot.appendItems(reviewItems, toSection: personDetailSection)
				}
			case .information:
				self.snapshot.appendSections([personDetailSection])
				let informationItems: [ItemKind] = PersonDetail.Information.allCases.map { personDetailInformation in
					.information(personDetailInformation)
				}
				self.snapshot.appendItems(informationItems, toSection: personDetailSection)
			case .characters:
				if !self.characterIdentities.isEmpty {
					self.snapshot.appendSections([personDetailSection])
					let characterIdentityItems: [ItemKind] = self.characterIdentities.map { characterIdentity in
						.characterIdentity(characterIdentity)
					}
					self.snapshot.appendItems(characterIdentityItems, toSection: personDetailSection)
				}
			case .shows:
				if !self.showIdentities.isEmpty {
					self.snapshot.appendSections([personDetailSection])
					let showIdentityItems: [ItemKind] = self.showIdentities.map { showIdentity in
						.showIdentity(showIdentity)
					}
					self.snapshot.appendItems(showIdentityItems, toSection: personDetailSection)
				}
			case .episodes:
				if !self.episodeIdentities.isEmpty {
					self.snapshot.appendSections([personDetailSection])
					let episodeIdentityItems: [ItemKind] = self.episodeIdentities.map { episodeIdentity in
						.episodeIdentity(episodeIdentity)
					}
					self.snapshot.appendItems(episodeIdentityItems, toSection: personDetailSection)
				}
			case .literatures:
				if !self.literatureIdentities.isEmpty {
					self.snapshot.appendSections([personDetailSection])
					let literatureIdentityItems: [ItemKind] = self.literatureIdentities.map { literatureIdentity in
						.literatureIdentity(literatureIdentity)
					}
					self.snapshot.appendItems(literatureIdentityItems, toSection: personDetailSection)
				}
			case .games:
				if !self.gameIdentities.isEmpty {
					self.snapshot.appendSections([personDetailSection])
					let gameIdentityItems: [ItemKind] = self.gameIdentities.map { gameIdentity in
						.gameIdentity(gameIdentity)
					}
					self.snapshot.appendItems(gameIdentityItems, toSection: personDetailSection)
				}
			case .relationships:
				if !self.relationships.isEmpty {
					self.snapshot.appendSections([personDetailSection])
					let relationshipItems: [ItemKind] = self.relationships.map { relationship in
						.personRelationship(relationship)
					}
					self.snapshot.appendItems(relationshipItems, toSection: personDetailSection)
				}
			}
		}

		self.laidOutSectionCount = self.snapshot.sectionIdentifiers.count

		for section in self.snapshot.sectionIdentifiers {
			self.setMeasuredItems(self.snapshot.itemIdentifiers(inSection: section), for: section)
		}

		self.removeMeasuredSections(notIn: self.snapshot.sectionIdentifiers)
		self.measureCellHeights(of: self.snapshot.sectionIdentifiers.flatMap { self.unmeasuredItems(in: $0) })

		#if DEBUG
		print("----- [apply] updateDataSource sections \(self.snapshot.sectionIdentifiers.count)")
		#endif

		self.dataSource.apply(self.snapshot)
	}
}
