//
//  ViewingDatePickerCollectionViewCell.swift
//  Kurozora
//
//  Created by Khoren Katklian on 22/11/2026.
//  Copyright © 2026 Kurozora. All rights reserved.
//

import UIKit

protocol ViewingDatePickerCollectionViewCellDelegate: AnyObject {
	func viewingDatePickerCollectionViewCell(_ cell: ViewingDatePickerCollectionViewCell, didChange date: Date)
}

/// A row of the viewing editor holding the viewing's date.
class ViewingDatePickerCollectionViewCell: ViewingGroupedCollectionViewCell {
	// MARK: - Views
	private let titleLabel: KLabel = {
		let label = KLabel()
		label.translatesAutoresizingMaskIntoConstraints = false
		label.font = .preferredFont(forTextStyle: .body)
		label.adjustsFontForContentSizeCategory = true
		label.text = L10n.viewingDate
		label.numberOfLines = 0
		return label
	}()

	private let datePicker: UIDatePicker = {
		let datePicker = UIDatePicker()
		datePicker.translatesAutoresizingMaskIntoConstraints = false
		datePicker.preferredDatePickerStyle = .compact
		datePicker.theme_tintColor = KThemePicker.tintColor.rawValue
		datePicker.setContentHuggingPriority(.required, for: .horizontal)
		datePicker.setContentCompressionResistancePriority(.required, for: .horizontal)
		return datePicker
	}()

	// MARK: - Properties
	weak var delegate: ViewingDatePickerCollectionViewCellDelegate?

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
	/// Configures the cell with the viewing's date.
	///
	/// - Parameters:
	///    - date: The date of the viewing.
	///    - includesTime: Whether the viewing's time is known.
	///    - isEnabled: Whether the date can be changed.
	///    - delegate: The delegate that receives change events.
	func configure(date: Date, includesTime: Bool, isEnabled: Bool, delegate: ViewingDatePickerCollectionViewCellDelegate?) {
		self.delegate = delegate
		self.datePicker.calendar = .app
		self.datePicker.timeZone = .app
		self.datePicker.datePickerMode = includesTime ? .dateAndTime : .date
		self.datePicker.maximumDate = Date()
		self.datePicker.date = date
		self.datePicker.isEnabled = isEnabled
		self.titleLabel.theme_textColor = isEnabled ? KThemePicker.textColor.rawValue : KThemePicker.subTextColor.rawValue
	}

	private func configureSubviews() {
		self.contentView.addSubview(self.titleLabel)
		self.contentView.addSubview(self.datePicker)

		NSLayoutConstraint.activate([
			self.titleLabel.leadingAnchor.constraint(equalTo: self.contentView.layoutMarginsGuide.leadingAnchor),
			self.titleLabel.topAnchor.constraint(greaterThanOrEqualTo: self.contentView.topAnchor, constant: 12),
			self.titleLabel.centerYAnchor.constraint(equalTo: self.datePicker.centerYAnchor),

			self.datePicker.leadingAnchor.constraint(greaterThanOrEqualTo: self.titleLabel.trailingAnchor, constant: 12),
			self.datePicker.trailingAnchor.constraint(equalTo: self.contentView.layoutMarginsGuide.trailingAnchor),
			self.datePicker.topAnchor.constraint(equalTo: self.contentView.topAnchor, constant: 8),
			self.datePicker.bottomAnchor.constraint(equalTo: self.contentView.bottomAnchor, constant: -8)
		])

		self.datePicker.addTarget(self, action: #selector(self.dateChanged), for: .valueChanged)
	}

	@objc private func dateChanged() {
		self.delegate?.viewingDatePickerCollectionViewCell(self, didChange: self.datePicker.date)
	}
}
