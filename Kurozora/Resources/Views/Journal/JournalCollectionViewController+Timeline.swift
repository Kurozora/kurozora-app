//
//  JournalCollectionViewController+Timeline.swift
//  Kurozora
//
//  Created by Khoren Katklian on 23/11/2026.
//  Copyright © 2026 Kurozora. All rights reserved.
//

import UIKit

extension JournalCollectionViewController {
	// MARK: - Contents
	/// Arranges the rows of the timeline and keeps its visible dates in place.
	func updateTimeline() {
		self.timelineRows = self.makeTimelineRows()
		self.timelineRowsByShowID = Dictionary(uniqueKeysWithValues: self.timelineRows.map { ($0.series.showID, $0) })

		guard let scale = self.makeTimelineScale(for: self.timelineRows) else {
			self.timelineScale = nil
			return
		}

		if !self.hasPlacedTimeline {
			self.hasPlacedTimeline = true
			self.needsTimelineReveal = true
			self.timelineOffset = .greatestFiniteMagnitude
		} else if let previousScale = self.timelineScale, previousScale != scale {
			self.timelineOffset = scale.offset(for: previousScale.date(atX: self.timelineOffset))
		}

		self.timelineScale = scale
		self.timelineOffset = self.clampedTimelineOffset(self.timelineOffset)
	}

	/// Returns the rows of the timeline, latest start first.
	private func makeTimelineRows() -> [JournalTimelineRow] {
		var viewings: [String: [JournalViewing]] = [:]
		var watchDates: [String: [Date]] = [:]
		var rewatchDates: [String: [Date]] = [:]

		for session in self.arrangement.days.flatMap(\.sessions) {
			viewings[session.showID, default: []].append(contentsOf: session.viewings)

			if session.isRewatch, self.arrangement.series[session.showID]?.isCompleted == true {
				rewatchDates[session.showID, default: []].append(session.startDate)
			} else {
				watchDates[session.showID, default: []].append(session.startDate)
			}
		}

		return self.arrangement.series.values
			.sorted { ($1.startDate, $0.title, $0.showID) < ($0.startDate, $1.title, $1.showID) }
			.map { series in
				JournalTimelineRow(
					series: series,
					viewings: (viewings[series.showID] ?? []).sorted { ($0.watchedAt ?? .distantPast, $0.episode.attributes.numberTotal) < ($1.watchedAt ?? .distantPast, $1.episode.attributes.numberTotal) },
					watchDates: watchDates[series.showID] ?? [],
					rewatchDates: rewatchDates[series.showID] ?? []
				)
			}
	}

	/// Returns the rows of the timeline with the episodes of expanded rows.
	///
	/// - Parameter timelineRows: The rows of the timeline.
	///
	/// - Returns: The rows of the timeline.
	func rows(for timelineRows: [JournalTimelineRow]) -> [ExpandableRow] {
		timelineRows.map { row in
			let item = ItemKind.timelineRow(row.series.showID)
			guard self.expandedIDs.contains(row.id) else { return ExpandableRow(item: item, episodes: nil) }
			return ExpandableRow(item: item, episodes: (row.id, row.viewings.map { .timelineEpisode($0) }))
		}
	}

	/// Returns the mark of the given viewing in the timeline.
	///
	/// - Parameter viewing: The viewing to draw.
	///
	/// - Returns: The mark of the viewing.
	func timelineMark(of viewing: JournalViewing) -> JournalTimelineChartView.Viewing? {
		guard let date = viewing.watchedAt, let series = self.arrangement.series[viewing.showID] else { return nil }

		let dateString = date.formatted(.dateTime.month(.abbreviated).day().year().hour().minute())
		return JournalTimelineChartView.Viewing(
			date: date,
			isRewatch: viewing.isRewatch && series.isCompleted,
			colorIndex: series.colorIndex,
			caption: "\(viewing.episode.attributes.seasonEpisodeString) · \(dateString)"
		)
	}

