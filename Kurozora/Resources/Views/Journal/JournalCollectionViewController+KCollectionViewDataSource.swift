//
//  JournalCollectionViewController+KCollectionViewDataSource.swift
//  Kurozora
//
//  Created by Khoren Katklian on 22/11/2026.
//  Copyright © 2026 Kurozora. All rights reserved.
//

import KurozoraKit
import UIKit

extension JournalCollectionViewController {
	override func registerCells(for collectionView: UICollectionView) -> [UICollectionViewCell.Type] {
		return []
	}

	override func registerNibs(for collectionView: UICollectionView) -> [UICollectionReusableView.Type] {
		return [TitleHeaderCollectionReusableView.self]
	}

	/// Returns the registration of the cells of entries.
	private func makeEntryCellRegistration() -> UICollectionView.CellRegistration<JournalEntryCollectionViewCell, JournalEntry> {
		UICollectionView.CellRegistration<JournalEntryCollectionViewCell, JournalEntry> { [weak self] cell, _, entry in
			guard let self = self else { return }
			cell.configure(using: self.contents(of: entry))
			cell.disclosureHandler = { [weak self] in
				self?.toggleExpansion(of: entry)
			}
		}
	}

	/// Returns the registration of the cells of an entry's episodes.
	private func makeEpisodeCellRegistration() -> UICollectionView.CellRegistration<JournalEpisodeCollectionViewCell, JournalViewing> {
		UICollectionView.CellRegistration<JournalEpisodeCollectionViewCell, JournalViewing> { [weak self] cell, _, viewing in
			guard let self = self else { return }
			cell.configure(using: viewing, title: self.episodeString(for: viewing), detail: self.detailsString(for: viewing), lanes: nil)
		}
	}

	/// Returns the horizontal distance between the lanes of the graph.
	private func graphLaneSpacing() -> CGFloat {
		JournalLanesView.laneSpacing(forLaneCount: self.arrangement.laneCount, fitting: self.collectionView.bounds.width * 0.3)
	}

