//
//  CatalogEditorImageCell.swift
//  Kurozora
//
//  Created by Khoren Katklian on 16/12/2026.
//  Copyright © 2026 Kurozora. All rights reserved.
//

import UIKit

/// A row with an image of an entry, its size and a detail line.
class CatalogEditorImageCell: KTableViewCell {
	// MARK: - Views
	/// The image of the entry.
	let previewImageView = RoundedRectangleImageView()

	/// The size of the image.
	let titleLabel = KLabel()

	/// The text under the size.
	let detailLabel = KSecondaryLabel()

	/// The progress of the image's upload.
	let progressView = UIProgressView(progressViewStyle: .default)

	// MARK: - Properties
	override var isSkeletonEnabled: Bool {
		return false
	}

	/// The tallest the image is shown.
	private let maximumImageHeight: CGFloat = 80.0

	/// The widest the image is shown.
	private let maximumImageWidth: CGFloat = 142.0

	/// The constraint that keeps the image's width to height ratio.
	private var aspectRatioConstraint: NSLayoutConstraint?

	// MARK: - Functions
	override func sharedInit() {
		super.sharedInit()

		self.previewImageView.translatesAutoresizingMaskIntoConstraints = false
		self.previewImageView.contentMode = .scaleAspectFill
		self.previewImageView.theme_backgroundColor = KThemePicker.tableViewCellSelectedBackgroundColor.rawValue
		self.previewImageView.applyCornerRadius(8.0)

		self.titleLabel.font = .preferredFont(forTextStyle: .body)
		self.titleLabel.adjustsFontForContentSizeCategory = true
		self.titleLabel.numberOfLines = 0

		self.detailLabel.font = .preferredFont(forTextStyle: .footnote)
		self.detailLabel.adjustsFontForContentSizeCategory = true
		self.detailLabel.numberOfLines = 0

		self.progressView.theme_progressTintColor = KThemePicker.tintColor.rawValue
		self.progressView.theme_trackTintColor = KThemePicker.tableViewCellSelectedBackgroundColor.rawValue
		self.progressView.alpha = 0.0

		let textStackView = UIStackView(arrangedSubviews: [self.titleLabel, self.detailLabel, self.progressView])
		textStackView.axis = .vertical
		textStackView.spacing = 2
		textStackView.setCustomSpacing(8, after: self.detailLabel)

		let stackView = UIStackView(arrangedSubviews: [self.previewImageView, textStackView])
		stackView.translatesAutoresizingMaskIntoConstraints = false
		stackView.axis = .horizontal
		stackView.alignment = .center
		stackView.spacing = 12
		self.contentView.addSubview(stackView)

		let preferredHeightConstraint = self.previewImageView.heightAnchor.constraint(equalToConstant: self.maximumImageHeight)
		preferredHeightConstraint.priority = .defaultHigh

		NSLayoutConstraint.activate([
			preferredHeightConstraint,
			self.previewImageView.heightAnchor.constraint(lessThanOrEqualToConstant: self.maximumImageHeight),
			self.previewImageView.widthAnchor.constraint(lessThanOrEqualToConstant: self.maximumImageWidth),
			stackView.topAnchor.constraint(equalTo: self.contentView.topAnchor, constant: 8),
			stackView.bottomAnchor.constraint(equalTo: self.contentView.bottomAnchor, constant: -8),
			stackView.leadingAnchor.constraint(equalTo: self.contentView.layoutMarginsGuide.leadingAnchor),
			stackView.trailingAnchor.constraint(equalTo: self.contentView.layoutMarginsGuide.trailingAnchor)
		])
	}

	/// Configures the cell with the given image.
	///
	/// - Parameters:
	///    - imageURL: The link to the image.
	///    - placeholder: The image shown while the link loads.
	///    - aspectRatio: The width of the image divided by its height.
	///    - title: The size of the image.
	///    - detail: The text under the size.
	///    - isRemoved: Whether the changes remove the image.
	func configure(imageURL: String?, placeholder: UIImage? = nil, aspectRatio: CGFloat, title: String, detail: String?, isRemoved: Bool = false) {
		self.configureText(title: title, detail: detail, aspectRatio: aspectRatio, progress: nil)
		self.previewImageView.alpha = isRemoved ? 0.5 : 1.0
		self.previewImageView.image = placeholder

		if let imageURL {
			self.previewImageView.setImage(with: imageURL, placeholder: placeholder ?? UIImage())
		}
	}

	/// Configures the cell with an image that's uploading.
	///
	/// - Parameters:
	///    - image: The image.
	///    - aspectRatio: The width of the image divided by its height.
	///    - title: The size of the image.
	///    - detail: The text under the size.
	///    - progress: The fraction of the image sent.
	func configure(image: UIImage, aspectRatio: CGFloat, title: String, detail: String, progress: Float) {
		self.configureText(title: title, detail: detail, aspectRatio: aspectRatio, progress: progress)
		self.previewImageView.alpha = 1.0
		self.previewImageView.image = image
	}

	/// Shows how much of the image was sent.
	///
	/// - Parameters:
	///    - progress: The fraction of the image sent.
	///    - animated: Whether the bar animates to its new length.
	func setProgress(_ progress: Float, animated: Bool) {
		self.progressView.setProgress(progress, animated: animated)
	}

	/// Sets the text, shape and progress of the cell.
	///
	/// - Parameters:
	///    - title: The size of the image.
	///    - detail: The text under the size.
	///    - aspectRatio: The width of the image divided by its height.
	///    - progress: The fraction of the image sent.
	private func configureText(title: String, detail: String?, aspectRatio: CGFloat, progress: Float?) {
		self.titleLabel.text = title
		self.detailLabel.text = detail
		self.detailLabel.isHidden = detail == nil
		self.progressView.alpha = progress == nil ? 0.0 : 1.0
		self.progressView.setProgress(progress ?? 0.0, animated: false)

		if self.aspectRatioConstraint?.multiplier != aspectRatio {
			self.aspectRatioConstraint?.isActive = false
			self.aspectRatioConstraint = self.previewImageView.widthAnchor.constraint(equalTo: self.previewImageView.heightAnchor, multiplier: aspectRatio)
			self.aspectRatioConstraint?.isActive = true
		}
	}
}
