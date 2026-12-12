//
//  JournalCalendarWeekdaysView.swift
//  Kurozora
//
//  Created by Khoren Katklian on 22/11/2026.
//  Copyright © 2026 Kurozora. All rights reserved.
//

import UIKit

/// The weekday names kept above the Journal calendar.
class JournalCalendarWeekdaysView: UIView {
	// MARK: - Properties
	/// The height of the weekday names.
	static let height: CGFloat = 28

	// MARK: - Views
	/// The line below the weekday names.
	private let separatorView = UIView()

	/// The weekday names in the calendar's column order.
	private var weekdayLabels: [UILabel] = []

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
	/// Shows the latest theme colors.
	func applyTheme() {
		self.separatorView.backgroundColor = KThemePicker.separatorColorLight.colorValue
	}

	/// Shows the abbreviated or the single-letter weekday names.
	///
	/// - Parameter usesShortNames: Whether the abbreviated names are shown.
	func setUsesShortNames(_ usesShortNames: Bool) {
		var calendar = Calendar.current
		calendar.locale = .current
		let weekdaySymbols = usesShortNames ? calendar.shortStandaloneWeekdaySymbols : calendar.veryShortStandaloneWeekdaySymbols

		for (offset, label) in self.weekdayLabels.enumerated() {
			label.text = weekdaySymbols[(offset + calendar.firstWeekday - 1) % 7]
		}
	}

	/// Lays out the weekday names in the calendar's columns.
	private func configureViews() {
		self.isAccessibilityElement = false

		if #unavailable(iOS 26.0) {
			self.theme_backgroundColor = KThemePicker.backgroundColor.rawValue
		}

		self.weekdayLabels = (0 ..< 7).map { _ in
			let label = KSecondaryLabel()
			label.font = UIFont.preferredFont(forTextStyle: .caption1).semibold
			label.textAlignment = .center
			return label
		}
		self.setUsesShortNames(false)

		let weekdaysStackView = UIStackView(arrangedSubviews: self.weekdayLabels)
		weekdaysStackView.distribution = .fillEqually
		weekdaysStackView.translatesAutoresizingMaskIntoConstraints = false
		self.addSubview(weekdaysStackView)

		self.separatorView.backgroundColor = KThemePicker.separatorColorLight.colorValue
		self.separatorView.translatesAutoresizingMaskIntoConstraints = false
		self.addSubview(self.separatorView)

		NSLayoutConstraint.activate([
			weekdaysStackView.topAnchor.constraint(equalTo: self.topAnchor),
			weekdaysStackView.bottomAnchor.constraint(equalTo: self.bottomAnchor),
			weekdaysStackView.leadingAnchor.constraint(equalTo: self.leadingAnchor),
			weekdaysStackView.trailingAnchor.constraint(equalTo: self.trailingAnchor),
			self.separatorView.leadingAnchor.constraint(equalTo: self.leadingAnchor),
			self.separatorView.trailingAnchor.constraint(equalTo: self.trailingAnchor),
			self.separatorView.bottomAnchor.constraint(equalTo: self.bottomAnchor),
			self.separatorView.heightAnchor.constraint(equalToConstant: 1 / max(self.traitCollection.displayScale, 1))
		])
	}
}