	override func configureDataSource() {
		let entryCellRegistration = self.makeEntryCellRegistration()
		let episodeCellRegistration = self.makeEpisodeCellRegistration()

		let graphCellRegistration = UICollectionView.CellRegistration<JournalGraphCollectionViewCell, JournalGraphRow> { [weak self] cell, _, row in
			guard let self = self, let index = self.graphRowIndices[row] else { return }

			let segments = self.arrangement.laneSegments(at: index)
			let laneSpacing = self.graphLaneSpacing()

			switch row {
			case .day(let date):
				cell.configureDay(title: self.dayTitle(for: date), segments: segments, laneCount: self.arrangement.laneCount, laneSpacing: laneSpacing, palette: self.palette)
			case .session(let session):
				let presentation = self.presentation(ofShowID: session.showID, viewings: session.viewings)
				let countString = session.isBatch ? L10n.journalMarkedEpisodes(session.viewings.count) : L10n.episodeCount(session.viewings.count)
				cell.configureSession(
					title: presentation.title,
					detail: "\(session.startDate.formatted(date: .omitted, time: .shortened)) · \(countString)",
					badges: self.badges(for: session),
					posterURL: presentation.posterURL,
					posterBackgroundColor: presentation.posterBackgroundColor,
					segments: segments,
					node: self.arrangement.node(at: index),
					laneCount: self.arrangement.laneCount,
					laneSpacing: laneSpacing,
					palette: self.palette,
					isExpanded: self.expandedIDs.contains(session.id)
				)
				cell.posterTapHandler = { [weak self] in
					self?.showDetails(forShowID: session.showID)
				}
			}
		}

		let graphEpisodeCellRegistration = UICollectionView.CellRegistration<JournalEpisodeCollectionViewCell, ItemKind> { [weak self] cell, _, itemKind in
			guard let self = self, case .graphEpisode(let viewing, let row) = itemKind, let index = self.graphRowIndices[row] else { return }

			// The lanes below the session pass through its episodes.
			let segments = self.arrangement.laneSegments(at: index).compactMap { segment in
				segment.bottom.map { JournalLaneSegment(lane: segment.lane, colorIndex: segment.colorIndex, top: $0, bottom: $0) }
			}
			let lanes = JournalEpisodeCollectionViewCell.Lanes(segments: segments, laneCount: self.arrangement.laneCount, laneSpacing: self.graphLaneSpacing(), palette: self.palette)
			cell.configure(using: viewing, title: self.episodeString(for: viewing), detail: self.detailsString(for: viewing), lanes: lanes)
		}

		let timelineRowCellRegistration = UICollectionView.CellRegistration<JournalTimelineCollectionViewCell, String> { [weak self] cell, _, showID in
			guard let self = self, let row = self.timelineRowsByShowID[showID], let scale = self.timelineScale else { return }

			cell.configureSeries(row: row, scale: scale, palette: self.palette, isExpanded: self.expandedIDs.contains(row.id))
			cell.posterTapHandler = { [weak self] in
				self?.showDetails(forShowID: showID)
			}
			cell.timelineTapHandler = { [weak self] in
				self?.toggleExpansion(of: row)
			}
			self.configureTimelineScrolling(of: cell)
		}

		let timelineEpisodeCellRegistration = UICollectionView.CellRegistration<JournalTimelineCollectionViewCell, JournalViewing> { [weak self] cell, _, viewing in
			guard let self = self, let scale = self.timelineScale, let mark = self.timelineMark(of: viewing) else { return }

			cell.configureEpisode(viewing: viewing, title: self.episodeString(for: viewing), marks: mark, scale: scale, palette: self.palette)
			cell.timelineTapHandler = { [weak self] in
				self?.show(EpisodeDetailsCollectionViewController()(with: viewing.episode), sender: nil)
			}
			self.configureTimelineScrolling(of: cell)
		}

		let timelineLegendRegistration = UICollectionView.SupplementaryRegistration<JournalTimelineLegendView>(elementKind: UICollectionView.elementKindSectionHeader) { _, _, _ in }

		let monthCellRegistration = UICollectionView.CellRegistration<JournalCalendarMonthCollectionViewCell, Date> { [weak self] cell, _, month in
			guard let self = self else { return }
			cell.configure(days: self.calendarDays(of: month), selectedDay: self.selectedDay, weekCount: JournalCalendarMonthCollectionViewCell.weekCount(of: month), showsPosters: self.isCalendarWide)
			cell.daySelectionHandler = { [weak self] day in
				self?.selectCalendarDay(day)
			}
		}

		let monthHeaderRegistration = UICollectionView.SupplementaryRegistration<JournalCalendarMonthHeaderView>(elementKind: UICollectionView.elementKindSectionHeader) { [weak self] headerView, _, indexPath in
			guard let self = self, case .calendarMonth(let month) = self.dataSource.sectionIdentifier(for: indexPath.section) else { return }
			headerView.configure(month: month, summary: self.monthSummary(of: month))
		}

		self.dataSource = UICollectionViewDiffableDataSource<SectionLayoutKind, ItemKind>(collectionView: self.collectionView) { collectionView, indexPath, itemKind in
			switch itemKind {
			case .entry(let entry):
				return collectionView.dequeueConfiguredReusableCell(using: entryCellRegistration, for: indexPath, item: entry)
			case .episode(let viewing):
				return collectionView.dequeueConfiguredReusableCell(using: episodeCellRegistration, for: indexPath, item: viewing)
			case .graphRow(let row):
				return collectionView.dequeueConfiguredReusableCell(using: graphCellRegistration, for: indexPath, item: row)
			case .graphEpisode:
				return collectionView.dequeueConfiguredReusableCell(using: graphEpisodeCellRegistration, for: indexPath, item: itemKind)
			case .timelineRow(let showID):
				return collectionView.dequeueConfiguredReusableCell(using: timelineRowCellRegistration, for: indexPath, item: showID)
			case .timelineEpisode(let viewing):
				return collectionView.dequeueConfiguredReusableCell(using: timelineEpisodeCellRegistration, for: indexPath, item: viewing)
			case .calendarMonth(let month):
				return collectionView.dequeueConfiguredReusableCell(using: monthCellRegistration, for: indexPath, item: month)
			}
		}
		self.dataSource.supplementaryViewProvider = { [weak self] collectionView, kind, indexPath in
			switch self?.dataSource.sectionIdentifier(for: indexPath.section) {
			case .calendarMonth:
				return collectionView.dequeueConfiguredReusableSupplementary(using: monthHeaderRegistration, for: indexPath)
			case .timeline:
				return collectionView.dequeueConfiguredReusableSupplementary(using: timelineLegendRegistration, for: indexPath)
			default:
				break
			}

			let titleHeaderCollectionReusableView = collectionView.dequeueReusableSupplementaryView(ofKind: kind, withClass: TitleHeaderCollectionReusableView.self, for: indexPath)

			switch self?.dataSource.sectionIdentifier(for: indexPath.section) {
			case .day(let date, _):
				titleHeaderCollectionReusableView.configure(withTitle: self?.dayTitle(for: date))
			default:
				titleHeaderCollectionReusableView.configure()
			}

			return titleHeaderCollectionReusableView
		}

		let dayListEntryCellRegistration = self.makeEntryCellRegistration()
		let dayListEpisodeCellRegistration = self.makeEpisodeCellRegistration()

		self.dayListDataSource = UICollectionViewDiffableDataSource<SectionLayoutKind, ItemKind>(collectionView: self.dayListCollectionView) { collectionView, indexPath, itemKind in
			switch itemKind {
			case .entry(let entry):
				return collectionView.dequeueConfiguredReusableCell(using: dayListEntryCellRegistration, for: indexPath, item: entry)
			case .episode(let viewing):
				return collectionView.dequeueConfiguredReusableCell(using: dayListEpisodeCellRegistration, for: indexPath, item: viewing)
			default:
				return nil
			}
		}
	}

