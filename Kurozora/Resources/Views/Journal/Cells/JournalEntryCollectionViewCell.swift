//
//  JournalEntryCollectionViewCell.swift
//  Kurozora
//
//  Created by Khoren Katklian on 22/11/2026.
//  Copyright © 2026 Kurozora. All rights reserved.
//

import Cosmos
import UIKit

/// A Journal entry of an anime watched on one day.
class JournalEntryCollectionViewCell: UICollectionViewCell {
	// MARK: - Properties
	/// The width of a poster.
	static let posterWidth: CGFloat = 80

	/// The space between the poster and the labels.
	static let spacing: CGFloat = 12

	/// The space below the content of a row and of each of its episodes.
	static let bottomSpacing: CGFloat = 8

	/// The space between the contents of consecutive entries.
	static let entrySpacing: CGFloat = 16

	/// The height of a row before it is measured.
	static let estimatedHeight: CGFloat = posterWidth * 3 / 2 + bottomSpacing

	/// The handler called when the episodes are shown or hidden.
	var disclosureHandler: (() -> Void)?

	// MARK: - Views
	/// The poster of the anime.
	private let posterImageView = PosterImageView()

	/// The themed border of the poster.
	private let posterBorderView = BorderView()

	/// The title of the anime.
	private let titleLabel = KLabel()

	/// The number of episodes watched.
	private let detailLabel = KSecondaryLabel()

	/// The user's rating of the anime.
	private let ratingView = KCosmosView(frame: .zero, settings: CosmosSettings())

	/// The mark of a favorited anime.
	private let favoriteImageView = UIImageView(image: UIImage(systemName: "heart.fill"))

	/// The mark of a reviewed anime.
	private let reviewImageView = UIImageView(image: UIImage(systemName: "text.alignleft"))

	/// The rating, favorite, review, and badges of the entry.
	private let metadataStackView = UIStackView()

	/// The button showing or hiding the entry's episodes.
	private let disclosureButton = JournalDisclosureButton()

	// MARK: - Initializers
	override init(frame: CGRect) {
		super.init(frame: frame)
		self.configureViews()
	}

	required init?(coder: NSCoder) {
		super.init(coder: coder)
		self.configureViews()
	}

	// MARK: - View
	override func prepareForReuse() {
		super.prepareForReuse()

		self.posterImageView.image = nil
		self.disclosureHandler = nil
	}

	/// Extends the disclosure button's touch area to the trailing edge of the screen.
	override func hitTest(_ point: CGPoint, with event: UIEvent?) -> UIView? {
		self.disclosureButton.hitTarget(at: point, in: self) ?? super.hitTest(point, with: event)
	}

	// MARK: - Functions
	/// Configures the cell with the given entry.
	///
	/// - Parameter entry: The entry to show.
	func configure(using entry: Entry) {
		self.titleLabel.text = entry.title
		self.detailLabel.text = entry.detail

		self.posterImageView.backgroundColor = entry.posterBackgroundColor.map { UIColor(hexString: $0) } ?? KThemePicker.tableViewCellSelectedBackgroundColor.colorValue
		self.posterImageView.setImage(with: entry.posterURL ?? "", placeholder: .Placeholders.showPoster)

		let rating = entry.rating ?? 0
		self.ratingView.rating = rating
		self.ratingView.isHidden = rating <= 0
		self.favoriteImageView.isHidden = !entry.isFavorited
		self.reviewImageView.isHidden = !entry.hasReview

		self.metadataStackView.arrangedSubviews
			.filter { $0 is JournalBadgeView }
			.forEach { $0.removeFromSuperview() }
		for badge in entry.badges {
			self.metadataStackView.addArrangedSubview(JournalBadgeView(text: badge))
		}
		self.metadataStackView.isHidden = rating <= 0 && !entry.isFavorited && !entry.hasReview && entry.badges.isEmpty

		self.disclosureButton.isExpanded = entry.isExpanded

		var accessibilityValues = [entry.detail]
		if rating > 0 {
			accessibilityValues.append(L10n.outOfFiveStars(rating.formatted()))
		}
		if entry.isFavorited {
			accessibilityValues.append(L10n.favorite)
		}
		if entry.hasReview {
			accessibilityValues.append(L10n.review)
		}
		accessibilityValues.append(contentsOf: entry.badges)

		self.accessibilityLabel = entry.title
		self.accessibilityValue = accessibilityValues.joined(separator: ", ")
		self.accessibilityTraits = .button
		self.accessibilityCustomActions = [
			UIAccessibilityCustomAction(name: L10n.episodes) { [weak self] _ in
				self?.disclosureHandler?()
				return true
			}
		]
	}

