//
//  WhatsNewItemView.swift
//  Kurozora
//
//  Created by Khoren Katklian on 19/12/2026.
//  Copyright © 2026 Kurozora. All rights reserved.
//

import UIKit

/// A row showing a feature's symbol beside its title and description.
final class WhatsNewItemView: UIView {
	// MARK: - Views
	/// The image view showing the feature's symbol.
	private let imageView = UIImageView()

	/// The label showing the feature's name.
	private let titleLabel = KLabel()

	/// The label showing the feature's description.
	private let subtitleLabel = KSecondaryLabel()

	/// The stack view holding the feature's name and description.
	private let textStackView = UIStackView()

	// MARK: - Initializers
	override init(frame: CGRect) {
		super.init(frame: frame)
		self.configureView()
	}

	required init?(coder: NSCoder) {
		super.init(coder: coder)
		self.configureView()
	}

	// MARK: - Functions
	/// Shows the given feature.
	///
	/// - Parameter item: The feature to show.
	func configure(using item: WhatsNewItem) {
		self.imageView.image = item.image
		self.titleLabel.text = item.title
		self.subtitleLabel.text = item.subtitle
	}

	/// Lays out the symbol centered beside the feature's name and description.
	private func configureView() {
		self.imageView.translatesAutoresizingMaskIntoConstraints = false
		self.imageView.contentMode = .scaleAspectFit
		self.imageView.theme_tintColor = KThemePicker.tintColor.rawValue
		self.imageView.isAccessibilityElement = false

		self.titleLabel.font = .preferredFont(forTextStyle: .headline)
		self.titleLabel.adjustsFontForContentSizeCategory = true
		self.titleLabel.numberOfLines = 0

		self.subtitleLabel.font = .preferredFont(forTextStyle: .body)
		self.subtitleLabel.adjustsFontForContentSizeCategory = true
		self.subtitleLabel.numberOfLines = 0

		self.textStackView.translatesAutoresizingMaskIntoConstraints = false
		self.textStackView.axis = .vertical
		self.textStackView.spacing = 2.0
		self.textStackView.addArrangedSubview(self.titleLabel)
		self.textStackView.addArrangedSubview(self.subtitleLabel)

		self.addSubview(self.imageView)
		self.addSubview(self.textStackView)

		let imageSize: CGFloat = 40.0
		let imageViewTopConstraint = self.imageView.topAnchor.constraint(equalTo: self.topAnchor)
		imageViewTopConstraint.priority = .defaultLow
		let textStackViewTopConstraint = self.textStackView.topAnchor.constraint(equalTo: self.topAnchor)
		textStackViewTopConstraint.priority = .defaultLow

		NSLayoutConstraint.activate([
			self.imageView.leadingAnchor.constraint(equalTo: self.leadingAnchor),
			self.imageView.centerYAnchor.constraint(equalTo: self.centerYAnchor),
			self.imageView.topAnchor.constraint(greaterThanOrEqualTo: self.topAnchor),
			self.imageView.widthAnchor.constraint(equalToConstant: imageSize),
			self.imageView.heightAnchor.constraint(equalToConstant: imageSize),
			imageViewTopConstraint,

			self.textStackView.leadingAnchor.constraint(equalTo: self.imageView.trailingAnchor, constant: 16.0),
			self.textStackView.trailingAnchor.constraint(equalTo: self.trailingAnchor),
			self.textStackView.centerYAnchor.constraint(equalTo: self.centerYAnchor),
			self.textStackView.topAnchor.constraint(greaterThanOrEqualTo: self.topAnchor),
			textStackViewTopConstraint,
		])
	}
}
