//
//  JournalTimelineAxisView.swift
//  Kurozora
//
//  Created by Khoren Katklian on 23/11/2026.
//  Copyright © 2026 Kurozora. All rights reserved.
//

import UIKit

/// The month axis of the Journal timeline kept below the navigation bar.
class JournalTimelineAxisView: UIView {
	// MARK: - Properties
	/// The height of the axis.
	static let height: CGFloat = 28

	/// The font of the month labels.
	private static let monthFont = UIFont.preferredFont(forTextStyle: .caption2).semibold

	/// The width over which the timeline fades out at its edges.
	static let fadeWidth: CGFloat = 24

	/// The calendar that defines months.
	private let calendar = Calendar.current

	// MARK: - Views
	/// The year at the leading edge of the visible timeline.
	private let yearLabel = UILabel()

	/// The visible part of the timeline the month labels are clipped to.
	private let timelineView = UIView()

	/// The mask fading the months out at the year and at the trailing edge.
	private let timelineMaskLayer = CAGradientLayer()

	/// The label of today.
	private let todayLabel = UILabel()

	/// The labels of the months.
	private var monthLabels: [UILabel] = []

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
	/// Labels the months of the visible part of the timeline.
	///
	/// - Parameters:
	///    - scale: The days of the timeline mapped to horizontal positions.
	///    - timelineFrame: The frame of the visible timeline in the axis's coordinates.
	///    - contentOffset: The horizontal scroll position of the timeline.
	///    - yearFrame: The frame of the year in the axis's coordinates.
	func update(scale: JournalTimelineScale, timelineFrame: CGRect, contentOffset: CGFloat, yearFrame: CGRect) {
		let height = self.bounds.height
		let textColor = KThemePicker.textColor.colorValue
		let subTextColor = KThemePicker.subTextColor.colorValue

		self.yearLabel.isHidden = false
		self.yearLabel.textColor = textColor
		self.yearLabel.text = scale.date(atX: max(contentOffset, 0)).formatted(.dateTime.year())
		self.yearLabel.frame = CGRect(x: yearFrame.minX, y: 0, width: yearFrame.width, height: height)

		let yearTextWidth = ceil(self.yearLabel.intrinsicContentSize.width)
		let timelineMinX = min(yearFrame.midX + yearTextWidth / 2 + 4, timelineFrame.minX)
		let visibleWidth = timelineFrame.maxX - timelineMinX
		let originX = timelineFrame.minX - timelineMinX

		self.timelineView.isHidden = false
		self.timelineView.frame = CGRect(x: timelineMinX, y: 0, width: visibleWidth, height: height)

		CATransaction.begin()
		CATransaction.setDisableActions(true)
		self.timelineMaskLayer.frame = self.timelineView.bounds
		self.timelineMaskLayer.locations = [
			0,
			NSNumber(value: Double(min(Self.fadeWidth / max(visibleWidth, 1), 0.5))),
			NSNumber(value: Double(max(1 - Self.fadeWidth / max(visibleWidth, 1), 0.5))),
			1
		]
		CATransaction.commit()

		let todayX = scale.xPosition(for: Date()) - contentOffset + originX
		let todaySize = self.todayLabel.intrinsicContentSize
		let todayFrame = CGRect(x: todayX - todaySize.width - 4, y: (height - todaySize.height) / 2, width: todaySize.width, height: todaySize.height)
		self.todayLabel.textColor = textColor
		self.todayLabel.frame = todayFrame
		self.todayLabel.isHidden = todayFrame.maxX < 0 || todayFrame.minX > visibleWidth

		let rangeStart = scale.rangeStart
		let dayWidth = scale.dayWidth
		let firstDate = scale.date(atX: contentOffset - originX)
		let lastDate = scale.date(atX: contentOffset - originX + visibleWidth)
		var month = self.calendar.date(byAdding: .month, value: -1, to: self.startOfMonth(for: firstDate)) ?? firstDate
		var labelEnd: CGFloat = -.greatestFiniteMagnitude
		var labelCount = 0

		while month <= lastDate {
			defer {
				month = self.calendar.date(byAdding: .month, value: 1, to: month) ?? lastDate.addingTimeInterval(1)
			}
			guard month >= rangeStart else { continue }

			let isJanuary = self.calendar.component(.month, from: month) == 1
			let text = isJanuary ? month.formatted(.dateTime.month(.abbreviated).year()) : month.formatted(.dateTime.month(.abbreviated))
			let size = (text as NSString).size(withAttributes: [.font: Self.monthFont])
			let labelFrame = CGRect(x: scale.xPosition(for: month) - dayWidth / 2 - contentOffset + originX + 4, y: (height - size.height) / 2, width: ceil(size.width), height: ceil(size.height))
			let overlapsToday = !self.todayLabel.isHidden && labelFrame.insetBy(dx: -8, dy: 0).intersects(todayFrame)

			guard labelFrame.maxX > 0, labelFrame.minX < visibleWidth, labelFrame.minX > labelEnd + 8, !overlapsToday else { continue }

			let label = self.monthLabel(at: labelCount)
			label.text = text
			label.textColor = isJanuary ? textColor : subTextColor
			label.frame = labelFrame
			label.isHidden = false
			labelEnd = labelFrame.maxX
			labelCount += 1
		}

		self.monthLabels.dropFirst(labelCount).forEach { $0.isHidden = true }
	}

	/// Hides the labels while no timeline is visible.
	func hideLabels() {
		self.yearLabel.isHidden = true
		self.timelineView.isHidden = true
	}

	/// Returns the reusable month label at the given index.
	private func monthLabel(at index: Int) -> UILabel {
		if let label = self.monthLabels[safe: index] {
			return label
		}

		let label = UILabel()
		label.font = Self.monthFont
		self.timelineView.addSubview(label)
		self.monthLabels.append(label)
		return label
	}

	/// Returns the first day of the month of the given date.
	private func startOfMonth(for date: Date) -> Date {
		self.calendar.date(from: self.calendar.dateComponents([.year, .month], from: date)) ?? date
	}

	/// Lays out the year beside the clipped timeline.
	private func configureViews() {
		self.isUserInteractionEnabled = false
		self.isAccessibilityElement = false

		if #unavailable(iOS 26.0) {
			self.theme_backgroundColor = KThemePicker.backgroundColor.rawValue
		}

		self.yearLabel.font = UIFont.preferredFont(forTextStyle: .caption1).bold
		self.yearLabel.textAlignment = .center
		self.addSubview(self.yearLabel)

		self.todayLabel.font = Self.monthFont
		self.todayLabel.text = L10n.today

		self.timelineMaskLayer.colors = [UIColor.clear.cgColor, UIColor.black.cgColor, UIColor.black.cgColor, UIColor.clear.cgColor]
		self.timelineMaskLayer.startPoint = CGPoint(x: 0, y: 0.5)
		self.timelineMaskLayer.endPoint = CGPoint(x: 1, y: 0.5)

		self.timelineView.clipsToBounds = true
		self.timelineView.layer.mask = self.timelineMaskLayer
		self.timelineView.addSubview(self.todayLabel)
		self.addSubview(self.timelineView)
	}
}
