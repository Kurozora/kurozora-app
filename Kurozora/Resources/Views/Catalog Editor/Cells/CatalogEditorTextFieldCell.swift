//
//  CatalogEditorTextFieldCell.swift
//  Kurozora
//
//  Created by Khoren Katklian on 16/12/2026.
//  Copyright © 2026 Kurozora. All rights reserved.
//

import UIKit

/// The delegate of a catalog editor text field cell.
protocol CatalogEditorTextFieldCellDelegate: AnyObject {
	/// Tells the delegate the text of the cell changed.
	///
	/// - Parameters:
	///    - cell: The cell whose text changed.
	///    - text: The new text.
	func catalogEditorTextFieldCell(_ cell: CatalogEditorTextFieldCell, didChangeText text: String)

	/// Tells the delegate the text of the cell wrapped onto a different number of lines.
	///
	/// - Parameter cell: The cell whose height changed.
	func catalogEditorTextFieldCellDidChangeHeight(_ cell: CatalogEditorTextFieldCell)

	/// Tells the delegate the return key was pressed.
	///
	/// - Parameter cell: The cell whose return key was pressed.
	func catalogEditorTextFieldCellDidReturn(_ cell: CatalogEditorTextFieldCell)
}

/// A row with a title, a single paragraph text input and a help line.
class CatalogEditorTextFieldCell: KTableViewCell {
	// MARK: - Views
	/// The title of the field.
	let titleLabel = KLabel()

	/// The text that explains the field.
	let helpLabel = KSecondaryLabel()

	/// The text input of the field.
	let textView = UITextView()

	/// The placeholder shown while the text input is empty.
	let placeholderLabel = KSecondaryLabel()

	/// The text shown before the value.
	let prefixLabel = KSecondaryLabel()

	/// The stack of the title and the input.
	private let fieldStackView = UIStackView()

	// MARK: - Properties
	override var isSkeletonEnabled: Bool {
		return false
	}

	/// The object that receives the cell's changes.
	weak var delegate: CatalogEditorTextFieldCellDelegate?

	/// The height of the text input after the last change.
	private var lastTextHeight: CGFloat = 0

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
		self.textView.returnKeyType = .done
		self.textView.theme_textColor = KThemePicker.tableViewCellTitleTextColor.rawValue
		self.textView.theme_tintColor = KThemePicker.tintColor.rawValue
		self.textView.delegate = self

		self.placeholderLabel.font = .preferredFont(forTextStyle: .body)
		self.placeholderLabel.adjustsFontForContentSizeCategory = true
		self.placeholderLabel.numberOfLines = 0
		self.placeholderLabel.translatesAutoresizingMaskIntoConstraints = false
		self.textView.addSubview(self.placeholderLabel)

		self.prefixLabel.font = .preferredFont(forTextStyle: .body)
		self.prefixLabel.adjustsFontForContentSizeCategory = true
		self.prefixLabel.numberOfLines = 0

		self.titleLabel.setContentCompressionResistancePriority(.required, for: .horizontal)
		self.prefixLabel.setContentHuggingPriority(.required, for: .horizontal)
		self.prefixLabel.setContentCompressionResistancePriority(.required, for: .horizontal)
		self.textView.setContentHuggingPriority(.defaultLow, for: .horizontal)

		let inputStackView = UIStackView(arrangedSubviews: [self.prefixLabel, self.textView])
		inputStackView.axis = .horizontal
		inputStackView.alignment = .top

		self.fieldStackView.addArrangedSubview(self.titleLabel)
		self.fieldStackView.addArrangedSubview(inputStackView)
		self.fieldStackView.axis = .horizontal
		self.fieldStackView.spacing = 12
		self.fieldStackView.alignment = .top

		let stackView = UIStackView(arrangedSubviews: [self.fieldStackView, self.helpLabel])
		stackView.translatesAutoresizingMaskIntoConstraints = false
		stackView.axis = .vertical
		stackView.spacing = 4
		self.contentView.addSubview(stackView)

