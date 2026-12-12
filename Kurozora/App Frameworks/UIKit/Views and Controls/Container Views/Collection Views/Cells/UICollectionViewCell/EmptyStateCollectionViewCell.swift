//
//  EmptyStateCollectionViewCell.swift
//  Kurozora
//
//  Created by Khoren Katklian on 22/11/2026.
//  Copyright © 2026 Kurozora. All rights reserved.
//

import UIKit

/// A cell showing an empty state among other sections of a list.
class EmptyStateCollectionViewCell: UICollectionViewCell {
	// MARK: - Views
	/// The image, title, and message of the empty state.
	private let emptyBackgroundView = EmptyBackgroundView()

	// MARK: - Initializers
	override init(frame: CGRect) {
		super.init(frame: frame)
		self.configureViews()
	}

	required init?(coder: NSCoder) {
		super.init(coder: coder)
		self.configureViews()
	}

	// MARK: - Functions
	/// Configures the cell with the given empty state.
	///
	/// - Parameters:
	///    - image: The image above the title.
	///    - title: The title of the empty state.
	///    - detail: The message below the title.
	func configure(image: UIImage, title: String, detail: String?) {
		self.emptyBackgroundView.configureImageView(image: image)
		self.emptyBackgroundView.configureLabels(title: title, detail: detail)
	}

	/// Sizes the empty state to its content.
	private func configureViews() {
		self.emptyBackgroundView.translatesAutoresizingMaskIntoConstraints = false
		self.contentView.addSubview(self.emptyBackgroundView)

		NSLayoutConstraint.activate([
			self.emptyBackgroundView.topAnchor.constraint(equalTo: self.contentView.topAnchor),
			self.emptyBackgroundView.bottomAnchor.constraint(equalTo: self.contentView.bottomAnchor),
			self.emptyBackgroundView.leadingAnchor.constraint(equalTo: self.contentView.leadingAnchor),
			self.emptyBackgroundView.trailingAnchor.constraint(equalTo: self.contentView.trailingAnchor),
			self.emptyBackgroundView.heightAnchor.constraint(equalTo: self.emptyBackgroundView.contentView.heightAnchor, constant: 32)
		])
	}
}
