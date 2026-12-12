//
//  JournalGraphCollectionViewCell.swift
//  Kurozora
//
//  Created by Khoren Katklian on 22/11/2026.
//  Copyright © 2026 Kurozora. All rights reserved.
//

import UIKit

/// A row of the Journal graph.
class JournalGraphCollectionViewCell: UICollectionViewCell {
	// MARK: - Properties
	/// The handler called when the poster is tapped.
	var posterTapHandler: (() -> Void)?

	/// The poster and labels of a session shown when the row is previewed.
	var previewView: UIView {
		self.sessionStackView
	}

	// MARK: - Views
	/// The lanes passing through the row.
	private let lanesView = JournalLanesView()

	/// The heading of a day row.
	private let dayLabel = UILabel()

	/// The poster of a session's anime.
	private let posterImageView = PosterImageView()

	/// The themed border of the poster.
	private let posterBorderView = BorderView()

	/// The title of a session's anime.
	private let titleLabel = UILabel()

	/// The time and episodes of a session.
	private let detailLabel = UILabel()

	/// The badges of a session.
	private let badgesStackView = UIStackView()

	/// The content of a session row.
	private let sessionStackView = UIStackView()

	/// The width of the lanes.
	private var lanesWidthConstraint: NSLayoutConstraint?

	/// The constraints laying out a day row.
	private var dayConstraints: [NSLayoutConstraint] = []

