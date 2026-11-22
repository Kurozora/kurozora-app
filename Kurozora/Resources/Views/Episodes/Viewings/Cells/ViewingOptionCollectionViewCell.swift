//
//  ViewingOptionCollectionViewCell.swift
//  Kurozora
//
//  Created by Khoren Katklian on 22/11/2026.
//  Copyright © 2026 Kurozora. All rights reserved.
//

import UIKit

/// A selectable row of the viewing editor.
class ViewingOptionCollectionViewCell: ViewingGroupedCollectionViewCell {
	// MARK: - Views
	private let titleLabel: KLabel = {
		let label = KLabel()
		label.translatesAutoresizingMaskIntoConstraints = false
		label.font = .preferredFont(forTextStyle: .body)
		label.adjustsFontForContentSizeCategory = true
		label.numberOfLines = 0
		return label
	}()

	private let checkmarkImageView: UIImageView = {
		let imageView = UIImageView(image: UIImage(systemName: "checkmark"))
		imageView.translatesAutoresizingMaskIntoConstraints = false
		imageView.contentMode = .scaleAspectFit
		imageView.preferredSymbolConfiguration = UIImage.SymbolConfiguration(textStyle: .body, scale: .medium)
		imageView.theme_tintColor = KThemePicker.tintColor.rawValue
		imageView.setContentHuggingPriority(.required, for: .horizontal)
		imageView.setContentCompressionResistancePriority(.required, for: .horizontal)
		return imageView
	}()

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
	/// Configures the cell with the given option.
	///
	/// - Parameters:
	///    - title: The title of the option.
	///    - isChosen: Whether the option is chosen.
	func configure(title: String, isChosen: Bool) {
		self.titleLabel.text = title
		self.checkmarkImageView.alpha = isChosen ? 1.0 : 0.0
		self.accessibilityLabel = title
		self.accessibilityTraits = isChosen ? [.button, .selected] : .button
	}

	private func configureSubviews() {
		self.isAccessibilityElement = true

		self.contentView.addSubview(self.titleLabel)
		self.contentView.addSubview(self.checkmarkImageView)

		NSLayoutConstraint.activate([
			self.titleLabel.leadingAnchor.constraint(equalTo: self.contentView.layoutMarginsGuide.leadingAnchor),
			self.titleLabel.topAnchor.constraint(equalTo: self.contentView.topAnchor, constant: 12),
			self.titleLabel.bottomAnchor.constraint(equalTo: self.contentView.bottomAnchor, constant: -12),

			self.checkmarkImageView.leadingAnchor.constraint(greaterThanOrEqualTo: self.titleLabel.trailingAnchor, constant: 12),
			self.checkmarkImageView.trailingAnchor.constraint(equalTo: self.contentView.layoutMarginsGuide.trailingAnchor),
			self.checkmarkImageView.centerYAnchor.constraint(equalTo: self.titleLabel.centerYAnchor)
		])
	}
}