	// MARK: - Geometry
	/// Returns the scale of the timeline of the given rows.
	///
	/// - Parameter rows: The rows of the timeline.
	///
	/// - Returns: The days of the rows mapped to horizontal positions.
	func makeTimelineScale(for rows: [JournalTimelineRow]) -> JournalTimelineScale? {
		let timelineWidth = self.timelineColumnFrames().timeline.width
		guard !rows.isEmpty, timelineWidth > 0 else { return nil }

		let calendar = Calendar.current
		let earliestStart = rows.map(\.series.startDate).min() ?? Date()
		let rangeStart = calendar.date(byAdding: .day, value: -4, to: calendar.startOfDay(for: earliestStart)) ?? earliestStart
		let rangeEnd = calendar.date(byAdding: .day, value: 5, to: calendar.startOfDay(for: Date())) ?? Date()
		let dayCount = JournalTimelineScale.dayCount(from: rangeStart, to: rangeEnd)
		let minimumDayWidth = JournalTimelineCollectionViewCell.minimumDayWidth(for: self.traitCollection)

		return JournalTimelineScale(rangeStart: rangeStart, rangeEnd: rangeEnd, width: max(timelineWidth - JournalTimelineAxisView.fadeWidth, CGFloat(dayCount) * minimumDayWidth))
	}

	/// Returns the frames of the labels column and the visible timeline in the collection view's frame.
	private func timelineColumnFrames() -> (labels: CGRect, timeline: CGRect) {
		let safeAreaInsets = self.collectionView.safeAreaInsets
		let width = self.collectionView.bounds.width - safeAreaInsets.left - safeAreaInsets.right
		let frames = JournalTimelineCollectionViewCell.columnFrames(inWidth: width, traitCollection: self.traitCollection)
		let originX = self.collectionView.frame.minX + safeAreaInsets.left
		return (frames.labels.offsetBy(dx: originX, dy: 0), frames.timeline.offsetBy(dx: originX, dy: 0))
	}

	/// Returns the given position within the scrollable range of the timeline.
	private func clampedTimelineOffset(_ offset: CGFloat) -> CGFloat {
		guard let scale = self.timelineScale else { return 0 }

		let maximumOffset = max(0, scale.width + JournalTimelineAxisView.fadeWidth - self.timelineColumnFrames().timeline.width)
		return min(max(offset, 0), maximumOffset)
	}

	// MARK: - Scrolling
	/// Keeps the given row at the shared position of the timeline and follows its scrolling.
	///
	/// - Parameter cell: The row of the timeline.
	func configureTimelineScrolling(of cell: JournalTimelineCollectionViewCell) {
		cell.setTimelineOffset(self.timelineOffset, animated: false)
		cell.scrollHandler = { [weak self, weak cell] offset, isUserScroll in
			guard let self, let cell else { return }
			self.handleTimelineScroll(of: cell, to: offset, isUserScroll: isUserScroll)
		}
		cell.dragHandler = { [weak self] in
			guard let self else { return }
			self.timelineManualScrollTop = self.collectionView.contentOffset.y + self.collectionView.adjustedContentInset.top
		}
	}

	/// Moves the other rows with the given row of the timeline.
	///
	/// - Parameters:
	///    - cell: The row that moved.
	///    - offset: The horizontal position of the row.
	///    - isUserScroll: Whether the user moved the row.
	private func handleTimelineScroll(of cell: JournalTimelineCollectionViewCell, to offset: CGFloat, isUserScroll: Bool) {
		if isUserScroll {
			self.timelineOffset = offset

			for visibleCell in self.visibleTimelineCells() where visibleCell !== cell {
				visibleCell.setTimelineOffset(offset, animated: false)
			}
		}

		self.updateTimelineAxis(contentOffset: offset)
	}

	/// Moves every visible row of the timeline to the given position.
	///
	/// - Parameters:
	///    - offset: The horizontal position of the timeline's leading edge.
	///    - animated: Whether the move is animated.
	private func moveTimeline(to offset: CGFloat, animated: Bool) {
		self.timelineOffset = offset

		for cell in self.visibleTimelineCells() {
			cell.setTimelineOffset(offset, animated: animated)
		}

		if !animated {
			self.updateTimelineAxis()
		}
	}

