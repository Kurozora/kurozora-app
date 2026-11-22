//
//  ViewingTimeToggleCollectionViewCell.swift
//  Kurozora
//
//  Created by Khoren Katklian on 22/11/2026.
//  Copyright © 2026 Kurozora. All rights reserved.
//

import UIKit

protocol ViewingTimeToggleCollectionViewCellDelegate: AnyObject {
	func viewingTimeToggleCollectionViewCell(_ cell: ViewingTimeToggleCollectionViewCell, didSet isOn: Bool)
}

/// A row of the viewing editor toggling the viewing's optional time.
class ViewingTimeToggleCollectionViewCell: ViewingGroupedCollectionViewCell {
	// MARK: - Views
	private let titleLabel: KLabel = {
		let label = KLabel()
		label.translatesAutoresizingMaskIntoConstraints = false
		label.font = .preferredFont(forTextStyle: .body)
		label.adjustsFontForContentSizeCategory = true
		label.text = L10n.viewingTime
		label.numberOfLines = 0
		return label
	}()

	private let toggle: KSwitch = {
		let toggle = KSwitch()
		toggle.translatesAutoresizingMaskIntoConstraints = false
		return toggle
	}()

	// MARK: - Properties
	weak var delegate: ViewingTimeToggleCollectionViewCellDelegate?

	// MARK: - Initializers
	override init(frame: CGRect) {
		super.init(frame: frame)
		self.configureSubviews()
	}

	required init?(coder: NSCoder) {
		super.init(coder: coder)
		self.configureSubviews()
	}

	// MARK: - Functions
	/// Configures the cell with the time toggle state.
	///
	/// - Parameters:
	///    - isOn: Whether the viewing's time is known.
	///    - isEnabled: Whether the toggle can be changed.
	///    - delegate: The delegate that receives change events.
	func configure(isOn: Bool, isEnabled: Bool, delegate: ViewingTimeToggleCollectionViewCellDelegate?) {
		self.delegate = delegate
		self.toggle.isOn = isOn
		self.toggle.isEnabled = isEnabled
		self.titleLabel.theme_textColor = isEnabled ? KThemePicker.textColor.rawValue : KThemePicker.subTextColor.rawValue
	}

	private func configureSubviews() {
		self.contentView.addSubview(self.titleLabel)
		self.contentView.addSubview(self.toggle)

		NSLayoutConstraint.activate([
			self.titleLabel.leadingAnchor.constraint(equalTo: self.contentView.layoutMarginsGuide.leadingAnchor),
			self.titleLabel.topAnchor.constraint(equalTo: self.contentView.topAnchor, constant: 12),
			self.titleLabel.bottomAnchor.constraint(equalTo: self.contentView.bottomAnchor, constant: -12),

			self.toggle.leadingAnchor.constraint(greaterThanOrEqualTo: self.titleLabel.trailingAnchor, constant: 12),
			self.toggle.trailingAnchor.constraint(equalTo: self.contentView.layoutMarginsGuide.trailingAnchor),
			self.toggle.centerYAnchor.constraint(equalTo: self.titleLabel.centerYAnchor),
			self.toggle.topAnchor.constraint(greaterThanOrEqualTo: self.contentView.topAnchor, constant: 8),
			self.contentView.bottomAnchor.constraint(greaterThanOrEqualTo: self.toggle.bottomAnchor, constant: 8)
		])

		self.toggle.addTarget(self, action: #selector(self.toggleChanged), for: .valueChanged)
	}

	@objc private func toggleChanged() {
		self.delegate?.viewingTimeToggleCollectionViewCell(self, didSet: self.toggle.isOn)
	}
}