		NSLayoutConstraint.activate([
			stackView.topAnchor.constraint(equalTo: self.contentView.topAnchor, constant: 15),
			stackView.bottomAnchor.constraint(equalTo: self.contentView.bottomAnchor, constant: -15),
			stackView.leadingAnchor.constraint(equalTo: self.contentView.layoutMarginsGuide.leadingAnchor),
			stackView.trailingAnchor.constraint(equalTo: self.contentView.layoutMarginsGuide.trailingAnchor),
			inputStackView.widthAnchor.constraint(greaterThanOrEqualTo: self.fieldStackView.widthAnchor, multiplier: 0.5),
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
	///    - prefix: The text shown before the value.
	///    - keyboardType: The keyboard the field uses.
	func configure(title: String?, help: String?, text: String, placeholder: String, prefix: String? = nil, keyboardType: UIKeyboardType) {
		let isStacked = prefix != nil
		let textAlignment: NSTextAlignment = title == nil || isStacked ? .natural : .right

		self.fieldStackView.axis = isStacked ? .vertical : .horizontal
		self.fieldStackView.alignment = isStacked ? .fill : .top
		self.fieldStackView.spacing = isStacked ? 6 : 12
		self.prefixLabel.text = prefix
		self.prefixLabel.isHidden = prefix == nil

		self.titleLabel.text = title
		self.titleLabel.isHidden = title == nil
		self.helpLabel.text = help
		self.helpLabel.isHidden = help == nil
		self.textView.textAlignment = textAlignment
		self.textView.text = text
		self.placeholderLabel.textAlignment = textAlignment
		self.placeholderLabel.text = placeholder
		self.placeholderLabel.isHidden = !text.isEmpty
		self.textView.keyboardType = keyboardType
		self.textView.autocapitalizationType = keyboardType == .default ? .sentences : .none
		self.textView.autocorrectionType = keyboardType == .default ? .default : .no
		self.lastTextHeight = 0
	}

	/// Clears the text of the field.
	func clearText() {
		self.textView.text = ""
		self.placeholderLabel.isHidden = false
		self.notifyHeightChangeIfNeeded()
	}

	/// Tells the delegate when the text wrapped onto a different number of lines.
	private func notifyHeightChangeIfNeeded() {
		let textHeight = self.textView.sizeThatFits(CGSize(width: self.textView.bounds.width, height: .greatestFiniteMagnitude)).height

		guard self.lastTextHeight != 0, textHeight != self.lastTextHeight else {
			self.lastTextHeight = textHeight
			return
		}

		self.lastTextHeight = textHeight
		self.delegate?.catalogEditorTextFieldCellDidChangeHeight(self)
	}
}

// MARK: - UITextViewDelegate
extension CatalogEditorTextFieldCell: UITextViewDelegate {
	func textViewDidBeginEditing(_ textView: UITextView) {
		self.lastTextHeight = textView.sizeThatFits(CGSize(width: textView.bounds.width, height: .greatestFiniteMagnitude)).height
	}

	func textView(_ textView: UITextView, shouldChangeTextIn range: NSRange, replacementText text: String) -> Bool {
		guard text.contains(where: \.isNewline) else { return true }

		if text.count == 1 {
			self.delegate?.catalogEditorTextFieldCellDidReturn(self)
			return false
		}

		guard
			let start = textView.position(from: textView.beginningOfDocument, offset: range.location),
			let end = textView.position(from: start, offset: range.length),
			let textRange = textView.textRange(from: start, to: end)
		else {
			return false
		}

		textView.replace(textRange, withText: text.components(separatedBy: .newlines).joined(separator: " "))
		return false
	}

	func textViewDidChange(_ textView: UITextView) {
		self.placeholderLabel.isHidden = !textView.text.isEmpty
		self.delegate?.catalogEditorTextFieldCell(self, didChangeText: textView.text)
		self.notifyHeightChangeIfNeeded()
	}
}