	override func updateDataSource() {
		self.updateDataSource(animated: false)
	}

	/// Shows the viewings in the current view mode.
	///
	/// - Parameters:
	///    - animated: Whether the change is animated.
	///    - reconfiguredItems: The items whose contents changed.
	func updateDataSource(animated: Bool, reconfiguring reconfiguredItems: [ItemKind] = []) {
		guard let dataSource = self.dataSource else { return }

		guard self.viewMode != .calendar else {
			self.updateCalendarMonths()
			self.updateDayList(animated: animated, reconfiguring: reconfiguredItems)
			return
		}

		var snapshot = NSDiffableDataSourceSnapshot<SectionLayoutKind, ItemKind>()
		var itemsToReconfigure = Set(reconfiguredItems)

		switch self.viewMode {
		case .list:
			switch self.scope {
			case .all:
				for day in self.arrangement.days {
					self.appendSections(of: self.rows(for: day.entries), sectionKind: { .day(day.date, part: $0) }, to: &snapshot)
				}
			case .undated:
				if !self.arrangement.undatedEntries.isEmpty {
					self.appendSections(of: self.rows(for: self.arrangement.undatedEntries), sectionKind: { .undated(part: $0) }, to: &snapshot)
				}
			}
		case .graph:
			if !self.arrangement.graphRows.isEmpty {
				self.appendSections(of: self.rows(for: self.arrangement.graphRows), sectionKind: { .graph(part: $0) }, to: &snapshot)
			}

			// Older rows extend the lanes of the rows above them.
			itemsToReconfigure.formUnion(self.collectionView.indexPathsForVisibleItems.compactMap { dataSource.itemIdentifier(for: $0) })
		case .timeline:
			self.updateTimeline()

			if !self.timelineRows.isEmpty {
				self.appendSections(of: self.rows(for: self.timelineRows), sectionKind: { .timeline(part: $0) }, to: &snapshot)
			}

			// Older viewings widen the timeline of every row.
			itemsToReconfigure.formUnion(self.collectionView.indexPathsForVisibleItems.compactMap { dataSource.itemIdentifier(for: $0) })
		case .calendar:
			break
		}

		snapshot.reconfigureItems(itemsToReconfigure.filter { snapshot.indexOfItem($0) != nil })
		dataSource.apply(snapshot, animatingDifferences: animated)
		self.updateDayList()

		if self.viewMode == .timeline {
			self.updateTimelineAxis()
			self.revealTimelineIfNeeded()
		}
	}

	/// Returns the rows of the given entries with the episodes of expanded entries.
	///
	/// - Parameter entries: The entries to list.
	///
	/// - Returns: The rows of the entries.
	func rows(for entries: [JournalEntry]) -> [ExpandableRow] {
		entries.map { entry in
			ExpandableRow(item: .entry(entry), episodes: self.expandedIDs.contains(entry.id) ? (entry.id, self.episodeItems(of: entry)) : nil)
		}
	}

	/// Returns the rows of the given graph rows with the episodes of expanded sessions.
	///
	/// - Parameter graphRows: The graph rows to list.
	///
	/// - Returns: The rows of the graph.
	private func rows(for graphRows: [JournalGraphRow]) -> [ExpandableRow] {
		graphRows.map { row in
			guard case .session(let session) = row, self.expandedIDs.contains(session.id) else { return ExpandableRow(item: .graphRow(row), episodes: nil) }
			return ExpandableRow(item: .graphRow(row), episodes: (session.id, self.episodeItems(of: session)))
		}
	}

