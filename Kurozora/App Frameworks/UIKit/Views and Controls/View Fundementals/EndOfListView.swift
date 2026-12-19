//
//  EndOfListView.swift
//  Kurozora
//
//  Created by Khoren Katklian on 14/12/2026.
//  Copyright © 2026 Kurozora. All rights reserved.
//

import UIKit

/// A view that tells the user they reached the end of a list.
class EndOfListView: UIView {
	// MARK: - Properties
	/// The names of the Kuro-chan stickers the view picks from.
	private static let stickerNames = [
		"angry", "confused", "embarrassed", "excited", "facepalm", "flop",
		"good-morning", "good-night", "heart", "hehe", "holding-back-tears", "kawaii",
		"meow", "pout", "salute", "shock", "shrug", "sob",
		"tada", "tehe", "thinking", "thirsty", "thumbs-up", "wow",
	]

	/// The image view showing Kuro-chan.
	private let imageView: UIImageView = {
		let imageView = UIImageView()
		imageView.translatesAutoresizingMaskIntoConstraints = false
		imageView.contentMode = .scaleAspectFit
		imageView.isAccessibilityElement = false
		return imageView
	}()

	/// The label showing the message.
	private let messageLabel: KSecondaryLabel = {
		let messageLabel = KSecondaryLabel()
		messageLabel.translatesAutoresizingMaskIntoConstraints = false
		messageLabel.font = UIFontMetrics(forTextStyle: .subheadline).scaledFont(for: .systemFont(ofSize: 15, weight: .semibold))
		messageLabel.adjustsFontForContentSizeCategory = true
		messageLabel.textAlignment = .center
		messageLabel.numberOfLines = 0
		return messageLabel
	}()

	// MARK: - Initializers
	override init(frame: CGRect) {
		super.init(frame: frame)
		self.sharedInit()
	}

	required init?(coder: NSCoder) {
		super.init(coder: coder)
		self.sharedInit()
	}

	// MARK: - Functions
	/// The shared settings used to initialize the view.
	private func sharedInit() {
		self.backgroundColor = .clear
		self.addSubview(self.imageView)
		self.addSubview(self.messageLabel)

		NSLayoutConstraint.activate([
			self.imageView.topAnchor.constraint(equalTo: self.topAnchor, constant: 24),
			self.imageView.centerXAnchor.constraint(equalTo: self.layoutMarginsGuide.centerXAnchor),
			self.imageView.widthAnchor.constraint(equalToConstant: 96),
			self.imageView.heightAnchor.constraint(equalToConstant: 96),

			self.messageLabel.topAnchor.constraint(equalTo: self.imageView.bottomAnchor, constant: 8),
			self.messageLabel.leadingAnchor.constraint(equalTo: self.layoutMarginsGuide.leadingAnchor),
			self.messageLabel.trailingAnchor.constraint(equalTo: self.layoutMarginsGuide.trailingAnchor),
			self.messageLabel.bottomAnchor.constraint(equalTo: self.bottomAnchor, constant: -16),
		])

		self.reloadText()
		self.shuffleSticker()
	}

	/// Shows a random Kuro-chan sticker.
	func shuffleSticker() {
		guard let stickerName = Self.stickerNames.randomElement() else { return }

		self.imageView.image = UIImage(named: "kurochan.\(stickerName)")
	}

	/// Re-applies the localized message.
	func reloadText() {
		self.messageLabel.text = L10n.youveReachedTheEnd
	}

	/// The height the view needs at the given width.
	///
	/// - Parameter width: The width the view is laid out at.
	///
	/// - Returns: The fitting height.
	func fittingHeight(forWidth width: CGFloat) -> CGFloat {
		let size = self.systemLayoutSizeFitting(
			CGSize(width: width, height: UIView.layoutFittingCompressedSize.height),
			withHorizontalFittingPriority: .required,
			verticalFittingPriority: .fittingSizeLevel
		)

		return ceil(size.height)
	}
}