	/// Returns the rows of the timeline on screen.
	private func visibleTimelineCells() -> [JournalTimelineCollectionViewCell] {
		self.collectionView.visibleCells.compactMap { $0 as? JournalTimelineCollectionViewCell }
	}

	/// Slides the timeline once to the visible rows after they are laid out.
	func revealTimelineIfNeeded() {
		guard self.needsTimelineReveal, self.viewMode == .timeline, self.timelineScale != nil else { return }

		self.needsTimelineReveal = false
		self.collectionView.layoutIfNeeded()
		self.revealVisibleTimelineRows(animated: false)
	}

	/// Slides the timeline to the visible rows when none of their marks are in view.
	///
	/// - Parameter animated: Whether the slide is animated.
	func revealVisibleTimelineRows(animated: Bool) {
		guard self.viewMode == .timeline, self.timelineScale != nil else { return }

		let cells = self.visibleTimelineCells()
		guard !cells.contains(where: \.isScrollingTimeline) else { return }

		let insets = self.collectionView.adjustedContentInset
		let visibleTop = self.collectionView.contentOffset.y + insets.top
		let visibleHeight = self.collectionView.bounds.height - insets.top - insets.bottom

		// A sideways swipe holds the timeline until its rows scroll a screen away.
		if let manualScrollTop = self.timelineManualScrollTop {
			guard abs(visibleTop - manualScrollTop) >= visibleHeight else { return }
			self.timelineManualScrollTop = nil
		}

		let visibleRect = CGRect(x: 0, y: visibleTop, width: self.collectionView.bounds.width, height: visibleHeight)
		let extents = cells.filter { $0.frame.intersects(visibleRect) }.compactMap(\.markExtent)
		let fadeWidth = JournalTimelineAxisView.fadeWidth
		let visibleWidth = self.timelineColumnFrames().timeline.width - fadeWidth * 2
		let windowStart = self.timelineOffset

		let markCount = { (offset: CGFloat) -> Int in
			extents.filter { $0.upperBound >= offset + fadeWidth && $0.lowerBound <= offset + fadeWidth + visibleWidth }.count
		}
		guard !extents.isEmpty, markCount(windowStart) == 0 else { return }

		// Prefers the offset showing the most rows.
		let candidateOffsets = extents.flatMap { [$0.lowerBound - fadeWidth - visibleWidth * 0.25, $0.upperBound - fadeWidth - visibleWidth * 0.75] }.map { self.clampedTimelineOffset($0) }
		let targetOffset = candidateOffsets.max { lhs, rhs in
			let lhsCount = markCount(lhs)
			let rhsCount = markCount(rhs)
			return lhsCount != rhsCount ? lhsCount < rhsCount : abs(lhs - windowStart) > abs(rhs - windowStart)
		}
		guard let targetOffset else { return }

		self.moveTimeline(to: targetOffset, animated: animated)
	}

	// MARK: - Axis
	/// Labels the months of the visible part of the timeline.
	///
	/// - Parameter contentOffset: The horizontal position of the timeline's leading edge.
	func updateTimelineAxis(contentOffset: CGFloat? = nil) {
		guard self.viewMode == .timeline, let scale = self.timelineScale else {
			self.timelineAxisView.hideLabels()
			return
		}

		let frames = self.timelineColumnFrames()
		let height = self.timelineAxisView.bounds.height
		let axisOriginX = self.timelineAxisView.frame.minX

		self.timelineAxisView.update(
			scale: scale,
			timelineFrame: CGRect(x: frames.timeline.minX - axisOriginX, y: 0, width: frames.timeline.width, height: height),
			contentOffset: contentOffset ?? self.timelineOffset,
			yearFrame: CGRect(x: frames.labels.minX - axisOriginX, y: 0, width: frames.labels.width, height: height)
		)
	}
}
