//
//  JournalEpisodeCollectionViewCell.swift
//  Kurozora
//
//  Created by Khoren Katklian on 22/11/2026.
//  Copyright © 2026 Kurozora. All rights reserved.
//

import UIKit

/// A viewing of an episode listed under its Journal entry.
class JournalEpisodeCollectionViewCell: UICollectionViewCell {
	// MARK: - Properties
	/// The height of a row before it is measured.
	static let estimatedHeight: CGFloat = 66

	/// The banner and labels of the episode shown when the row is previewed.
	var previewView: UIView {
		self.rootStackView
	}

	// MARK: - Views
	/// The banner beside the labels.
	private let rootStackView = UIStackView()

	/// The banner of the episode.
	private let bannerImageView = BannerImageView()

	/// The themed border of the banner.
	private let bannerBorderView = BorderView()

	/// The episode of the viewing.
	private let titleLabel = KLabel()

	/// The time, source, and order of the viewing.
	private let detailLabel = KSecondaryLabel()

	/// The graph lanes passing beside the episode.
	private let lanesView = JournalLanesView()

	/// The width of the lanes.
	private var lanesWidthConstraint: NSLayoutConstraint?

	/// The space between the lanes and the episode.
	private var leadingConstraint: NSLayoutConstraint?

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

		self.bannerImageView.image = nil
	}

	// MARK: - Functions
	/// Configures the cell with the given viewing.
	///
	/// - Parameters:
	///    - viewing: The viewing to show.
	///    - title: The episode of the viewing.
	///    - detail: The time, source, and order of the viewing.
	///    - lanes: The graph lanes passing beside the episode.
	func configure(using viewing: JournalViewing, title: String, detail: String, lanes: Lanes?) {
		self.titleLabel.text = title
		self.detailLabel.text = detail
		self.detailLabel.isHidden = detail.isEmpty
		viewing.episode.attributes.bannerImage(imageView: self.bannerImageView)

		if let lanes {
			self.lanesView.isHidden = false
			self.lanesView.configure(segments: lanes.segments, node: nil, palette: lanes.palette, laneSpacing: lanes.laneSpacing)
			self.lanesWidthConstraint?.constant = JournalLanesView.width(forLaneCount: lanes.laneCount, laneSpacing: lanes.laneSpacing)
			self.leadingConstraint?.constant = 8
		} else {
			self.lanesView.isHidden = true
			self.lanesWidthConstraint?.constant = 0
			self.leadingConstraint?.constant = 0
		}

		self.accessibilityLabel = title
		self.accessibilityValue = detail
		self.accessibilityTraits = .button
	}

	/// Lays out the banner beside the labels.
	private func configureViews() {
		self.isAccessibilityElement = true

		self.bannerImageView.contentMode = .scaleAspectFill
		self.bannerImageView.applyCornerRadius(10)
		self.bannerImageView.translatesAutoresizingMaskIntoConstraints = false

		self.bannerBorderView.cornerRadius = 10
		self.bannerBorderView.isUserInteractionEnabled = false
		self.bannerBorderView.translatesAutoresizingMaskIntoConstraints = false
		self.bannerImageView.addSubview(self.bannerBorderView)

		self.titleLabel.font = UIFont.preferredFont(forTextStyle: .subheadline)
		self.titleLabel.numberOfLines = 2
		self.detailLabel.font = UIFont.preferredFont(forTextStyle: .footnote)
		self.detailLabel.numberOfLines = 2

		let labelsStackView = UIStackView(arrangedSubviews: [self.titleLabel, self.detailLabel])
		labelsStackView.axis = .vertical
		labelsStackView.spacing = 2

		self.rootStackView.addArrangedSubview(self.bannerImageView)
		self.rootStackView.addArrangedSubview(labelsStackView)
		self.rootStackView.axis = .horizontal
		self.rootStackView.alignment = .center
		self.rootStackView.spacing = JournalEntryCollectionViewCell.spacing
		self.rootStackView.translatesAutoresizingMaskIntoConstraints = false
		self.contentView.addSubview(self.rootStackView)

		self.lanesView.isHidden = true
		self.lanesView.translatesAutoresizingMaskIntoConstraints = false
		self.contentView.addSubview(self.lanesView)

		let lanesWidthConstraint = self.lanesView.widthAnchor.constraint(equalToConstant: 0)
		let leadingConstraint = self.rootStackView.leadingAnchor.constraint(equalTo: self.lanesView.trailingAnchor)
		self.lanesWidthConstraint = lanesWidthConstraint
		self.leadingConstraint = leadingConstraint

		NSLayoutConstraint.activate([
			self.lanesView.topAnchor.constraint(equalTo: self.contentView.topAnchor),
			self.lanesView.bottomAnchor.constraint(equalTo: self.contentView.bottomAnchor),
			self.lanesView.leadingAnchor.constraint(equalTo: self.contentView.leadingAnchor),
			lanesWidthConstraint,
			leadingConstraint,
			self.rootStackView.trailingAnchor.constraint(equalTo: self.contentView.trailingAnchor),
			self.rootStackView.topAnchor.constraint(equalTo: self.contentView.topAnchor),
			self.rootStackView.bottomAnchor.constraint(equalTo: self.contentView.bottomAnchor, constant: -JournalEntryCollectionViewCell.bottomSpacing),
			self.bannerImageView.widthAnchor.constraint(equalToConstant: JournalEntryCollectionViewCell.posterWidth),
			self.bannerImageView.heightAnchor.constraint(equalTo: self.bannerImageView.widthAnchor, multiplier: 9 / 16),
			self.bannerBorderView.topAnchor.constraint(equalTo: self.bannerImageView.topAnchor),
			self.bannerBorderView.bottomAnchor.constraint(equalTo: self.bannerImageView.bottomAnchor),
			self.bannerBorderView.leadingAnchor.constraint(equalTo: self.bannerImageView.leadingAnchor),
			self.bannerBorderView.trailingAnchor.constraint(equalTo: self.bannerImageView.trailingAnchor)
		])
	}
}

// MARK: - Lanes
extension JournalEpisodeCollectionViewCell {
	/// The graph lanes passing beside an episode.
	struct Lanes {
		/// The lanes passing through the row.
		let segments: [JournalLaneSegment]

		/// The number of lanes in the graph.
		let laneCount: Int

		/// The horizontal distance between lanes.
		let laneSpacing: CGFloat

		/// The palette the lanes are drawn with.
		let palette: JournalLanePalette
	}
}
