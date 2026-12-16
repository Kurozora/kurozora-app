//
//  CatalogEditorMatchCell.swift
//  Kurozora
//
//  Created by Khoren Katklian on 16/12/2026.
//  Copyright © 2026 Kurozora. All rights reserved.
//

import UIKit

/// A row with a picture, a name and a detail line.
class CatalogEditorMatchCell: KTableViewCell {
	// MARK: - Views
	/// The picture of the match.
	let pictureImageView = UIImageView()

	/// The name of the match.
	let nameLabel = KLabel()

	/// The text under the name.
	let detailLabel = KSecondaryLabel()

	// MARK: - Properties
	override var isSkeletonEnabled: Bool {
		return false
	}

	// MARK: - Functions
	override func sharedInit() {
		super.sharedInit()

		self.pictureImageView.translatesAutoresizingMaskIntoConstraints = false
		self.pictureImageView.contentMode = .scaleAspectFill
		self.pictureImageView.clipsToBounds = true
		self.pictureImageView.layerCornerRadius = 6
		self.pictureImageView.theme_tintColor = KThemePicker.subTextColor.rawValue

		self.nameLabel.font = .preferredFont(forTextStyle: .body)
		self.nameLabel.adjustsFontForContentSizeCategory = true
		self.nameLabel.numberOfLines = 0

		self.detailLabel.font = .preferredFont(forTextStyle: .footnote)
		self.detailLabel.adjustsFontForContentSizeCategory = true
		self.detailLabel.numberOfLines = 0

		let textStackView = UIStackView(arrangedSubviews: [self.nameLabel, self.detailLabel])
		textStackView.axis = .vertical
		textStackView.spacing = 2

		let stackView = UIStackView(arrangedSubviews: [self.pictureImageView, textStackView])
		stackView.translatesAutoresizingMaskIntoConstraints = false
		stackView.axis = .horizontal
		stackView.alignment = .center
		stackView.spacing = 12
		self.contentView.addSubview(stackView)

		NSLayoutConstraint.activate([
			self.pictureImageView.widthAnchor.constraint(equalToConstant: 36),
			self.pictureImageView.heightAnchor.constraint(equalToConstant: 48),
			stackView.topAnchor.constraint(equalTo: self.contentView.topAnchor, constant: 8),
			stackView.bottomAnchor.constraint(equalTo: self.contentView.bottomAnchor, constant: -8),
			stackView.leadingAnchor.constraint(equalTo: self.contentView.layoutMarginsGuide.leadingAnchor),
			stackView.trailingAnchor.constraint(equalTo: self.contentView.layoutMarginsGuide.trailingAnchor)
		])
	}

	/// Configures the cell with the given match.
	///
	/// - Parameters:
	///    - name: The name of the match.
	///    - detail: The text under the name.
	///    - imageURL: The link to the picture of the match.
	func configure(name: String, detail: String?, imageURL: String?) {
		let placeholder = UIImage(systemName: "photo") ?? UIImage()

		self.nameLabel.text = name
		self.detailLabel.text = detail
		self.detailLabel.isHidden = detail == nil
		self.pictureImageView.isHidden = imageURL == nil
		self.pictureImageView.image = placeholder

		if let imageURL {
			self.pictureImageView.setImage(with: imageURL, placeholder: placeholder)
		}
	}
}
