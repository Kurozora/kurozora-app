//
//  JournalCalendarPostersView.swift
//  Kurozora
//
//  Created by Khoren Katklian on 10/12/2026.
//  Copyright © 2026 Kurozora. All rights reserved.
//

import UIKit

/// The poster of an anime watched on a day of the Journal calendar.
struct JournalCalendarPoster: Equatable {
	/// The address of the poster.
	let url: String?

	/// The background color of the poster.
	let backgroundColor: String?
}

/// The posters of the anime watched on a day of the Journal calendar.
class JournalCalendarPostersView: UIView {
	// MARK: - Properties
	/// The largest number of posters a day shows.
	private static let maximumPosterCount = 2

	/// The narrowest poster shown beside another.
	private static let minimumPairedPosterWidth: CGFloat = 54

	/// The space between posters.
	private static let spacing: CGFloat = 6

	/// The corner radius of a poster relative to its width.
	private static let cornerRadiusRatio: CGFloat = 22 / JournalEntryCollectionViewCell.posterWidth

	/// The posters of the day.
	private var posters: [JournalCalendarPoster] = []

	/// Whether the day is selected.
	private var isSelected = false

	// MARK: - Views
	/// The images of the shown posters.
	private var posterImageViews: [PosterImageView] = []

	/// The themed borders of the shown posters.
	private var posterBorderViews: [BorderView] = []

	/// The rings around the posters of the selected day.
	private var selectionBorderViews: [JournalSelectionBorderView] = []

	/// The number of posters that don't fit.
	private let remainingLabel = UILabel()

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
	override func layoutSubviews() {
		super.layoutSubviews()

		let maximumWidth = min(self.bounds.height * 2 / 3, JournalEntryCollectionViewCell.posterWidth)
		let pairedWidth = min((self.bounds.width - Self.spacing) / 2, maximumWidth)
		let fittingCount = pairedWidth >= Self.minimumPairedPosterWidth ? Self.maximumPosterCount : 1
		let posterWidth = floor(fittingCount > 1 ? pairedWidth : min(self.bounds.width, maximumWidth))
		let posterSize = CGSize(width: posterWidth, height: floor(posterWidth * 3 / 2))
		let cornerRadius = posterWidth * Self.cornerRadiusRatio
		let shownCount = min(self.posters.count, fittingCount)
		let shownWidth = CGFloat(shownCount) * posterSize.width + CGFloat(max(shownCount - 1, 0)) * Self.spacing
		var originX = ((self.bounds.width - shownWidth) / 2).rounded()

		for index in self.posterImageViews.indices {
			let isShown = index < shownCount && posterWidth > 0
			self.posterImageViews[index].isHidden = !isShown
			self.posterBorderViews[index].isHidden = !isShown
			self.selectionBorderViews[index].isHidden = !isShown || !self.isSelected
			guard isShown else { continue }

			let frame = CGRect(origin: CGPoint(x: originX, y: 0), size: posterSize)
			self.posterImageViews[index].frame = frame
			self.posterImageViews[index].applyCornerRadius(cornerRadius)
			self.posterBorderViews[index].frame = frame
			self.posterBorderViews[index].cornerRadius = cornerRadius
			self.selectionBorderViews[index].frame = frame.insetBy(dx: -3, dy: -3)
			self.selectionBorderViews[index].cornerRadius = cornerRadius + 3
			originX += posterSize.width + Self.spacing
		}

		let remainingCount = self.posters.count - shownCount
		self.remainingLabel.isHidden = remainingCount <= 0 || shownCount == 0
		guard remainingCount > 0, let lastFrame = self.posterImageViews[safe: shownCount - 1]?.frame else { return }

		self.remainingLabel.text = "+\(remainingCount.formatted())"
		let textSize = self.remainingLabel.sizeThatFits(CGSize(width: CGFloat.greatestFiniteMagnitude, height: CGFloat.greatestFiniteMagnitude))
		let labelSize = CGSize(width: ceil(textSize.width) + 12, height: ceil(textSize.height) + 2)
		self.remainingLabel.frame = CGRect(x: lastFrame.maxX - labelSize.width - 4, y: lastFrame.maxY - labelSize.height - 4, width: labelSize.width, height: labelSize.height)
		self.remainingLabel.layer.cornerRadius = labelSize.height / 2
	}

	// MARK: - Functions
	/// Configures the view with the given posters.
	///
	/// - Parameters:
	///    - posters: The posters of the day, latest first.
	///    - isSelected: Whether the day is selected.
	func configure(posters: [JournalCalendarPoster], isSelected: Bool) {
		self.isSelected = isSelected

		if posters != self.posters {
			self.posters = posters

			for (index, posterImageView) in self.posterImageViews.enumerated() {
				guard let poster = posters[safe: index] else {
					posterImageView.image = nil
					continue
				}

				posterImageView.backgroundColor = poster.backgroundColor.map { UIColor(hexString: $0) } ?? KThemePicker.tableViewCellSelectedBackgroundColor.colorValue
				posterImageView.setImage(with: poster.url ?? "", placeholder: .Placeholders.showPoster)
			}
		}

		self.setNeedsLayout()
	}

	/// Adds the posters and the number of posters that don't fit.
	private func configureViews() {
		self.isUserInteractionEnabled = false
		self.isAccessibilityElement = false

		for _ in 0 ..< Self.maximumPosterCount {
			let selectionBorderView = JournalSelectionBorderView()
			selectionBorderView.isHidden = true
			self.addSubview(selectionBorderView)
			self.selectionBorderViews.append(selectionBorderView)

			let posterImageView = PosterImageView()
			posterImageView.contentMode = .scaleAspectFill
			self.addSubview(posterImageView)
			self.posterImageViews.append(posterImageView)

			let posterBorderView = BorderView()
			self.addSubview(posterBorderView)
			self.posterBorderViews.append(posterBorderView)
		}

		self.remainingLabel.font = UIFont.preferredFont(forTextStyle: .caption1).bold
		self.remainingLabel.textColor = .white
		self.remainingLabel.textAlignment = .center
		self.remainingLabel.backgroundColor = UIColor.black.withAlphaComponent(0.7)
		self.remainingLabel.clipsToBounds = true
		self.remainingLabel.isHidden = true
		self.addSubview(self.remainingLabel)
	}
}

// MARK: - JournalSelectionBorderView
/// The ring around a poster of the selected day.
class JournalSelectionBorderView: BorderView {
	override var themeColorKey: KThemePicker {
		return .tintColor
	}

	override var lineWidth: CGFloat {
		return 2
	}
}
