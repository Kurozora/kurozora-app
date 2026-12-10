//
//  BadgeLabel.swift
//  Kurozora
//
//  Created by Khoren Katklian on 10/12/2026.
//  Copyright © 2026 Kurozora. All rights reserved.
//

import UIKit

/// A red badge that shows a count.
final class BadgeLabel: UILabel {
	// MARK: - Properties
	override var intrinsicContentSize: CGSize {
		let size = super.intrinsicContentSize
		let height = ceil(self.font.lineHeight) + 4
		return CGSize(width: max(size.width + 10, height), height: height)
	}

	// MARK: - Initializers
	/// Creates a badge with text of the given size.
	///
	/// - Parameter fontSize: The size of the badge's text.
	init(fontSize: CGFloat) {
		super.init(frame: .zero)
		self.font = .systemFont(ofSize: fontSize, weight: .medium)
		self.sharedInit()
	}

	@available(*, unavailable)
	required init?(coder: NSCoder) {
		fatalError("init(coder:) has not been implemented")
	}

	// MARK: - View
	override func layoutSubviews() {
		super.layoutSubviews()
		self.layer.cornerRadius = self.bounds.height / 2
	}

	// MARK: - Functions
	/// The shared settings used to initialize the badge.
	private func sharedInit() {
		self.backgroundColor = .systemRed
		self.textColor = .white
		self.textAlignment = .center
		self.clipsToBounds = true
		self.setContentHuggingPriority(.required, for: .horizontal)
		self.setContentCompressionResistancePriority(.required, for: .horizontal)
	}
}
