//
//  JournalCalendarMonthCollectionViewCell.swift
//  Kurozora
//
//  Created by Khoren Katklian on 22/11/2026.
//  Copyright © 2026 Kurozora. All rights reserved.
//

import UIKit

/// A month page of the Journal calendar.
class JournalCalendarMonthCollectionViewCell: UICollectionViewCell {
	// MARK: - Properties
	/// The number of weeks a page fits.
	static let weekCount = 6

	/// The handler called with the selected day.
	var daySelectionHandler: ((Date) -> Void)?

	/// The day views in grid order.
	private var dayViews: [JournalCalendarDayView] = []

	/// The rows of the grid.
	private var weekStackViews: [UIStackView] = []

	/// The day last selected by the current touch.
	private var touchedDay: Date?

	// MARK: - Initializers
	override init(frame: CGRect) {
		super.init(frame: frame)
		self.configureViews()
	}

	required init?(coder: NSCoder) {
		super.init(coder: coder)
		self.configureViews()
	}

	// MARK: - Functions
	/// Returns the number of weeks the given month spans.
	///
	/// - Parameter month: The first day of the month.
	///
	/// - Returns: The number of weeks of the month.
	static func weekCount(of month: Date) -> Int {
		let calendar = Calendar.current
		let leadingDayCount = (calendar.component(.weekday, from: month) - calendar.firstWeekday + 7) % 7
		let dayCount = calendar.range(of: .day, in: .month, for: month)?.count ?? 31
		return (leadingDayCount + dayCount + 6) / 7
	}

	/// Returns the height of the grid of the given month.
	///
	/// - Parameter month: The first day of the month.
	///
	/// - Returns: The height of the month's weeks.
	static func height(of month: Date) -> CGFloat {
		CGFloat(self.weekCount(of: month)) * JournalCalendarDayView.height
	}

	/// Configures the page with the given days.
	///
	/// - Parameters:
	///    - days: The days of the grid in weeks.
	///    - selectedDay: The selected day.
	///    - weekCount: The number of weeks of the month.
	///    - showsPosters: Whether the days show posters.
	func configure(days: [JournalCalendarDay], selectedDay: Date, weekCount: Int, showsPosters: Bool) {
		let calendar = Calendar.current

		for (index, weekStackView) in self.weekStackViews.enumerated() {
			weekStackView.isHidden = index >= weekCount
		}

		for (index, dayView) in self.dayViews.enumerated() {
			guard let day = days[safe: index] else { continue }
			dayView.configure(day: day, isSelected: day.isInMonth && calendar.isDate(day.date, inSameDayAs: selectedDay), isToday: calendar.isDateInToday(day.date), showsPosters: showsPosters)
		}
	}

	/// Returns the day of the month at the given point.
	private func day(at point: CGPoint) -> Date? {
		let dayView = self.dayViews.first { $0.bounds.contains($0.convert(point, from: self.contentView)) }
		guard let day = dayView?.day, day.isInMonth else { return nil }
		return day.date
	}

	/// Selects the day under the given point once per day.
	private func selectDay(at point: CGPoint) {
		guard let date = self.day(at: point), date != self.touchedDay else { return }

		self.touchedDay = date
		self.daySelectionHandler?(date)
	}

	/// Lays out the weeks of the month.
	private func configureViews() {
		let weeksStackView = UIStackView()
		weeksStackView.axis = .vertical
		weeksStackView.distribution = .fillEqually
		weeksStackView.translatesAutoresizingMaskIntoConstraints = false
		self.contentView.addSubview(weeksStackView)

		for _ in 0 ..< Self.weekCount {
			let weekStackView = UIStackView()
			weekStackView.distribution = .fillEqually

			for _ in 0 ..< 7 {
				let dayView = JournalCalendarDayView()
				dayView.activationHandler = { [weak self] date in
					self?.daySelectionHandler?(date)
				}
				weekStackView.addArrangedSubview(dayView)
				self.dayViews.append(dayView)
			}

			weeksStackView.addArrangedSubview(weekStackView)
			self.weekStackViews.append(weekStackView)
		}

		NSLayoutConstraint.activate([
			weeksStackView.topAnchor.constraint(equalTo: self.contentView.topAnchor),
			weeksStackView.bottomAnchor.constraint(equalTo: self.contentView.bottomAnchor),
			weeksStackView.leadingAnchor.constraint(equalTo: self.contentView.leadingAnchor),
			weeksStackView.trailingAnchor.constraint(equalTo: self.contentView.trailingAnchor)
		])

		let tapGestureRecognizer = UITapGestureRecognizer(target: self, action: #selector(self.handleTap(_:)))
		self.contentView.addGestureRecognizer(tapGestureRecognizer)

		let panGestureRecognizer = UIPanGestureRecognizer(target: self, action: #selector(self.handlePan(_:)))
		panGestureRecognizer.delegate = self
		self.contentView.addGestureRecognizer(panGestureRecognizer)
	}

	// MARK: - Actions
	/// Selects the tapped day.
	@objc private func handleTap(_ gestureRecognizer: UITapGestureRecognizer) {
		self.touchedDay = nil
		self.selectDay(at: gestureRecognizer.location(in: self.contentView))
	}

	/// Selects each day the finger passes over.
	@objc private func handlePan(_ gestureRecognizer: UIPanGestureRecognizer) {
		switch gestureRecognizer.state {
		case .began:
			self.touchedDay = nil
			self.selectDay(at: gestureRecognizer.location(in: self.contentView))
		case .changed:
			self.selectDay(at: gestureRecognizer.location(in: self.contentView))
		default:
			self.touchedDay = nil
		}
	}
}

// MARK: - UIGestureRecognizerDelegate
extension JournalCalendarMonthCollectionViewCell: UIGestureRecognizerDelegate {
	override func gestureRecognizerShouldBegin(_ gestureRecognizer: UIGestureRecognizer) -> Bool {
		guard let panGestureRecognizer = gestureRecognizer as? UIPanGestureRecognizer else {
			return super.gestureRecognizerShouldBegin(gestureRecognizer)
		}

		// Vertical swipes scroll between months.
		let velocity = panGestureRecognizer.velocity(in: self.contentView)
		return abs(velocity.x) > abs(velocity.y)
	}

	func gestureRecognizer(_ gestureRecognizer: UIGestureRecognizer, shouldBeRequiredToFailBy otherGestureRecognizer: UIGestureRecognizer) -> Bool {
		gestureRecognizer is UIPanGestureRecognizer && otherGestureRecognizer.view is UIScrollView
	}
}