	/// The constraints laying out a session row.
	private var sessionConstraints: [NSLayoutConstraint] = []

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
	/// Configures the cell as the heading of a day.
	///
	/// - Parameters:
	///    - title: The name of the day.
	///    - segments: The lanes passing through the row.
	///    - laneCount: The number of lanes in the graph.
	///    - laneSpacing: The horizontal distance between lanes.
	///    - palette: The palette the lanes are drawn with.
	func configureDay(title: String, segments: [JournalLaneSegment], laneCount: Int, laneSpacing: CGFloat, palette: JournalLanePalette) {
		self.dayLabel.text = title.uppercased(with: .current)
		self.dayLabel.isHidden = false
		self.sessionStackView.isHidden = true
		self.accessibilityCustomActions = nil
		NSLayoutConstraint.deactivate(self.sessionConstraints)
		NSLayoutConstraint.activate(self.dayConstraints)
		self.lanesWidthConstraint?.constant = JournalLanesView.width(forLaneCount: laneCount, laneSpacing: laneSpacing)
		self.lanesView.configure(segments: segments, node: nil, palette: palette, laneSpacing: laneSpacing)

		self.isAccessibilityElement = true
		self.accessibilityTraits = .header
		self.accessibilityLabel = title
		self.accessibilityValue = nil

		if #available(iOS 18.0, macCatalyst 18.0, *) {
			self.accessibilityExpandedStatus = .unsupported
		}
	}

	/// Configures the cell as a session.
	///
	/// - Parameters:
	///    - title: The title of the anime.
	///    - detail: The time and episodes of the session.
	///    - badges: The badges of the session.
	///    - posterURL: The address of the anime's poster.
	///    - posterBackgroundColor: The background color of the anime's poster.
	///    - segments: The lanes passing through the row.
	///    - node: The node of the session.
	///    - laneCount: The number of lanes in the graph.
	///    - laneSpacing: The horizontal distance between lanes.
	///    - palette: The palette the lanes are drawn with.
	///    - isExpanded: Whether the session's episodes are shown.
	func configureSession(title: String, detail: String, badges: [String], posterURL: String?, posterBackgroundColor: String?, segments: [JournalLaneSegment], node: JournalLaneNode?, laneCount: Int, laneSpacing: CGFloat, palette: JournalLanePalette, isExpanded: Bool) {
		self.dayLabel.isHidden = true
		self.sessionStackView.isHidden = false
		NSLayoutConstraint.deactivate(self.dayConstraints)
		NSLayoutConstraint.activate(self.sessionConstraints)
		self.titleLabel.text = title
		self.detailLabel.text = detail

		self.badgesStackView.arrangedSubviews.forEach { $0.removeFromSuperview() }
		badges.forEach { self.badgesStackView.addArrangedSubview(JournalBadgeView(text: $0)) }
		self.badgesStackView.addArrangedSubview(UIView())
		self.badgesStackView.isHidden = badges.isEmpty

		self.posterImageView.image = nil
		self.posterImageView.backgroundColor = posterBackgroundColor.map { UIColor(hexString: $0) } ?? KThemePicker.tableViewCellSelectedBackgroundColor.colorValue
		self.posterImageView.setImage(with: posterURL ?? "", placeholder: .Placeholders.showPoster)

		self.lanesWidthConstraint?.constant = JournalLanesView.width(forLaneCount: laneCount, laneSpacing: laneSpacing)
		self.lanesView.configure(segments: segments, node: node, palette: palette, laneSpacing: laneSpacing)

		self.isAccessibilityElement = true
		self.accessibilityTraits = .button
		self.accessibilityLabel = title
		self.accessibilityValue = ([detail] + badges).joined(separator: ", ")
		self.accessibilityCustomActions = [
			UIAccessibilityCustomAction(name: L10n.anime) { [weak self] _ in
				self?.posterTapHandler?()
				return true
			}
		]

		if #available(iOS 18.0, macCatalyst 18.0, *) {
			self.accessibilityExpandedStatus = isExpanded ? .expanded : .collapsed
		}
	}

	/// Lays out the lanes beside the row's content.
	private func configureViews() {
		self.lanesView.translatesAutoresizingMaskIntoConstraints = false
		self.contentView.addSubview(self.lanesView)

		self.dayLabel.font = UIFont.preferredFont(forTextStyle: .caption1).semibold
		self.dayLabel.adjustsFontForContentSizeCategory = true
		self.dayLabel.textColor = KThemePicker.subTextColor.colorValue
		self.dayLabel.translatesAutoresizingMaskIntoConstraints = false
		self.contentView.addSubview(self.dayLabel)

		self.posterImageView.contentMode = .scaleAspectFill
		self.posterImageView.applyCornerRadius(22)
		self.posterImageView.translatesAutoresizingMaskIntoConstraints = false

		self.posterBorderView.cornerRadius = 22
		self.posterBorderView.isUserInteractionEnabled = false
		self.posterBorderView.translatesAutoresizingMaskIntoConstraints = false
		self.posterImageView.addSubview(self.posterBorderView)

		self.titleLabel.font = UIFont.preferredFont(forTextStyle: .headline)
		self.titleLabel.textColor = KThemePicker.textColor.colorValue
		self.titleLabel.numberOfLines = 2
		self.detailLabel.font = UIFont.preferredFont(forTextStyle: .subheadline)
		self.detailLabel.textColor = KThemePicker.subTextColor.colorValue
		self.detailLabel.numberOfLines = 2

		for label in [self.titleLabel, self.detailLabel] {
			label.adjustsFontForContentSizeCategory = true
		}

		self.badgesStackView.axis = .horizontal
		self.badgesStackView.spacing = 4

		let labelsStackView = UIStackView(arrangedSubviews: [self.titleLabel, self.detailLabel, self.badgesStackView])
		labelsStackView.axis = .vertical
		labelsStackView.spacing = 4

		self.posterImageView.isUserInteractionEnabled = true
		self.posterImageView.addGestureRecognizer(UITapGestureRecognizer(target: self, action: #selector(self.handlePosterTap)))

		self.sessionStackView.addArrangedSubview(self.posterImageView)
		self.sessionStackView.addArrangedSubview(labelsStackView)
		self.sessionStackView.axis = .horizontal
		self.sessionStackView.alignment = .center
		self.sessionStackView.spacing = JournalEntryCollectionViewCell.spacing
		self.sessionStackView.translatesAutoresizingMaskIntoConstraints = false
		self.contentView.addSubview(self.sessionStackView)

		let lanesWidthConstraint = self.lanesView.widthAnchor.constraint(equalToConstant: JournalLanesView.width(forLaneCount: 1, laneSpacing: JournalLanesView.maximumLaneSpacing))
		self.lanesWidthConstraint = lanesWidthConstraint

		NSLayoutConstraint.activate([
			lanesWidthConstraint,
			self.lanesView.topAnchor.constraint(equalTo: self.contentView.topAnchor),
			self.lanesView.bottomAnchor.constraint(equalTo: self.contentView.bottomAnchor),
			self.lanesView.leadingAnchor.constraint(equalTo: self.contentView.leadingAnchor),
			self.dayLabel.leadingAnchor.constraint(equalTo: self.lanesView.trailingAnchor, constant: 8),
			self.dayLabel.trailingAnchor.constraint(lessThanOrEqualTo: self.contentView.trailingAnchor),
			self.posterImageView.widthAnchor.constraint(equalToConstant: JournalEntryCollectionViewCell.posterWidth),
			self.posterImageView.heightAnchor.constraint(equalTo: self.posterImageView.widthAnchor, multiplier: 3 / 2),
			self.posterBorderView.topAnchor.constraint(equalTo: self.posterImageView.topAnchor),
			self.posterBorderView.bottomAnchor.constraint(equalTo: self.posterImageView.bottomAnchor),
			self.posterBorderView.leadingAnchor.constraint(equalTo: self.posterImageView.leadingAnchor),
			self.posterBorderView.trailingAnchor.constraint(equalTo: self.posterImageView.trailingAnchor),
			self.sessionStackView.leadingAnchor.constraint(equalTo: self.lanesView.trailingAnchor, constant: 8),
			self.sessionStackView.trailingAnchor.constraint(equalTo: self.contentView.trailingAnchor)
		])

		self.dayConstraints = [
			self.dayLabel.topAnchor.constraint(equalTo: self.contentView.topAnchor, constant: 14),
			self.dayLabel.bottomAnchor.constraint(equalTo: self.contentView.bottomAnchor, constant: -4)
		]
		self.sessionConstraints = [
			self.sessionStackView.topAnchor.constraint(equalTo: self.contentView.topAnchor, constant: 8),
			self.sessionStackView.bottomAnchor.constraint(equalTo: self.contentView.bottomAnchor, constant: -8)
		]
		NSLayoutConstraint.activate(self.sessionConstraints)
	}

	override func prepareForReuse() {
		super.prepareForReuse()

		self.posterImageView.image = nil
		self.posterTapHandler = nil
	}

	// MARK: - Actions
	/// Reports the tapped poster.
	@objc private func handlePosterTap() {
		self.posterTapHandler?()
	}
}
