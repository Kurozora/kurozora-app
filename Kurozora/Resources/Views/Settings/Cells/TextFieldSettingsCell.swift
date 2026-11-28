//
//  TextFieldSettingsCell.swift
//  Kurozora
//
//  Created by Khoren Katklian on 29/11/2026.
//  Copyright © 2026 Kurozora. All rights reserved.
//

import UIKit

/// A settings cell with a text field.
class TextFieldSettingsCell: KTableViewCell {
	// MARK: - Views
	/// The text field of the cell.
	let textField = UITextField()

	// MARK: - Properties
	override var isSkeletonEnabled: Bool {
		return false
	}

	// MARK: - Functions
	override func sharedInit() {
		super.sharedInit()

		self.selectionStyle = .none

		self.textField.translatesAutoresizingMaskIntoConstraints = false
		self.textField.font = .preferredFont(forTextStyle: .body)
		self.textField.adjustsFontForContentSizeCategory = true
		self.textField.clearButtonMode = .whileEditing
		self.textField.theme_textColor = KThemePicker.tableViewCellTitleTextColor.rawValue
		self.textField.theme_tintColor = KThemePicker.tintColor.rawValue
		self.contentView.addSubview(self.textField)

		NSLayoutConstraint.activate([
			self.textField.topAnchor.constraint(equalTo: self.contentView.topAnchor, constant: 10),
			self.textField.bottomAnchor.constraint(equalTo: self.contentView.bottomAnchor, constant: -10),
			self.textField.leadingAnchor.constraint(equalTo: self.contentView.layoutMarginsGuide.leadingAnchor),
			self.textField.trailingAnchor.constraint(equalTo: self.contentView.layoutMarginsGuide.trailingAnchor),
			self.textField.heightAnchor.constraint(greaterThanOrEqualToConstant: 30)
		])
	}

	/// Configures the cell with the given placeholder and text.
	///
	/// - Parameters:
	///    - placeholder: The placeholder of the text field.
	///    - text: The text of the text field.
	func configure(placeholder: String, text: String) {
		self.textField.attributedPlaceholder = NSAttributedString(string: placeholder, attributes: [.foregroundColor: KThemePicker.subTextColor.colorValue])
		self.textField.text = text
	}
}