	/// Lays out the poster, the labels, and the disclosure button in a row.
	private func configureViews() {
		self.isAccessibilityElement = true

		self.posterImageView.contentMode = .scaleAspectFill
		self.posterImageView.applyCornerRadius(22)
		self.posterImageView.translatesAutoresizingMaskIntoConstraints = false

		self.posterBorderView.cornerRadius = 22
		self.posterBorderView.isUserInteractionEnabled = false
		self.posterBorderView.translatesAutoresizingMaskIntoConstraints = false

		let posterContainerView = UIView()
		posterContainerView.addSubview(self.posterImageView)
		posterContainerView.addSubview(self.posterBorderView)

		self.titleLabel.font = UIFont.preferredFont(forTextStyle: .headline)
		self.titleLabel.numberOfLines = 2
		self.detailLabel.font = UIFont.preferredFont(forTextStyle: .subheadline)
		self.detailLabel.numberOfLines = 2

		self.ratingView.settings.starSize = 12
		self.ratingView.settings.starMargin = 1
		self.ratingView.settings.updateOnTouch = false
		self.ratingView.settings.fillMode = .half
		self.ratingView.isUserInteractionEnabled = false
		self.ratingView.setContentHuggingPriority(.required, for: .horizontal)
		self.ratingView.setContentCompressionResistancePriority(.required, for: .horizontal)

		let symbolConfiguration = UIImage.SymbolConfiguration(textStyle: .caption1)
		self.favoriteImageView.preferredSymbolConfiguration = symbolConfiguration
		self.favoriteImageView.tintColor = KThemePicker.tintColor.colorValue
		self.reviewImageView.preferredSymbolConfiguration = symbolConfiguration
		self.reviewImageView.tintColor = KThemePicker.subTextColor.colorValue

		for imageView in [self.favoriteImageView, self.reviewImageView] {
			imageView.contentMode = .scaleAspectFit
			imageView.setContentHuggingPriority(.required, for: .horizontal)
			imageView.setContentCompressionResistancePriority(.required, for: .horizontal)
		}

		self.metadataStackView.addArrangedSubview(self.ratingView)
		self.metadataStackView.addArrangedSubview(self.favoriteImageView)
		self.metadataStackView.addArrangedSubview(self.reviewImageView)
		self.metadataStackView.axis = .horizontal
		self.metadataStackView.alignment = .center
		self.metadataStackView.spacing = 6

		let labelsStackView = UIStackView(arrangedSubviews: [self.titleLabel, self.detailLabel, self.metadataStackView])
		labelsStackView.axis = .vertical
		labelsStackView.alignment = .leading
		labelsStackView.spacing = 4
		labelsStackView.setCustomSpacing(8, after: self.detailLabel)

		self.disclosureButton.addAction(UIAction { [weak self] _ in
			self?.disclosureHandler?()
		}, for: .touchUpInside)

		let rootStackView = UIStackView(arrangedSubviews: [posterContainerView, labelsStackView, self.disclosureButton])
		rootStackView.axis = .horizontal
		rootStackView.alignment = .center
		rootStackView.spacing = Self.spacing
		rootStackView.translatesAutoresizingMaskIntoConstraints = false
		self.contentView.addSubview(rootStackView)

		NSLayoutConstraint.activate([
			posterContainerView.widthAnchor.constraint(equalToConstant: Self.posterWidth),
			posterContainerView.heightAnchor.constraint(equalTo: posterContainerView.widthAnchor, multiplier: 3 / 2),
			self.posterImageView.topAnchor.constraint(equalTo: posterContainerView.topAnchor),
			self.posterImageView.bottomAnchor.constraint(equalTo: posterContainerView.bottomAnchor),
			self.posterImageView.leadingAnchor.constraint(equalTo: posterContainerView.leadingAnchor),
			self.posterImageView.trailingAnchor.constraint(equalTo: posterContainerView.trailingAnchor),
			self.posterBorderView.topAnchor.constraint(equalTo: posterContainerView.topAnchor),
			self.posterBorderView.bottomAnchor.constraint(equalTo: posterContainerView.bottomAnchor),
			self.posterBorderView.leadingAnchor.constraint(equalTo: posterContainerView.leadingAnchor),
			self.posterBorderView.trailingAnchor.constraint(equalTo: posterContainerView.trailingAnchor),
			rootStackView.topAnchor.constraint(equalTo: self.contentView.topAnchor),
			rootStackView.bottomAnchor.constraint(equalTo: self.contentView.bottomAnchor, constant: -Self.bottomSpacing),
			rootStackView.leadingAnchor.constraint(equalTo: self.contentView.leadingAnchor),
			rootStackView.trailingAnchor.constraint(equalTo: self.contentView.trailingAnchor, constant: 12)
		])
	}
}

// MARK: - Entry
extension JournalEntryCollectionViewCell {
	/// The contents of a Journal entry.
	struct Entry {
		/// The title of the anime.
		let title: String

		/// The number of episodes watched.
		let detail: String

		/// The address of the anime's poster.
		let posterURL: String?

		/// The background color of the anime's poster.
		let posterBackgroundColor: String?

		/// The user's rating of the anime.
		let rating: Double?

		/// Whether the user favorited the anime.
		let isFavorited: Bool

		/// Whether the user wrote a review of the anime.
		let hasReview: Bool

		/// The badges of the entry.
		let badges: [String]

		/// Whether the entry's episodes are shown.
		let isExpanded: Bool
	}
}
