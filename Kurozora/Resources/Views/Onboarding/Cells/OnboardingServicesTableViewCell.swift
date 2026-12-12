//
//  OnboardingServicesTableViewCell.swift
//  Kurozora
//
//  Created by Khoren Katklian on 12/12/2026.
//  Copyright © 2026 Kurozora. All rights reserved.
//

import UIKit

class OnboardingServicesTableViewCell: OnboardingBaseTableViewCell {
	// MARK: - Views
	private let iconsStackView = UIStackView()
	private let descriptionLabel = KLabel()

	// MARK: - Properties
	/// The icons of the services a Kurozora Account gives access to.
	private let serviceIcons: [UIImage] = [
		.Icons.appBadge,
		.Icons.lock,
		.Icons.swatchplateFill,
		.Icons.message,
		.Icons.handRaised,
		.Icons.library
	]

	// MARK: - Initializers
	override init(style: UITableViewCell.CellStyle, reuseIdentifier: String?) {
		super.init(style: style, reuseIdentifier: reuseIdentifier)
		self.configureView()
	}

	required init?(coder: NSCoder) {
		super.init(coder: coder)
		self.configureView()
	}

	// MARK: - Functions
	override func configureCell() {
		self.descriptionLabel.text = L10n.accountServicesDescription
	}
}

// MARK: - Configure Views
private extension OnboardingServicesTableViewCell {
	func configureView() {
		self.backgroundColor = .clear
		self.selectionStyle = .none

		self.configureIconsStackView()
		self.configureDescriptionLabel()
		self.configureViewHierarchy()
		self.configureViewConstraints()
	}

	func configureIconsStackView() {
		self.iconsStackView.translatesAutoresizingMaskIntoConstraints = false
		self.iconsStackView.axis = .horizontal
		self.iconsStackView.distribution = .fillEqually
		self.iconsStackView.spacing = 12

		for serviceIcon in self.serviceIcons {
			let imageView = UIImageView(image: serviceIcon)
			imageView.contentMode = .scaleAspectFit
			imageView.setContentCompressionResistancePriority(.defaultLow, for: .horizontal)
			imageView.setContentCompressionResistancePriority(.defaultLow, for: .vertical)
			imageView.widthAnchor.constraint(equalTo: imageView.heightAnchor).isActive = true
			self.iconsStackView.addArrangedSubview(imageView)
		}
	}

	func configureDescriptionLabel() {
		self.descriptionLabel.translatesAutoresizingMaskIntoConstraints = false
		self.descriptionLabel.font = .preferredFont(forTextStyle: .subheadline)
		self.descriptionLabel.adjustsFontForContentSizeCategory = true
		self.descriptionLabel.textAlignment = .center
		self.descriptionLabel.numberOfLines = 0
	}

	func configureViewHierarchy() {
		self.contentView.addSubview(self.iconsStackView)
		self.contentView.addSubview(self.descriptionLabel)
	}

	func configureViewConstraints() {
		let fillsWidth = self.iconsStackView.widthAnchor.constraint(equalTo: self.contentView.layoutMarginsGuide.widthAnchor)
		fillsWidth.priority = .defaultHigh

		NSLayoutConstraint.activate([
			self.iconsStackView.topAnchor.constraint(equalTo: self.contentView.topAnchor, constant: 24),
			self.iconsStackView.centerXAnchor.constraint(equalTo: self.contentView.centerXAnchor),
			self.iconsStackView.leadingAnchor.constraint(greaterThanOrEqualTo: self.contentView.layoutMarginsGuide.leadingAnchor),
			self.contentView.layoutMarginsGuide.trailingAnchor.constraint(greaterThanOrEqualTo: self.iconsStackView.trailingAnchor),
			self.iconsStackView.widthAnchor.constraint(lessThanOrEqualToConstant: 372),
			fillsWidth,

			self.descriptionLabel.topAnchor.constraint(equalTo: self.iconsStackView.bottomAnchor, constant: 12),
			self.descriptionLabel.leadingAnchor.constraint(equalTo: self.contentView.layoutMarginsGuide.leadingAnchor),
			self.descriptionLabel.trailingAnchor.constraint(equalTo: self.contentView.layoutMarginsGuide.trailingAnchor),
			self.descriptionLabel.bottomAnchor.constraint(equalTo: self.contentView.bottomAnchor)
		])
	}
}
