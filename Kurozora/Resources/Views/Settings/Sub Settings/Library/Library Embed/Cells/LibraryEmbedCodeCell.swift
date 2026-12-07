//
//  LibraryEmbedCodeCell.swift
//  Kurozora
//
//  Created by Khoren Katklian on 09/12/2026.
//  Copyright © 2026 Kurozora. All rights reserved.
//

import UIKit

/// A cell that shows a code of a library embed with a button that copies it.
final class LibraryEmbedCodeCell: KTableViewCell {
	// MARK: - Views
	/// The label that names the code.
	private let titleLabel: KLabel = {
		let label = KLabel()
		label.translatesAutoresizingMaskIntoConstraints = false
		label.font = .preferredFont(forTextStyle: .subheadline)
		label.adjustsFontForContentSizeCategory = true
		label.theme_textColor = KThemePicker.tableViewCellTitleTextColor.rawValue
		return label
	}()

	/// The field that shows the code.
	private let codeTextField: ReadOnlyTextField = {
		let textField = ReadOnlyTextField()
		textField.translatesAutoresizingMaskIntoConstraints = false
		textField.font = .preferredFont(forTextStyle: .subheadline)
		textField.adjustsFontForContentSizeCategory = true
		return textField
	}()

	/// The button that copies the code.
	private let copyButton: UIButton = {
		var configuration = UIButton.Configuration.plain()
		configuration.title = L10n.copy
		configuration.contentInsets = NSDirectionalEdgeInsets(top: 4, leading: 8, bottom: 4, trailing: 0)
		configuration.titleTextAttributesTransformer = UIConfigurationTextAttributesTransformer { attributes in
			var attributes = attributes
			attributes.font = UIFont.systemFont(ofSize: UIFont.preferredFont(forTextStyle: .body).pointSize, weight: .semibold)
			return attributes
		}

		let button = UIButton(configuration: configuration)
		button.translatesAutoresizingMaskIntoConstraints = false
		button.theme_tintColor = KThemePicker.tintColor.rawValue
		button.setContentHuggingPriority(.required, for: .horizontal)
		button.setContentCompressionResistancePriority(.required, for: .horizontal)
		return button
	}()

	// MARK: - Properties
	override var isSkeletonEnabled: Bool {
		return false
	}

	/// The action performed when the copy button is tapped.
	private var copyAction: UIAction?

	// MARK: - Functions
	override func sharedInit() {
		super.sharedInit()

		self.selectionStyle = .none

		self.contentView.addSubview(self.titleLabel)
		self.contentView.addSubview(self.codeTextField)
		self.contentView.addSubview(self.copyButton)

		NSLayoutConstraint.activate([
			self.titleLabel.topAnchor.constraint(equalTo: self.contentView.topAnchor, constant: 10),
			self.titleLabel.leadingAnchor.constraint(equalTo: self.contentView.layoutMarginsGuide.leadingAnchor),
			self.titleLabel.trailingAnchor.constraint(equalTo: self.contentView.layoutMarginsGuide.trailingAnchor),

			self.codeTextField.topAnchor.constraint(equalTo: self.titleLabel.bottomAnchor, constant: 6),
			self.codeTextField.leadingAnchor.constraint(equalTo: self.contentView.layoutMarginsGuide.leadingAnchor),
			self.codeTextField.trailingAnchor.constraint(equalTo: self.copyButton.leadingAnchor, constant: -8),
			self.codeTextField.bottomAnchor.constraint(equalTo: self.contentView.bottomAnchor, constant: -10),
			self.codeTextField.heightAnchor.constraint(greaterThanOrEqualToConstant: 36),

			self.copyButton.centerYAnchor.constraint(equalTo: self.codeTextField.centerYAnchor),
			self.copyButton.trailingAnchor.constraint(equalTo: self.contentView.layoutMarginsGuide.trailingAnchor)
		])
	}

	/// Shows the given code with its name.
	///
	/// - Parameters:
	///    - title: The name of the code.
	///    - code: The code.
	///    - copyAction: The action performed when the copy button is tapped.
	func configure(title: String, code: String, copyAction: UIAction) {
		self.titleLabel.text = title
		self.codeTextField.text = code
		self.codeTextField.accessibilityLabel = title

		if let previousCopyAction = self.copyAction {
			self.copyButton.removeAction(previousCopyAction, for: .touchUpInside)
		}

		self.copyButton.addAction(copyAction, for: .touchUpInside)
		self.copyAction = copyAction
	}
}
