//
//  JournalCalendarDayView.swift
//  Kurozora
//
//  Created by Khoren Katklian on 22/11/2026.
//  Copyright © 2026 Kurozora. All rights reserved.
//

import UIKit

/// A day of the Journal calendar.
struct JournalCalendarDay {
	/// The start of the day.
	let date: Date

	/// Whether the day belongs to the shown month.
	let isInMonth: Bool

	/// The number of episodes listed on the day.
	let episodeCount: Int

	/// The posters of the anime listed on the day.
	let posters: [JournalCalendarPoster]
}

/// A day of the Journal calendar.
class JournalCalendarDayView: UIView {
	// MARK: - Properties
	/// The height of a day.
	static let height: CGFloat = 48

	/// The diameter of the circle behind the day number.
	private static let circleDiameter: CGFloat = 32

	/// The day the view shows.
	private(set) var day: JournalCalendarDay?

	/// The handler called when assistive technologies select the day.
	var activationHandler: ((Date) -> Void)?

	// MARK: - Views
	/// The line above the day.
	private let separatorView = UIView()

	/// The circle behind the day number.
	private let circleView = UIView()

	/// The day number.
	private let numberLabel = UILabel()

	/// The mark of a day with viewings.
	private let dotView = UIView()

	/// The posters of the anime watched on the day.
	private let postersView = JournalCalendarPostersView()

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
	/// Configures the view with the given day.
	///
	/// - Parameters:
	///    - day: The day to show.
	///    - isSelected: Whether the day is selected.
	///    - isToday: Whether the day is today.
	///    - showsPosters: Whether the day shows posters.
	func configure(day: JournalCalendarDay, isSelected: Bool, isToday: Bool, showsPosters: Bool) {
		self.day = day
		self.separatorView.isHidden = !day.isInMonth
		self.circleView.isHidden = !day.isInMonth
		self.dotView.isHidden = !day.isInMonth || day.episodeCount == 0 || showsPosters
		self.postersView.isHidden = !day.isInMonth || !showsPosters
		self.postersView.configure(posters: showsPosters && day.isInMonth ? day.posters : [], isSelected: isSelected)

		let font = UIFont.preferredFont(forTextStyle: .title3)
		self.numberLabel.text = day.date.formatted(.dateTime.day())
		self.numberLabel.font = isSelected || isToday ? font.semibold : font
		self.circleView.backgroundColor = isSelected ? KThemePicker.tintColor.colorValue : .clear
		self.separatorView.backgroundColor = KThemePicker.separatorColorLight.colorValue
		self.dotView.backgroundColor = KThemePicker.subTextColor.colorValue

		if isSelected {
			self.numberLabel.textColor = KThemePicker.tintedButtonTextColor.colorValue
		} else if isToday {
			self.numberLabel.textColor = KThemePicker.tintColor.colorValue
		} else {
			self.numberLabel.textColor = KThemePicker.textColor.colorValue
		}

		self.isAccessibilityElement = day.isInMonth
		self.accessibilityLabel = day.isInMonth ? day.date.formatted(date: .complete, time: .omitted) : nil
		self.accessibilityValue = day.isInMonth && day.episodeCount > 0 ? L10n.episodeCount(day.episodeCount) : nil
		self.accessibilityTraits = isSelected ? [.button, .selected] : .button
	}

	override func accessibilityActivate() -> Bool {
		guard let day = self.day, day.isInMonth else { return false }

		self.activationHandler?(day.date)
		return true
	}

	/// Lays out the line, the day number, the dot, and the posters.
	private func configureViews() {
		self.separatorView.translatesAutoresizingMaskIntoConstraints = false
		self.addSubview(self.separatorView)

		self.circleView.layer.cornerRadius = Self.circleDiameter / 2
		self.circleView.layer.cornerCurve = .circular
		self.circleView.translatesAutoresizingMaskIntoConstraints = false
		self.addSubview(self.circleView)

		self.numberLabel.textAlignment = .center
		self.numberLabel.adjustsFontSizeToFitWidth = true
		self.numberLabel.minimumScaleFactor = 0.7
		self.numberLabel.translatesAutoresizingMaskIntoConstraints = false
		self.circleView.addSubview(self.numberLabel)

		self.dotView.layer.cornerRadius = 2.5
		self.dotView.translatesAutoresizingMaskIntoConstraints = false
		self.addSubview(self.dotView)

		self.postersView.isHidden = true
		self.postersView.translatesAutoresizingMaskIntoConstraints = false
		self.addSubview(self.postersView)

		NSLayoutConstraint.activate([
			self.separatorView.topAnchor.constraint(equalTo: self.topAnchor),
			self.separatorView.leadingAnchor.constraint(equalTo: self.leadingAnchor),
			self.separatorView.trailingAnchor.constraint(equalTo: self.trailingAnchor),
			self.separatorView.heightAnchor.constraint(equalToConstant: 1 / max(self.traitCollection.displayScale, 1)),
			self.circleView.topAnchor.constraint(equalTo: self.topAnchor, constant: 4),
			self.circleView.centerXAnchor.constraint(equalTo: self.centerXAnchor),
			self.circleView.widthAnchor.constraint(equalToConstant: Self.circleDiameter),
			self.circleView.heightAnchor.constraint(equalToConstant: Self.circleDiameter),
			self.numberLabel.centerXAnchor.constraint(equalTo: self.circleView.centerXAnchor),
			self.numberLabel.centerYAnchor.constraint(equalTo: self.circleView.centerYAnchor),
			self.numberLabel.widthAnchor.constraint(lessThanOrEqualTo: self.circleView.widthAnchor, constant: -4),
			self.dotView.topAnchor.constraint(equalTo: self.circleView.bottomAnchor, constant: 3),
			self.dotView.centerXAnchor.constraint(equalTo: self.centerXAnchor),
			self.dotView.widthAnchor.constraint(equalToConstant: 5),
			self.dotView.heightAnchor.constraint(equalToConstant: 5),
			self.postersView.topAnchor.constraint(equalTo: self.circleView.bottomAnchor, constant: 8),
			self.postersView.bottomAnchor.constraint(equalTo: self.bottomAnchor, constant: -10),
			self.postersView.leadingAnchor.constraint(equalTo: self.leadingAnchor, constant: 6),
			self.postersView.trailingAnchor.constraint(equalTo: self.trailingAnchor, constant: -6)
		])
	}
}
