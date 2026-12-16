//
//  CatalogEditorTextViewCell.swift
//  Kurozora
//
//  Created by Khoren Katklian on 16/12/2026.
//  Copyright © 2026 Kurozora. All rights reserved.
//

import UIKit

/// The delegate of a catalog editor text view cell.
protocol CatalogEditorTextViewCellDelegate: AnyObject {
	/// Tells the delegate the text of the cell changed.
	///
	/// - Parameters:
	///    - cell: The cell whose text changed.
	///    - text: The new text.
	func catalogEditorTextViewCell(_ cell: CatalogEditorTextViewCell, didChangeText text: String)
}

/// A row with a title, a text view and a help line.
class CatalogEditorTextViewCell: KTableViewCell {
	// MARK: - Views
	/// The title of the field.
	let titleLabel = KLabel()

	/// The text that explains the field.
	let helpLabel = KSecondaryLabel()

	/// The text view of the field.
	let textView = UITextView()

	/// The placeholder shown while the text view is empty.
	let placeholderLabel = KSecondaryLabel()

	// MARK: - Properties
	override var isSkeletonEnabled: Bool {
		return false
	}

	/// The object that receives the cell's changes.
	weak var delegate: CatalogEditorTextViewCellDelegate?

	// MARK: - Functions
	override func sharedInit() {
		super.sharedInit()
		self.selectionStyle = .none

		self.titleLabel.font = .preferredFont(forTextStyle: .body)
		self.titleLabel.adjustsFontForContentSizeCategory = true
		self.titleLabel.numberOfLines = 0

		self.helpLabel.font = .preferredFont(forTextStyle: .footnote)
		self.helpLabel.adjustsFontForContentSizeCategory = true
		self.helpLabel.numberOfLines = 0

		self.textView.font = .preferredFont(forTextStyle: .body)
		self.textView.adjustsFontForContentSizeCategory = true
		self.textView.isScrollEnabled = false
		self.textView.backgroundColor = .clear
		self.textView.textContainerInset = .zero
		self.textView.textContainer.lineFragmentPadding = 0
		self.textView.theme_textColor = KThemePicker.tableViewCellTitleTextColor.rawValue
		self.textView.theme_tintColor = KThemePicker.tintColor.rawValue
		self.textView.delegate = self

		self.placeholderLabel.font = .preferredFont(forTextStyle: .body)
		self.placeholderLabel.adjustsFontForContentSizeCategory = true
		self.placeholderLabel.numberOfLines = 0
		self.placeholderLabel.translatesAutoresizingMaskIntoConstraints = false
		self.textView.addSubview(self.placeholderLabel)

		let stackView = UIStackView(arrangedSubviews: [self.titleLabel, self.textView, self.helpLabel])
		stackView.translatesAutoresizingMaskIntoConstraints = false
		stackView.axis = .vertical
		stackView.spacing = 6
		self.contentView.addSubview(stackView)

		NSLayoutConstraint.activate([
			stackView.topAnchor.constraint(equalTo: self.contentView.topAnchor, constant: 10),
			stackView.bottomAnchor.constraint(equalTo: self.contentView.bottomAnchor, constant: -10),
			stackView.leadingAnchor.constraint(equalTo: self.contentView.layoutMarginsGuide.leadingAnchor),
			stackView.trailingAnchor.constraint(equalTo: self.contentView.layoutMarginsGuide.trailingAnchor),
			self.textView.heightAnchor.constraint(greaterThanOrEqualToConstant: 88),
			self.placeholderLabel.topAnchor.constraint(equalTo: self.textView.topAnchor),
			self.placeholderLabel.leadingAnchor.constraint(equalTo: self.textView.leadingAnchor),
			self.placeholderLabel.widthAnchor.constraint(equalTo: self.textView.widthAnchor)
		])
	}

	/// Configures the cell with the given field.
	///
	/// - Parameters:
	///    - title: The title of the field.
	///    - help: The text that explains the field.
	///    - text: The text of the field.
	///    - placeholder: The placeholder of the field.
	func configure(title: String?, help: String?, text: String, placeholder: String) {
		self.titleLabel.text = title
		self.titleLabel.isHidden = title == nil
		self.helpLabel.text = help
		self.helpLabel.isHidden = help == nil
		self.textView.text = text
		self.placeholderLabel.text = placeholder
		self.placeholderLabel.isHidden = !text.isEmpty
	}
}

// MARK: - UITextViewDelegate
extension CatalogEditorTextViewCell: UITextViewDelegate {
	func textViewDidChange(_ textView: UITextView) {
		self.placeholderLabel.isHidden = !textView.text.isEmpty
		self.delegate?.catalogEditorTextViewCell(self, didChangeText: textView.text)
	}
}