	/// Appends the given rows in sections split around the episodes of expanded rows.
	///
	/// - Parameters:
	///    - rows: The rows to append.
	///    - sectionKind: The section of each part of the rows.
	///    - snapshot: The snapshot to append the rows to.
	func appendSections(of rows: [ExpandableRow], sectionKind: (Int) -> SectionLayoutKind, to snapshot: inout NSDiffableDataSourceSnapshot<SectionLayoutKind, ItemKind>) {
		var part = 0
		var items: [ItemKind] = []

		for row in rows {
			items.append(row.item)
			guard let episodes = row.episodes else { continue }

			snapshot.appendSections([sectionKind(part), .episodes(episodes.id)])
			snapshot.appendItems(items, toSection: sectionKind(part))
			snapshot.appendItems(episodes.items, toSection: .episodes(episodes.id))
			part += 1
			items = []
		}

		if !items.isEmpty || part == 0 {
			snapshot.appendSections([sectionKind(part)])
			snapshot.appendItems(items, toSection: sectionKind(part))
		}
	}

	/// Returns the items of the episodes of the given entry.
	private func episodeItems(of entry: JournalEntry) -> [ItemKind] {
		entry.viewings.map { .episode($0) }
	}

	/// Returns the items of the episodes of the given graph session.
	private func episodeItems(of session: JournalSession) -> [ItemKind] {
		session.viewings.map { .graphEpisode($0, session: .session(session)) }
	}

	/// Shows or hides the episodes of the given entry.
	///
	/// - Parameter entry: The entry to expand or collapse.
	func toggleExpansion(of entry: JournalEntry) {
		self.toggleExpansion(id: entry.id, of: .entry(entry))
	}

	/// Shows or hides the episodes of the given graph session.
	///
	/// - Parameter session: The session to expand or collapse.
	func toggleExpansion(of session: JournalSession) {
		self.toggleExpansion(id: session.id, of: .graphRow(.session(session)))
	}

	/// Shows or hides the episodes of the given timeline row.
	///
	/// - Parameter row: The row to expand or collapse.
	func toggleExpansion(of row: JournalTimelineRow) {
		self.toggleExpansion(id: row.id, of: .timelineRow(row.series.showID))
	}

	/// Shows or hides the episodes below the given item.
	///
	/// - Parameters:
	///    - id: The identifier of the entry or session.
	///    - item: The item the episodes belong to.
	private func toggleExpansion(id: String, of item: ItemKind) {
		if self.expandedIDs.contains(id) {
			self.expandedIDs.remove(id)
		} else {
			self.expandedIDs.insert(id)
		}

		if self.viewMode == .calendar {
			self.updateDayList(animated: true, reconfiguring: [item])
		} else {
			self.updateDataSource(animated: true, reconfiguring: [item])
		}
	}

	/// Returns the title and poster of the given anime.
	///
	/// - Parameters:
	///    - showID: The identifier of the anime.
	///    - viewings: The viewings of the anime.
	///
	/// - Returns: The title and poster of the anime.
	func presentation(ofShowID showID: String, viewings: [JournalViewing]) -> (title: String, posterURL: String?, posterBackgroundColor: String?) {
		if let series = self.arrangement.series[showID] {
			return (series.title, series.posterURL, series.posterBackgroundColor)
		}

		let libraryEntry = self.arrangement.libraryEntry(for: showID)
		let attributes = viewings.first?.episode.attributes
		return (
			libraryEntry?.title.flatMap { $0.isEmpty ? nil : $0 } ?? attributes?.showTitle ?? "",
			libraryEntry?.posterURL ?? attributes?.poster?.url,
			libraryEntry?.posterBackgroundColor ?? attributes?.poster?.backgroundColor
		)
	}

	/// Returns the contents of the cell of the given entry.
	///
	/// - Parameter entry: The entry to show.
	///
	/// - Returns: The contents of the entry's cell.
	private func contents(of entry: JournalEntry) -> JournalEntryCollectionViewCell.Entry {
		let presentation = self.presentation(ofShowID: entry.showID, viewings: entry.viewings)
		let libraryEntry = self.arrangement.libraryEntry(for: entry.showID)
		let isUndated = entry.viewings.first?.watchedAt == nil

		return JournalEntryCollectionViewCell.Entry(
			title: presentation.title,
			detail: entry.isBatch ? L10n.journalMarkedEpisodes(entry.viewings.count) : L10n.episodeCount(entry.viewings.count),
			posterURL: presentation.posterURL,
			posterBackgroundColor: presentation.posterBackgroundColor,
			rating: libraryEntry?.rating,
			isFavorited: libraryEntry?.isFavorited ?? false,
			hasReview: libraryEntry?.hasReview ?? false,
			badges: isUndated ? [] : self.badges(for: entry),
			isExpanded: self.expandedIDs.contains(entry.id)
		)
	}
}
