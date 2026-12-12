//
//  JournalCollectionViewController+KCollectionViewDelegateLayout.swift
//  Kurozora
//
//  Created by Khoren Katklian on 22/11/2026.
//  Copyright © 2026 Kurozora. All rights reserved.
//

import UIKit

extension JournalCollectionViewController {
	override func createLayout() -> UICollectionViewLayout? {
		return UICollectionViewCompositionalLayout { [weak self] sectionIndex, environment in
			guard let self = self, let sectionKind = self.dataSource?.sectionIdentifier(for: sectionIndex) else { return nil }

			let nextSectionKind = self.dataSource?.sectionIdentifier(for: sectionIndex + 1)
			let continuesGroup = (nextSectionKind?.part ?? 0) > 0

			switch sectionKind {
			case .day(_, let part):
				let section = self.entriesSection(followedBy: nextSectionKind, groupSpacing: Self.sectionSpacing)

				if part == 0 {
					let headerSize = NSCollectionLayoutSize(widthDimension: .fractionalWidth(1), heightDimension: .estimated(50))
					section.boundarySupplementaryItems = [NSCollectionLayoutBoundarySupplementaryItem(layoutSize: headerSize, elementKind: UICollectionView.elementKindSectionHeader, alignment: .top)]
				}

				return section
			case .undated(let part):
				let section = self.entriesSection(followedBy: nextSectionKind, groupSpacing: Self.sectionSpacing)
				section.contentInsets.top = part == 0 ? 16 : 0
				return section
			case .episodes:
				switch self.viewMode {
				case .graph:
					let section = self.stackedSection(estimatedHeight: JournalEpisodeCollectionViewCell.estimatedHeight)
					section.contentInsetsReference = .layoutMargins
					section.contentInsets = NSDirectionalEdgeInsets(top: 0, leading: 0, bottom: nextSectionKind == nil ? 24 : 0, trailing: 0)
					return section
				case .timeline:
					let section = self.stackedSection(estimatedHeight: JournalTimelineCollectionViewCell.episodeRowHeight)
					section.contentInsets.bottom = nextSectionKind == nil ? Self.timelineBottomInset : 0
					return section
				case .list, .calendar:
					return self.episodesSection(continuesGroup: continuesGroup, groupSpacing: Self.sectionSpacing)
				}
			case .calendarDay:
				return self.stackedSection(estimatedHeight: JournalEntryCollectionViewCell.estimatedHeight)
			case .calendarMonth(let month):
				let containerWidth = environment.container.contentSize.width
				let isWide = Self.isCalendarWide(width: containerWidth, traitCollection: environment.traitCollection)
				let gridHeight = isWide ? Self.wideCalendarGridHeight(forPageHeight: self.calendarPageHeight) : JournalCalendarMonthCollectionViewCell.height(of: month)
				let size = NSCollectionLayoutSize(widthDimension: .fractionalWidth(1), heightDimension: .absolute(gridHeight))
				let group = NSCollectionLayoutGroup.vertical(layoutSize: size, subitems: [NSCollectionLayoutItem(layoutSize: size)])
				let section = NSCollectionLayoutSection(group: group)

				if isWide {
					section.contentInsets.trailing = Self.dayColumnWidth(forWidth: containerWidth)
				}

				let headerSize = NSCollectionLayoutSize(widthDimension: .fractionalWidth(1), heightDimension: .absolute(JournalCalendarMonthHeaderView.height))
				section.boundarySupplementaryItems = [NSCollectionLayoutBoundarySupplementaryItem(layoutSize: headerSize, elementKind: UICollectionView.elementKindSectionHeader, alignment: .top)]
				return section
			case .graph:
				let section = self.stackedSection(estimatedHeight: 100)
				section.contentInsetsReference = .layoutMargins
				section.contentInsets = NSDirectionalEdgeInsets(top: 0, leading: 0, bottom: nextSectionKind == nil ? 24 : 0, trailing: 0)
				return section
			case .timeline(let part):
				let section = self.stackedSection(estimatedHeight: JournalTimelineCollectionViewCell.seriesRowHeight)
				section.contentInsets.bottom = nextSectionKind == nil ? Self.timelineBottomInset : 0

				if part == 0 {
					let headerSize = NSCollectionLayoutSize(widthDimension: .fractionalWidth(1), heightDimension: .absolute(JournalTimelineLegendView.height))
					section.boundarySupplementaryItems = [NSCollectionLayoutBoundarySupplementaryItem(layoutSize: headerSize, elementKind: UICollectionView.elementKindSectionHeader, alignment: .top)]
				}

				return section
			}
		}
	}

	/// The space between the last row of a day and the next day's heading.
	private static var sectionSpacing: CGFloat {
		40 - JournalEntryCollectionViewCell.bottomSpacing
	}

	/// The space added between consecutive entries.
	private static var entryGap: CGFloat {
		JournalEntryCollectionViewCell.entrySpacing - JournalEntryCollectionViewCell.bottomSpacing
	}

	/// The space below the last row of the timeline.
	private static let timelineBottomInset: CGFloat = 16

	/// Returns a section of entries.
	///
	/// - Parameters:
	///    - nextSectionKind: The section after the entries.
	///    - groupSpacing: The space below the entries when no episodes follow them.
	///
	/// - Returns: The section of entries.
	func entriesSection(followedBy nextSectionKind: SectionLayoutKind?, groupSpacing: CGFloat) -> NSCollectionLayoutSection {
		let precedesEpisodes: Bool
		if case .episodes = nextSectionKind {
			precedesEpisodes = true
		} else {
			precedesEpisodes = false
		}

		let section = self.stackedSection(estimatedHeight: JournalEntryCollectionViewCell.estimatedHeight)
		section.interGroupSpacing = Self.entryGap
		section.contentInsets = NSDirectionalEdgeInsets(top: 0, leading: Self.horizontalInset, bottom: precedesEpisodes ? 0 : groupSpacing, trailing: Self.horizontalInset)
		return section
	}

	/// Returns a section of an expanded entry's episodes.
	///
	/// - Parameters:
	///    - continuesGroup: Whether more entries follow the episodes.
	///    - groupSpacing: The space below the episodes when no entries follow them.
	///
	/// - Returns: The section of episodes.
	func episodesSection(continuesGroup: Bool, groupSpacing: CGFloat) -> NSCollectionLayoutSection {
		let section = self.stackedSection(estimatedHeight: JournalEpisodeCollectionViewCell.estimatedHeight)
		section.contentInsets = NSDirectionalEdgeInsets(top: 0, leading: Self.horizontalInset, bottom: continuesGroup ? Self.entryGap : groupSpacing, trailing: Self.horizontalInset)
		return section
	}

	/// Returns a section of self-sizing rows stacked vertically.
	///
	/// - Parameter estimatedHeight: The height of a row before it is measured.
	///
	/// - Returns: The section of rows.
	func stackedSection(estimatedHeight: CGFloat) -> NSCollectionLayoutSection {
		let size = NSCollectionLayoutSize(widthDimension: .fractionalWidth(1), heightDimension: .estimated(estimatedHeight))
		let group = NSCollectionLayoutGroup.vertical(layoutSize: size, subitems: [NSCollectionLayoutItem(layoutSize: size)])
		return NSCollectionLayoutSection(group: group)
	}
}
