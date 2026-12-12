//
//  JournalTimelineCollectionViewCell.swift
//  Kurozora
//
//  Created by Khoren Katklian on 22/11/2026.
//  Copyright © 2026 Kurozora. All rights reserved.
//

import UIKit

/// A row of the Journal timeline.
class JournalTimelineCollectionViewCell: UICollectionViewCell {
	// MARK: - Properties
	/// The height of an anime's row.
	static let seriesRowHeight: CGFloat = JournalEntryCollectionViewCell.posterWidth * 3 / 2 + 16

	/// The height of an episode's row.
	static let episodeRowHeight: CGFloat = JournalEntryCollectionViewCell.posterWidth * 9 / 16 + 16

	/// The width of an image.
	private static let imageWidth = JournalEntryCollectionViewCell.posterWidth

	/// The space between the labels column and the timeline.
	private static let columnSpacing: CGFloat = 8

	/// The handler called when the poster is tapped.
	var posterTapHandler: (() -> Void)?

	/// The handler called when the timeline is tapped.
	var timelineTapHandler: (() -> Void)?

	/// The horizontal position the timeline is kept at.
	private var targetOffset: CGFloat = 0

	/// Whether the timeline is sliding to its target position.
	private var isAnimatingOffset = false

	/// The handler called with the timeline's position whenever it moves.
	var scrollHandler: ((_ offset: CGFloat, _ isUserScroll: Bool) -> Void)?

	/// The handler called when the user starts swiping the timeline.
	var dragHandler: (() -> Void)?

	/// The image and title shown when the row is previewed.
	var previewView: UIView {
		self.labelsView
	}

	/// The horizontal span of the row's marks.
	var markExtent: ClosedRange<CGFloat>? {
		self.chartView.horizontalExtent
	}

	/// Whether the user is moving the timeline.
	var isScrollingTimeline: Bool {
		self.scrollView.isTracking || self.scrollView.isDecelerating
	}

	// MARK: - Views
	/// The image and title of the row.
	private let labelsView = UIView()

	/// The poster of an anime.
	private let posterImageView = PosterImageView()

	/// The banner of an episode.
	private let bannerImageView = BannerImageView()

	/// The themed border of the poster.
	private let posterBorderView = BorderView()

	/// The themed border of the banner.
	private let bannerBorderView = BorderView()

	/// The title of the anime or episode.
	private let titleLabel = KLabel()

	/// The horizontally scrolling timeline.
	private let scrollView = UIScrollView()

	/// The marks of the row.
	private let chartView = JournalTimelineChartView()

	/// The mask fading the timeline out at its edges.
	private let fadeMaskLayer = CAGradientLayer()

	/// The width of the labels column.
	private var labelsWidthConstraint: NSLayoutConstraint?

	/// The height of the row.
	private var heightConstraint: NSLayoutConstraint?

	/// The width of the timeline.
	private var chartWidthConstraint: NSLayoutConstraint?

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
	/// Returns the frames of the labels column and the visible timeline in a row of the given width.
	///
	/// - Parameters:
	///    - width: The width of the row.
	///    - traitCollection: The traits of the row.
	///
	/// - Returns: The frames of the columns with zero height.
	static func columnFrames(inWidth width: CGFloat, traitCollection: UITraitCollection) -> (labels: CGRect, timeline: CGRect) {
		let labelsX = JournalCollectionViewController.horizontalInset
		let labelsWidth = self.labelsWidth(for: traitCollection)
		let timelineX = labelsX + labelsWidth + self.columnSpacing
		let timelineWidth = max(width - timelineX, 0)
		return (CGRect(x: labelsX, y: 0, width: labelsWidth, height: 0), CGRect(x: timelineX, y: 0, width: timelineWidth, height: 0))
	}

	/// Returns the narrowest a day can be drawn.
	///
	/// - Parameter traitCollection: The traits of the timeline.
	///
	/// - Returns: The width of a day.
	static func minimumDayWidth(for traitCollection: UITraitCollection) -> CGFloat {
		traitCollection.horizontalSizeClass == .compact ? 2.5 : 4
	}

	/// Returns the width of the labels column.
	private static func labelsWidth(for traitCollection: UITraitCollection) -> CGFloat {
		traitCollection.horizontalSizeClass == .compact ? self.imageWidth : 240
	}

