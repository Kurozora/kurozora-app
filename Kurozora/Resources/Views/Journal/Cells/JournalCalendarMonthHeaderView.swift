//
//  JournalCalendarMonthHeaderView.swift
//  Kurozora
//
//  Created by Khoren Katklian on 23/11/2026.
//  Copyright © 2026 Kurozora. All rights reserved.
//

import UIKit

/// The name and totals of a month of the Journal calendar.
class JournalCalendarMonthHeaderView: UICollectionReusableView {
	// MARK: - Properties
	/// The height of the header.
	static var height: CGFloat {
		12 + ceil(Self.titleFont.lineHeight) + 2 + ceil(Self.summaryFont.lineHeight) + 8
	}

	/// The font of the month's name.
	private static var titleFont: UIFont {
		UIFont.preferredFont(forTextStyle: .title2).bold
	}

	/// The font of the month's totals.
	private static var summaryFont: UIFont {
		UIFont.preferredFont(forTextStyle: .footnote)
	}

	// MARK: - Views
	/// The name of the month.
	private let titleLabel = KLabel()

	/// The totals of the month.
	private let summaryLabel = KSecondaryLabel()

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
	/// Configures the header with the given month.
	///
	/// - Parameters:
	///    - month: The first day of the month.
	///    - summary: The totals of the month.
	func configure(month: Date, summary: String) {
		self.titleLabel.text = month.formatted(.dateTime.month(.wide).year())
		self.summaryLabel.text = summary
	}

	/// Lays out the name above the totals.
	private func configureViews() {
		self.titleLabel.font = Self.titleFont
		self.titleLabel.accessibilityTraits = .header
		self.summaryLabel.font = Self.summaryFont

		let stackView = UIStackView(arrangedSubviews: [self.titleLabel, self.summaryLabel])
		stackView.axis = .vertical
		stackView.spacing = 2
		stackView.translatesAutoresizingMaskIntoConstraints = false
		self.addSubview(stackView)

		NSLayoutConstraint.activate([
			stackView.topAnchor.constraint(equalTo: self.topAnchor, constant: 12),
			stackView.leadingAnchor.constraint(equalTo: self.leadingAnchor, constant: JournalCollectionViewController.horizontalInset),
			stackView.trailingAnchor.constraint(equalTo: self.trailingAnchor, constant: -JournalCollectionViewController.horizontalInset)
		])
	}
}
