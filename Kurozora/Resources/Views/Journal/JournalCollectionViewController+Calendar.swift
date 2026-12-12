//
//  JournalCollectionViewController+Calendar.swift
//  Kurozora
//
//  Created by Khoren Katklian on 23/11/2026.
//  Copyright © 2026 Kurozora. All rights reserved.
//

import UIKit

extension JournalCollectionViewController {
	// MARK: - Layout
	/// Adds the weekday names and the panel of the selected day's entries above the calendar.
	func configureCalendarOverlays() {
		self.calendarWeekdaysView.translatesAutoresizingMaskIntoConstraints = false
		self.calendarWeekdaysView.layer.zPosition = 101

		if #available(iOS 26.0, macOS 26.0, tvOS 26.0, visionOS 26.0, watchOS 26.0, *) {
			let interaction = UIScrollEdgeElementContainerInteraction()
			interaction.scrollView = self.collectionView
			interaction.edge = .top
			self.calendarWeekdaysView.addInteraction(interaction)
		}

		self.dayListContainerView.theme_backgroundColor = KThemePicker.backgroundColor.rawValue
		self.dayListContainerView.layer.zPosition = 100
		self.dayListContainerView.translatesAutoresizingMaskIntoConstraints = false

		self.dayListSeparatorView.backgroundColor = KThemePicker.separatorColorLight.colorValue
		self.dayListSeparatorView.translatesAutoresizingMaskIntoConstraints = false

		self.dayListEmptyLabel.text = L10n.journalNothingWatched
		self.dayListEmptyLabel.font = UIFont.preferredFont(forTextStyle: .title2).bold
		self.dayListEmptyLabel.textAlignment = .center
		self.dayListEmptyLabel.numberOfLines = 0
		self.dayListEmptyLabel.isHidden = true
		self.dayListEmptyLabel.translatesAutoresizingMaskIntoConstraints = false

		self.dayListContainerView.addSubview(self.dayListCollectionView)
		self.dayListContainerView.addSubview(self.dayListEmptyLabel)
		self.dayListContainerView.addSubview(self.dayListSeparatorView)
		self.view.addSubview(self.dayListContainerView)
		self.view.addSubview(self.calendarWeekdaysView)

		let visibleDayListGuide = UILayoutGuide()
		self.dayListContainerView.addLayoutGuide(visibleDayListGuide)

		let hairlineWidth = 1 / max(self.traitCollection.displayScale, 1)

		NSLayoutConstraint.activate([
			self.calendarWeekdaysView.topAnchor.constraint(equalTo: self.view.safeAreaLayoutGuide.topAnchor),
			self.calendarWeekdaysView.leadingAnchor.constraint(equalTo: self.view.safeAreaLayoutGuide.leadingAnchor),
			self.calendarWeekdaysView.heightAnchor.constraint(equalToConstant: JournalCalendarWeekdaysView.height),

			self.dayListContainerView.trailingAnchor.constraint(equalTo: self.view.trailingAnchor),

			self.dayListCollectionView.topAnchor.constraint(equalTo: self.dayListContainerView.topAnchor),
			self.dayListCollectionView.bottomAnchor.constraint(equalTo: self.dayListContainerView.bottomAnchor),
			self.dayListCollectionView.leadingAnchor.constraint(equalTo: self.dayListContainerView.leadingAnchor),
			self.dayListCollectionView.trailingAnchor.constraint(equalTo: self.dayListContainerView.trailingAnchor),

			self.dayListSeparatorView.topAnchor.constraint(equalTo: self.dayListContainerView.topAnchor),
			self.dayListSeparatorView.leadingAnchor.constraint(equalTo: self.dayListContainerView.leadingAnchor),

			visibleDayListGuide.topAnchor.constraint(equalTo: self.dayListContainerView.topAnchor),
			visibleDayListGuide.bottomAnchor.constraint(equalTo: self.view.safeAreaLayoutGuide.bottomAnchor),
			self.dayListEmptyLabel.leadingAnchor.constraint(equalTo: self.dayListContainerView.leadingAnchor, constant: Self.horizontalInset),
			self.dayListEmptyLabel.trailingAnchor.constraint(equalTo: self.dayListContainerView.trailingAnchor, constant: -Self.horizontalInset),
			self.dayListEmptyLabel.centerYAnchor.constraint(equalTo: visibleDayListGuide.centerYAnchor)
		])