	/// Configures the cell as the row of an anime.
	///
	/// - Parameters:
	///    - row: The row of the anime.
	///    - scale: The days mapped to horizontal positions.
	///    - palette: The palette the marks are drawn with.
	///    - isExpanded: Whether the anime's episodes are shown.
	func configureSeries(row: JournalTimelineRow, scale: JournalTimelineScale, palette: JournalLanePalette, isExpanded: Bool) {
		self.posterImageView.isHidden = false
		self.bannerImageView.isHidden = true
		self.posterImageView.backgroundColor = row.series.posterBackgroundColor.map { UIColor(hexString: $0) } ?? KThemePicker.tableViewCellSelectedBackgroundColor.colorValue
		self.posterImageView.setImage(with: row.series.posterURL ?? "", placeholder: .Placeholders.showPoster)
		self.titleLabel.text = row.series.title
		self.titleLabel.font = UIFont.preferredFont(forTextStyle: .footnote)
		self.heightConstraint?.constant = Self.seriesRowHeight
		self.configureTimeline(marks: .series(row), scale: scale, palette: palette)

		let endString = row.series.endDate?.formatted(date: .abbreviated, time: .omitted) ?? L10n.today
		self.accessibilityLabel = row.series.title
		self.accessibilityValue = "\(row.series.startDate.formatted(date: .abbreviated, time: .omitted)) \u{2013} \(endString), \(L10n.episodeCount(row.series.firstWatchEpisodeCount))"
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

	/// Configures the cell as the row of an episode.
	///
	/// - Parameters:
	///    - viewing: The viewing of the episode.
	///    - title: The episode of the viewing.
	///    - marks: The viewing drawn in the timeline.
	///    - scale: The days mapped to horizontal positions.
	///    - palette: The palette the marks are drawn with.
	func configureEpisode(viewing: JournalViewing, title: String, marks: JournalTimelineChartView.Viewing, scale: JournalTimelineScale, palette: JournalLanePalette) {
		self.posterImageView.isHidden = true
		self.bannerImageView.isHidden = false
		viewing.episode.attributes.bannerImage(imageView: self.bannerImageView)
		self.titleLabel.text = title
		self.titleLabel.font = UIFont.preferredFont(forTextStyle: .caption1)
		self.heightConstraint?.constant = Self.episodeRowHeight
		self.configureTimeline(marks: .viewing(marks), scale: scale, palette: palette)

		self.accessibilityLabel = title
		self.accessibilityValue = marks.caption
		self.accessibilityCustomActions = nil

		if #available(iOS 18.0, macCatalyst 18.0, *) {
			self.accessibilityExpandedStatus = .unsupported
		}
	}

	/// Moves the timeline to the given position.
	///
	/// - Parameters:
	///    - offset: The horizontal position of the timeline's leading edge.
	///    - animated: Whether the move is animated.
	func setTimelineOffset(_ offset: CGFloat, animated: Bool) {
		self.targetOffset = offset
		guard abs(self.scrollView.contentOffset.x - offset) > 0.1 else { return }

		self.isAnimatingOffset = animated
		self.scrollView.setContentOffset(CGPoint(x: offset, y: 0), animated: animated)
	}

	/// Draws the given marks and sizes the timeline.
	private func configureTimeline(marks: JournalTimelineChartView.Marks, scale: JournalTimelineScale, palette: JournalLanePalette) {
		self.chartWidthConstraint?.constant = scale.width
		self.labelsWidthConstraint?.constant = Self.labelsWidth(for: self.traitCollection)
		self.titleLabel.isHidden = self.traitCollection.horizontalSizeClass == .compact
		self.chartView.configure(marks: marks, scale: scale, palette: palette)
	}

	override func prepareForReuse() {
		super.prepareForReuse()

		self.posterImageView.image = nil
		self.bannerImageView.image = nil
		self.posterTapHandler = nil
		self.timelineTapHandler = nil
		self.scrollHandler = nil
		self.dragHandler = nil
	}

	override func apply(_ layoutAttributes: UICollectionViewLayoutAttributes) {
		super.apply(layoutAttributes)

		self.chartView.todayDashPhase = layoutAttributes.frame.minY.truncatingRemainder(dividingBy: 5)
	}

