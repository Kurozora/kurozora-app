//
//  JournalBadgeView.swift
//  Kurozora
//
//  Created by Khoren Katklian on 22/11/2026.
//  Copyright © 2026 Kurozora. All rights reserved.
//

import UIKit

/// A capsule label marking a Journal session.
class JournalBadgeView: UIView {
	// MARK: - Views
	/// The text of the badge.
	private let label = UILabel()

	// MARK: - Initializers
	/// Creates a badge with the given text.
	///
	/// - Parameter text: The text of the badge.
	init(text: String) {
		super.init(frame: .zero)

		self.label.text = text
		self.label.font = UIFont.preferredFont(forTextStyle: .caption2).bold
		self.label.adjustsFontForContentSizeCategory = true
		self.label.textColor = KThemePicker.textColor.colorValue
		self.label.translatesAutoresizingMaskIntoConstraints = false
		self.backgroundColor = KThemePicker.tableViewCellSelectedBackgroundColor.colorValue
		self.layer.cornerCurve = .continuous
		self.addSubview(self.label)

		NSLayoutConstraint.activate([
			self.label.topAnchor.constraint(equalTo: self.topAnchor, constant: 2),
			self.label.bottomAnchor.constraint(equalTo: self.bottomAnchor, constant: -2),
			self.label.leadingAnchor.constraint(equalTo: self.leadingAnchor, constant: 6),
			self.label.trailingAnchor.constraint(equalTo: self.trailingAnchor, constant: -6)
		])
	}

	required init?(coder: NSCoder) {
		fatalError("init(coder:) has not been implemented")
	}

	// MARK: - View
	override func layoutSubviews() {
		super.layoutSubviews()

		self.layer.cornerRadius = self.bounds.height / 2
	}
}
