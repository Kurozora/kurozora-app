//
//  JournalTimelineLegendView.swift
//  Kurozora
//
//  Created by Khoren Katklian on 23/11/2026.
//  Copyright © 2026 Kurozora. All rights reserved.
//

import UIKit

/// The legend above the Journal timeline.
class JournalTimelineLegendView: UICollectionReusableView {
	// MARK: - Properties
	/// The height of the legend.
	static let height: CGFloat = 36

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
	/// Shows what the marks of the timeline mean.
	private func configureViews() {
		let items: [(UIImage?, String)] = [
			(UIImage(systemName: "circle.fill"), L10n.watched),
			(UIImage(systemName: "circle"), L10n.journalRewatched),
			(UIImage(systemName: "capsule.fill"), L10n.journalStartedToFinished)
		]

		let stackView = UIStackView()
		stackView.axis = .horizontal
		stackView.spacing = 14
		stackView.translatesAutoresizingMaskIntoConstraints = false
		self.addSubview(stackView)

		for (image, title) in items {
			let imageView = UIImageView(image: image?.withConfiguration(UIImage.SymbolConfiguration(textStyle: .caption2)))
			imageView.theme_tintColor = KThemePicker.subTextColor.rawValue

			let label = KSecondaryLabel()
			label.text = title
			label.font = UIFont.preferredFont(forTextStyle: .caption2)

			let itemStackView = UIStackView(arrangedSubviews: [imageView, label])
			itemStackView.spacing = 4
			itemStackView.alignment = .center
			stackView.addArrangedSubview(itemStackView)
		}

		stackView.addArrangedSubview(UIView())

		NSLayoutConstraint.activate([
			stackView.bottomAnchor.constraint(equalTo: self.bottomAnchor),
			stackView.heightAnchor.constraint(equalToConstant: 28),
			stackView.leadingAnchor.constraint(equalTo: self.leadingAnchor, constant: JournalCollectionViewController.horizontalInset),
			stackView.trailingAnchor.constraint(equalTo: self.trailingAnchor, constant: -JournalCollectionViewController.horizontalInset)
		])
	}
}