	override func layoutSubviews() {
		super.layoutSubviews()

		// Resizing the timeline moves it back within its old width.
		self.scrollView.layoutIfNeeded()
		if !self.isScrollingTimeline, !self.isAnimatingOffset, abs(self.scrollView.contentOffset.x - self.targetOffset) > 0.1 {
			self.scrollView.contentOffset.x = self.targetOffset
		}

		self.updateFadeMask()
	}

	/// Keeps the fades at the edges of the visible timeline.
	private func updateFadeMask() {
		let bounds = self.scrollView.bounds
		let fadeLocation = min(JournalTimelineAxisView.fadeWidth / max(bounds.width, 1), 0.5)

		CATransaction.begin()
		CATransaction.setDisableActions(true)
		self.fadeMaskLayer.frame = bounds
		self.fadeMaskLayer.locations = [0, NSNumber(value: Double(fadeLocation)), NSNumber(value: Double(1 - fadeLocation)), 1]
		CATransaction.commit()
	}

	/// Lays out the labels column beside the timeline.
	private func configureViews() {
		self.isAccessibilityElement = true
		self.accessibilityTraits = .button
		self.clipsToBounds = true

		for imageView in [self.posterImageView, self.bannerImageView] as [UIImageView] {
			imageView.contentMode = .scaleAspectFill
			imageView.translatesAutoresizingMaskIntoConstraints = false
			self.labelsView.addSubview(imageView)
		}
		self.posterImageView.applyCornerRadius(22)
		self.posterImageView.isUserInteractionEnabled = true
		self.posterImageView.addGestureRecognizer(UITapGestureRecognizer(target: self, action: #selector(self.handlePosterTap)))
		self.bannerImageView.applyCornerRadius(10)

		for (borderView, imageView, cornerRadius) in [(self.posterBorderView, self.posterImageView as UIImageView, 22), (self.bannerBorderView, self.bannerImageView, 10)] as [(BorderView, UIImageView, CGFloat)] {
			borderView.cornerRadius = cornerRadius
			borderView.isUserInteractionEnabled = false
			borderView.translatesAutoresizingMaskIntoConstraints = false
			imageView.addSubview(borderView)

			NSLayoutConstraint.activate([
				borderView.topAnchor.constraint(equalTo: imageView.topAnchor),
				borderView.bottomAnchor.constraint(equalTo: imageView.bottomAnchor),
				borderView.leadingAnchor.constraint(equalTo: imageView.leadingAnchor),
				borderView.trailingAnchor.constraint(equalTo: imageView.trailingAnchor)
			])
		}

		self.titleLabel.numberOfLines = 2
		self.titleLabel.translatesAutoresizingMaskIntoConstraints = false
		self.labelsView.addSubview(self.titleLabel)

		self.labelsView.translatesAutoresizingMaskIntoConstraints = false
		self.contentView.addSubview(self.labelsView)

		self.fadeMaskLayer.colors = [UIColor.clear.cgColor, UIColor.black.cgColor, UIColor.black.cgColor, UIColor.clear.cgColor]
		self.fadeMaskLayer.startPoint = CGPoint(x: 0, y: 0.5)
		self.fadeMaskLayer.endPoint = CGPoint(x: 1, y: 0.5)

		self.scrollView.showsHorizontalScrollIndicator = false
		self.scrollView.alwaysBounceHorizontal = false
		self.scrollView.scrollsToTop = false
		self.scrollView.contentInset.right = JournalTimelineAxisView.fadeWidth
		self.scrollView.layer.mask = self.fadeMaskLayer
		self.scrollView.delegate = self
		self.scrollView.addGestureRecognizer(UITapGestureRecognizer(target: self, action: #selector(self.handleTimelineTap)))
		self.scrollView.translatesAutoresizingMaskIntoConstraints = false
		self.contentView.addSubview(self.scrollView)

		self.chartView.isUserInteractionEnabled = false
		self.chartView.translatesAutoresizingMaskIntoConstraints = false
		self.scrollView.addSubview(self.chartView)

		let labelsWidthConstraint = self.labelsView.widthAnchor.constraint(equalToConstant: Self.imageWidth)
		let heightConstraint = self.labelsView.heightAnchor.constraint(equalToConstant: Self.seriesRowHeight)
		let chartWidthConstraint = self.chartView.widthAnchor.constraint(equalToConstant: 0)
		let bottomConstraint = self.labelsView.bottomAnchor.constraint(equalTo: self.contentView.bottomAnchor)
		bottomConstraint.priority = .defaultHigh
		self.labelsWidthConstraint = labelsWidthConstraint
		self.heightConstraint = heightConstraint
		self.chartWidthConstraint = chartWidthConstraint

		NSLayoutConstraint.activate([
			labelsWidthConstraint,
			heightConstraint,
			bottomConstraint,
			self.labelsView.topAnchor.constraint(equalTo: self.contentView.topAnchor),
			self.labelsView.leadingAnchor.constraint(equalTo: self.contentView.leadingAnchor, constant: JournalCollectionViewController.horizontalInset),

			self.posterImageView.leadingAnchor.constraint(equalTo: self.labelsView.leadingAnchor),
			self.posterImageView.centerYAnchor.constraint(equalTo: self.labelsView.centerYAnchor),
			self.posterImageView.widthAnchor.constraint(equalToConstant: Self.imageWidth),
			self.posterImageView.heightAnchor.constraint(equalTo: self.posterImageView.widthAnchor, multiplier: 3 / 2),
			self.bannerImageView.leadingAnchor.constraint(equalTo: self.labelsView.leadingAnchor),
			self.bannerImageView.centerYAnchor.constraint(equalTo: self.labelsView.centerYAnchor),
			self.bannerImageView.widthAnchor.constraint(equalToConstant: Self.imageWidth),
			self.bannerImageView.heightAnchor.constraint(equalTo: self.bannerImageView.widthAnchor, multiplier: 9 / 16),
			self.titleLabel.leadingAnchor.constraint(equalTo: self.labelsView.leadingAnchor, constant: Self.imageWidth + 8),
			self.titleLabel.trailingAnchor.constraint(lessThanOrEqualTo: self.labelsView.trailingAnchor),
			self.titleLabel.centerYAnchor.constraint(equalTo: self.labelsView.centerYAnchor),

			self.scrollView.leadingAnchor.constraint(equalTo: self.labelsView.trailingAnchor, constant: Self.columnSpacing),
			self.scrollView.topAnchor.constraint(equalTo: self.contentView.topAnchor),
			self.scrollView.bottomAnchor.constraint(equalTo: self.contentView.bottomAnchor),
			self.scrollView.trailingAnchor.constraint(equalTo: self.contentView.trailingAnchor),

			chartWidthConstraint,
			self.chartView.topAnchor.constraint(equalTo: self.scrollView.contentLayoutGuide.topAnchor),
			self.chartView.bottomAnchor.constraint(equalTo: self.scrollView.contentLayoutGuide.bottomAnchor),
			self.chartView.leadingAnchor.constraint(equalTo: self.scrollView.contentLayoutGuide.leadingAnchor),
			self.chartView.trailingAnchor.constraint(equalTo: self.scrollView.contentLayoutGuide.trailingAnchor),
			self.chartView.heightAnchor.constraint(equalTo: self.scrollView.frameLayoutGuide.heightAnchor)
		])
	}

	// MARK: - Actions
	/// Reports the tapped poster.
	@objc private func handlePosterTap() {
		self.posterTapHandler?()
	}

	/// Reports the tapped timeline.
	@objc private func handleTimelineTap() {
		self.timelineTapHandler?()
	}
}

// MARK: - UIScrollViewDelegate
extension JournalTimelineCollectionViewCell: UIScrollViewDelegate {
	func scrollViewDidScroll(_ scrollView: UIScrollView) {
		self.updateFadeMask()

		if self.isScrollingTimeline {
			self.targetOffset = scrollView.contentOffset.x
		}

		guard self.isScrollingTimeline || self.isAnimatingOffset else { return }
		self.scrollHandler?(scrollView.contentOffset.x, self.isScrollingTimeline)
	}

	func scrollViewWillBeginDragging(_ scrollView: UIScrollView) {
		self.isAnimatingOffset = false
		self.dragHandler?()
	}

	func scrollViewDidEndScrollingAnimation(_ scrollView: UIScrollView) {
		self.isAnimatingOffset = false
	}
}