		self.narrowCalendarConstraints = [
			self.calendarWeekdaysView.trailingAnchor.constraint(equalTo: self.view.safeAreaLayoutGuide.trailingAnchor),
			self.dayListTopConstraint,
			self.dayListContainerView.leadingAnchor.constraint(equalTo: self.view.leadingAnchor),
			self.dayListContainerView.heightAnchor.constraint(equalTo: self.view.heightAnchor),
			self.dayListSeparatorView.trailingAnchor.constraint(equalTo: self.dayListContainerView.trailingAnchor),
			self.dayListSeparatorView.heightAnchor.constraint(equalToConstant: hairlineWidth)
		]
		self.wideCalendarConstraints = [
			self.calendarWeekdaysView.trailingAnchor.constraint(equalTo: self.dayListContainerView.leadingAnchor),
			self.dayListContainerView.topAnchor.constraint(equalTo: self.view.safeAreaLayoutGuide.topAnchor),
			self.dayListContainerView.bottomAnchor.constraint(equalTo: self.view.bottomAnchor),
			self.dayColumnWidthConstraint,
			self.dayListSeparatorView.bottomAnchor.constraint(equalTo: self.dayListContainerView.bottomAnchor),
			self.dayListSeparatorView.widthAnchor.constraint(equalToConstant: hairlineWidth)
		]
		NSLayoutConstraint.activate(self.narrowCalendarConstraints)
	}

	/// The narrowest screen that shows the calendar beside the day's entries.
	private static let wideCalendarMinimumWidth: CGFloat = 800

	/// Returns whether a calendar of the given width shows posters beside the day's entries.
	///
	/// - Parameters:
	///    - width: The width of the calendar's screen.
	///    - traitCollection: The traits of the calendar's screen.
	///
	/// - Returns: Whether the calendar is wide.
	static func isCalendarWide(width: CGFloat, traitCollection: UITraitCollection) -> Bool {
		traitCollection.horizontalSizeClass == .regular && width >= Self.wideCalendarMinimumWidth
	}

	/// Returns the width of the column of the day's entries beside a calendar of the given width.
	///
	/// - Parameter width: The width of the calendar's screen.
	///
	/// - Returns: The width of the column.
	static func dayColumnWidth(forWidth width: CGFloat) -> CGFloat {
		min(max((width * 0.36).rounded(), 320), 375)
	}

	/// Returns the height of the weeks of a wide month.
	///
	/// - Parameter pageHeight: The height a month fills.
	///
	/// - Returns: The height of the month's weeks.
	static func wideCalendarGridHeight(forPageHeight pageHeight: CGFloat) -> CGFloat {
		max(pageHeight - JournalCalendarMonthHeaderView.height, CGFloat(JournalCalendarMonthCollectionViewCell.weekCount) * JournalCalendarDayView.height)
	}

	/// The height a wide month fills between the weekday names and the bottom of the screen.
	var calendarPageHeight: CGFloat {
		self.collectionView.bounds.height - self.collectionView.adjustedContentInset.top
	}

	/// Places the day's entries below the month or beside it to fit the screen's width.
	func updateCalendarWidth() {
		let width = self.view.bounds.width
		self.dayColumnWidthConstraint.constant = Self.dayColumnWidth(forWidth: width)

		let isWide = Self.isCalendarWide(width: width, traitCollection: self.traitCollection)
		guard isWide != self.isCalendarWide else { return }

		self.isCalendarWide = isWide
		NSLayoutConstraint.deactivate(isWide ? self.narrowCalendarConstraints : self.wideCalendarConstraints)
		NSLayoutConstraint.activate(isWide ? self.wideCalendarConstraints : self.narrowCalendarConstraints)
		self.calendarWeekdaysView.setUsesShortNames(isWide)
		self.dayListContainerView.transform = .identity
		self.needsCalendarPlacement = true
		self.collectionView.collectionViewLayout.invalidateLayout()
		self.reconfigureVisibleCalendarMonths()
	}

	/// Scrolls the calendar back to its month after the screen changes size.
	func placeCalendarAfterResize() {
		guard self.viewMode == .calendar else { return }

		self.collectionView.collectionViewLayout.invalidateLayout()
		self.view.layoutIfNeeded()

		// Switching between the narrow and wide calendars places the calendar from the start.
		guard !self.needsCalendarPlacement else {
			self.placeCalendarIfNeeded()
			return
		}

		self.collectionView.layoutIfNeeded()
		guard let top = self.calendarMonthTops().first(where: { $0.month == self.calendarMonth })?.top else { return }

		self.collectionView.setContentOffset(CGPoint(x: 0, y: top - self.collectionView.adjustedContentInset.top), animated: false)
		self.placeDayList(below: self.calendarMonth, animated: false)
	}

	/// Lets the newest month reach the top and keeps the day's entries below the month until it is placed.
	func layoutCalendarInsets() {
		// Wide months fill the screen.
		let bottomInset = self.isCalendarWide ? 0 : max(self.collectionView.bounds.height, 0)
		if self.collectionView.contentInset.bottom != bottomInset {
			self.collectionView.contentInset.bottom = bottomInset
		}

		if self.needsCalendarPlacement {
			self.setDayListHidden(true, animated: false)
		} else if !self.collectionView.isTracking, !self.collectionView.isDecelerating {
			self.placeDayList(below: self.calendarMonth, animated: false)
		}

		self.updateDayListInsets()

		// Places the calendar once it's on screen.
		if self.needsCalendarPlacement, self.view.window != nil {
			self.placeCalendarIfNeeded()
		}
	}

	/// Keeps the day's entries above the bottom bars and the part of the panel below the screen.
	private func updateDayListInsets() {
		let bottomInset = (self.isCalendarWide ? 0 : self.dayListTopConstraint.constant) + self.view.safeAreaInsets.bottom
		guard self.dayListCollectionView.contentInset.bottom != bottomInset else { return }

		self.dayListCollectionView.contentInset.bottom = bottomInset
		self.dayListCollectionView.verticalScrollIndicatorInsets.bottom = bottomInset
	}

	/// Returns the section of the selected day's entries at the given index.
	///
	/// - Parameter sectionIndex: The index of the section.
	///
	/// - Returns: The section of the entries or of an entry's episodes.
	func dayListSection(at sectionIndex: Int) -> NSCollectionLayoutSection {
		let sectionKind = self.dayListDataSource?.sectionIdentifier(for: sectionIndex)
		let nextSectionKind = self.dayListDataSource?.sectionIdentifier(for: sectionIndex + 1)
		let bottomSpacing = 24 - JournalEntryCollectionViewCell.bottomSpacing
		let section: NSCollectionLayoutSection

		if case .episodes = sectionKind {
			section = self.episodesSection(continuesGroup: nextSectionKind != nil, groupSpacing: bottomSpacing)
		} else {
			section = self.entriesSection(followedBy: nextSectionKind, groupSpacing: bottomSpacing)
		}

		if sectionIndex == 0 {
			section.contentInsets.top = 16
		}

		return section
	}

	/// Returns the height of the given month in the calendar.
	///
	/// - Parameter month: The first day of the month.
	///
	/// - Returns: The height of the month's name and weeks.
	func calendarSectionHeight(of month: Date) -> CGFloat {
		let gridHeight = self.isCalendarWide ? Self.wideCalendarGridHeight(forPageHeight: self.calendarPageHeight) : JournalCalendarMonthCollectionViewCell.height(of: month)
		return JournalCalendarMonthHeaderView.height + gridHeight
	}

	// MARK: - Contents
	/// Shows the latest months and keeps the visible month in place.
	func updateCalendarMonths() {
		guard self.viewMode == .calendar, let dataSource = self.dataSource else { return }

		guard !self.collectionView.isTracking, !self.collectionView.isDecelerating else {
			self.hasPendingCalendarMonths = true
			self.reconfigureVisibleCalendarMonths()
			return
		}

		self.hasPendingCalendarMonths = false

		let months = self.calendarMonths()
		let shownMonths: [Date] = dataSource.snapshot().sectionIdentifiers.compactMap { sectionKind in
			guard case .calendarMonth(let month) = sectionKind else { return nil }
			return month
		}

		guard months != shownMonths else {
			self.reconfigureVisibleCalendarMonths()
			self.placeCalendarIfNeeded()
			return
		}

		let insertedHeight = shownMonths.first.map { firstShownMonth in
			months.filter { $0 < firstShownMonth }.reduce(0) { $0 + self.calendarSectionHeight(of: $1) }
		} ?? 0

		var snapshot = NSDiffableDataSourceSnapshot<SectionLayoutKind, ItemKind>()
		for month in months {
			snapshot.appendSections([.calendarMonth(month)])
			snapshot.appendItems([.calendarMonth(month)], toSection: .calendarMonth(month))
		}
		dataSource.apply(snapshot, animatingDifferences: false)

		// Months removed above the shown month leave the old offset past them.
		if shownMonths.isEmpty || !months.contains(shownMonths[0]) {
			self.needsCalendarPlacement = true
		} else if insertedHeight > 0, !self.needsCalendarPlacement {
			self.collectionView.contentOffset.y += insertedHeight
		}

		self.reconfigureVisibleCalendarMonths()
		self.placeCalendarIfNeeded()
	}

	/// Shows the entries of the selected day.
	///
	/// - Parameters:
	///    - animated: Whether the change is animated.
	///    - reconfiguredItems: The items whose contents changed.
	func updateDayList(animated: Bool = false, reconfiguring reconfiguredItems: [ItemKind] = []) {
		guard let dayListDataSource = self.dayListDataSource else { return }

		let entries = self.viewMode == .calendar ? self.arrangement.entries(on: self.selectedDay) : []
		var snapshot = NSDiffableDataSourceSnapshot<SectionLayoutKind, ItemKind>()
		self.appendSections(of: self.rows(for: entries), sectionKind: { .calendarDay(part: $0) }, to: &snapshot)
		snapshot.reconfigureItems(reconfiguredItems.filter { snapshot.indexOfItem($0) != nil })
		dayListDataSource.apply(snapshot, animatingDifferences: animated)

		self.dayListEmptyLabel.isHidden = !entries.isEmpty
	}

	/// Shows the latest days, selection, and totals in the visible months.
	func reconfigureVisibleCalendarMonths() {
		guard self.viewMode == .calendar, let dataSource = self.dataSource else { return }

		for indexPath in self.collectionView.indexPathsForVisibleItems {
			guard
				case .calendarMonth(let month) = dataSource.itemIdentifier(for: indexPath),
				let cell = self.collectionView.cellForItem(at: indexPath) as? JournalCalendarMonthCollectionViewCell
			else { continue }

			cell.configure(days: self.calendarDays(of: month), selectedDay: self.selectedDay, weekCount: JournalCalendarMonthCollectionViewCell.weekCount(of: month), showsPosters: self.isCalendarWide)
		}

		for indexPath in self.collectionView.indexPathsForVisibleSupplementaryElements(ofKind: UICollectionView.elementKindSectionHeader) {
			guard
				case .calendarMonth(let month) = dataSource.sectionIdentifier(for: indexPath.section),
				let headerView = self.collectionView.supplementaryView(forElementKind: UICollectionView.elementKindSectionHeader, at: indexPath) as? JournalCalendarMonthHeaderView
			else { continue }

			headerView.configure(month: month, summary: self.monthSummary(of: month))
		}
	}

	// MARK: - Placement
	/// Returns the first day and top of each month in the calendar's content.
	func calendarMonthTops() -> [(month: Date, top: CGFloat)] {
		guard let dataSource = self.dataSource else { return [] }

		return dataSource.snapshot().sectionIdentifiers.enumerated().compactMap { section, sectionKind in
			guard
				case .calendarMonth(let month) = sectionKind,
				let attributes = self.collectionView.layoutAttributesForSupplementaryElement(ofKind: UICollectionView.elementKindSectionHeader, at: IndexPath(item: 0, section: section))
			else { return nil }

			return (month, attributes.frame.minY)
		}
	}

	/// Scrolls the calendar to its month when a placement is pending.
	private func placeCalendarIfNeeded() {
		guard self.needsCalendarPlacement, self.viewMode == .calendar else { return }

		self.collectionView.layoutIfNeeded()
		guard let top = self.calendarMonthTops().first(where: { $0.month == self.calendarMonth })?.top else { return }

		self.needsCalendarPlacement = false
		self.collectionView.setContentOffset(CGPoint(x: 0, y: top - self.collectionView.adjustedContentInset.top), animated: false)
		self.placeDayList(below: self.calendarMonth, animated: false)
		self.setDayListHidden(false, animated: true)
	}

	/// Moves the selected day's entries right below the given month.
	///
	/// - Parameters:
	///    - month: The first day of the month.
	///    - animated: Whether the move is animated.
	func placeDayList(below month: Date, animated: Bool) {
		guard !self.isCalendarWide else { return }

		let top = self.collectionView.adjustedContentInset.top + self.calendarSectionHeight(of: month)
		let distance = self.dayListTopConstraint.constant - top
		guard distance != 0 else { return }

		self.dayListTopConstraint.constant = top
		self.updateDayListInsets()
		guard animated else { return }

		self.view.layoutIfNeeded()
		self.dayListContainerView.transform = self.dayListContainerView.transform.translatedBy(x: 0, y: distance)

		UIView.animate(withDuration: 0.35, delay: 0, usingSpringWithDamping: 1, initialSpringVelocity: 0, options: [.allowUserInteraction, .beginFromCurrentState]) {
			self.dayListContainerView.transform = .identity
		}
	}

	/// Slides the selected day's entries off the screen or back below the month.
	///
	/// - Parameters:
	///    - isHidden: Whether the entries slide off the screen.
	///    - animated: Whether the slide is animated.
	func setDayListHidden(_ isHidden: Bool, animated: Bool) {
		// The column beside a wide calendar stays in place.
		let isHidden = isHidden && !self.isCalendarWide
		let transform = isHidden ? CGAffineTransform(translationX: 0, y: max(self.dayListContainerView.bounds.height, self.view.bounds.height)) : .identity
		guard self.dayListContainerView.transform != transform else { return }

		if !isHidden {
			self.view.layoutIfNeeded()
		}

		guard animated else {
			self.dayListContainerView.transform = transform
			return
		}

		UIView.animate(withDuration: isHidden ? 0.3 : 0.45, delay: 0, usingSpringWithDamping: 1, initialSpringVelocity: 0, options: [.allowUserInteraction, .beginFromCurrentState]) {
			self.dayListContainerView.transform = transform
		}
	}

	/// Returns the month the calendar comes to rest on and its top.
	///
	/// - Parameters:
	///    - proposedOffset: The vertical offset the scrolling would stop at.
	///    - velocity: The vertical velocity of the drag.
	///
	/// - Returns: The month to rest on and its top.
	func calendarRestingMonth(forProposedOffset proposedOffset: CGFloat, velocity: CGFloat) -> (month: Date, top: CGFloat)? {
		let monthTops = self.calendarMonthTops()
		guard !monthTops.isEmpty else { return nil }

		let insetTop = self.collectionView.adjustedContentInset.top
		let nearestIndex = { (y: CGFloat) -> Int in
			monthTops.indices.min { abs(monthTops[$0].top - y) < abs(monthTops[$1].top - y) } ?? 0
		}
		let currentIndex = nearestIndex(self.collectionView.contentOffset.y + insetTop)
		var restingIndex = nearestIndex(proposedOffset + insetTop)

		// A flick moves at least one month.
		if restingIndex == currentIndex, abs(velocity) > 0.2 {
			restingIndex = min(max(currentIndex + (velocity > 0 ? 1 : -1), 0), monthTops.count - 1)
		}

		// A wide month fills the screen and moves one page at a time.
		if self.isCalendarWide, let shownIndex = monthTops.firstIndex(where: { $0.month == self.calendarMonth }) {
			restingIndex = min(max(restingIndex, shownIndex - 1), shownIndex + 1)
		}

		return monthTops[restingIndex]
	}

	/// Shows the given month with its entries below it.
	///
	/// - Parameter month: The first day of the month.
	func settleCalendar(on month: Date) {
		if month != self.calendarMonth {
			self.showCalendarMonth(month)
		}

		self.placeDayList(below: month, animated: true)
	}

	/// Rests the calendar on the nearest month after scrolling ends elsewhere.
	func settleCalendarAfterScrolling() {
		guard self.viewMode == .calendar else { return }

		if self.hasPendingCalendarMonths {
			self.updateCalendarMonths()
		}

		guard let restingMonth = self.calendarRestingMonth(forProposedOffset: self.collectionView.contentOffset.y, velocity: 0) else { return }

		let restingOffset = restingMonth.top - self.collectionView.adjustedContentInset.top
		if abs(self.collectionView.contentOffset.y - restingOffset) > 0.5 {
			self.collectionView.setContentOffset(CGPoint(x: 0, y: restingOffset), animated: true)
		}

		self.settleCalendar(on: restingMonth.month)
	}
}
