//
//  JournalTimelineChartView.swift
//  Kurozora
//
//  Created by Khoren Katklian on 22/11/2026.
//  Copyright © 2026 Kurozora. All rights reserved.
//

import UIKit

/// The marks of a row of the Journal timeline.
class JournalTimelineChartView: UIView {
	// MARK: - Properties
	/// The length of a dash and a gap of the line marking today.
	private static let todayDashPattern: [NSNumber] = [2, 3]

	/// The marks of the row.
	private var marks: Marks?

	/// The days mapped to horizontal positions.
	private var scale: JournalTimelineScale?

	/// The palette the marks are drawn with.
	private var palette = JournalLanePalette.current

	/// The size the layers were built for.
	private var layerSize: CGSize = .zero

	/// The line marking today.
	private var todayLayer: CAShapeLayer?

	/// The offset of the dashes of the line marking today.
	var todayDashPhase: CGFloat = 0 {
		didSet {
			self.todayLayer?.lineDashPhase = self.todayDashPhase
		}
	}

	/// The calendar that defines days and months.
	private let calendar = Calendar.current

	/// The horizontal span of the row's marks.
	var horizontalExtent: ClosedRange<CGFloat>? {
		guard let scale = self.scale, let marks = self.marks else { return nil }

		switch marks {
		case .series(let row):
			let startX = scale.xPosition(for: row.series.startDate)
			let endX = row.series.endDate.map { scale.xPosition(for: $0) } ?? scale.xPosition(for: Date())
			let markXs = (row.watchDates + row.rewatchDates).map { scale.xPosition(for: $0) }
			return min(startX, markXs.min() ?? startX) ... max(endX, markXs.max() ?? endX)
		case .viewing(let viewing):
			let x = scale.xPosition(for: viewing.date)
			return x ... x
		}
	}

	// MARK: - Functions
	/// Configures the chart with the given marks.
	///
	/// - Parameters:
	///    - marks: The marks of the row.
	///    - scale: The days mapped to horizontal positions.
	///    - palette: The palette the marks are drawn with.
	func configure(marks: Marks, scale: JournalTimelineScale, palette: JournalLanePalette) {
		self.marks = marks
		self.scale = scale
		self.palette = palette
		self.rebuildLayers()
	}

	override func layoutSubviews() {
		super.layoutSubviews()

		if self.layerSize != self.bounds.size {
			self.rebuildLayers()
		}
	}

	/// Replaces the chart's layers with ones drawing the current marks.
	private func rebuildLayers() {
		self.layer.sublayers?.forEach { $0.removeFromSuperlayer() }
		self.todayLayer = nil
		self.layerSize = self.bounds.size

		guard let scale = self.scale, let marks = self.marks, self.bounds.width > 0, self.bounds.height > 0 else { return }

		let textColor = KThemePicker.textColor.colorValue
		let backgroundColor = KThemePicker.backgroundColor.colorValue
		let y = self.bounds.midY

		// Months
		let gridlinesPath = UIBezierPath()
		var month = self.calendar.date(from: self.calendar.dateComponents([.year, .month], from: scale.rangeStart)) ?? scale.rangeStart

		while month <= scale.rangeEnd {
			if month >= scale.rangeStart {
				let x = scale.xPosition(for: month) - scale.dayWidth / 2
				gridlinesPath.move(to: CGPoint(x: x, y: 0))
				gridlinesPath.addLine(to: CGPoint(x: x, y: self.bounds.maxY))
			}

			month = self.calendar.date(byAdding: .month, value: 1, to: month) ?? scale.rangeEnd.addingTimeInterval(1)
		}

		self.addShapeLayer(path: gridlinesPath, strokeColor: KThemePicker.separatorColorLight.colorValue, lineWidth: 1)

		// Today
		let todayX = scale.xPosition(for: Date())
		let todayPath = UIBezierPath()
		todayPath.move(to: CGPoint(x: todayX, y: 0))
		todayPath.addLine(to: CGPoint(x: todayX, y: self.bounds.maxY))
		let todayLayer = self.addShapeLayer(path: todayPath, strokeColor: textColor, lineWidth: 1, lineDashPattern: Self.todayDashPattern)
		todayLayer.lineDashPhase = self.todayDashPhase
		self.todayLayer = todayLayer

		switch marks {
		case .series(let row):
			let color = self.palette.color(at: row.series.colorIndex)
			let startX = scale.xPosition(for: row.series.startDate)
			let endX = row.series.endDate.map { scale.xPosition(for: $0) } ?? todayX

			if endX - startX < 1 {
				self.addDots(at: [CGPoint(x: startX, y: y)], radius: 6, fillColor: color, strokeColor: nil)
			} else {
				let barPath = UIBezierPath()
				barPath.move(to: CGPoint(x: startX, y: y))
				barPath.addLine(to: CGPoint(x: endX, y: y))
				self.addLaneLayer(path: barPath, color: color, lineWidth: 6, lineDashPattern: nil)
			}

			if let lastRewatchDate = row.rewatchDates.max(), row.series.endDate != nil {
				let tailPath = UIBezierPath()
				tailPath.move(to: CGPoint(x: endX, y: y))
				tailPath.addLine(to: CGPoint(x: scale.xPosition(for: lastRewatchDate), y: y))
				self.addLaneLayer(path: tailPath, color: color, lineWidth: 2, lineDashPattern: [3, 4])
			}

			self.addDots(at: row.watchDates.map { CGPoint(x: scale.xPosition(for: $0), y: y) }, radius: 4.5, fillColor: textColor, strokeColor: color)
			self.addDots(at: row.rewatchDates.map { CGPoint(x: scale.xPosition(for: $0), y: y) }, radius: 5, fillColor: backgroundColor, strokeColor: color)
			self.addCaption(self.summary(of: row.series), atX: startX, centerY: y)
		case .viewing(let viewing):
			let color = self.palette.color(at: viewing.colorIndex)
			let x = scale.xPosition(for: viewing.date)

			if viewing.isRewatch {
				self.addDots(at: [CGPoint(x: x, y: y)], radius: 5, fillColor: backgroundColor, strokeColor: color)
			} else {
				self.addDots(at: [CGPoint(x: x, y: y)], radius: 4.5, fillColor: textColor, strokeColor: color)
			}

			self.addCaption(viewing.caption, atX: x, centerY: y)
		}
	}

	/// Returns the start and end dates and the number of episodes of the given anime.
	private func summary(of series: JournalSeries) -> String {
		let format = Date.FormatStyle.dateTime.month(.abbreviated).day().year()
		var dateString = series.startDate.formatted(format)

		if let endDate = series.endDate, !self.calendar.isDate(endDate, inSameDayAs: series.startDate) {
			dateString += " \u{2013} " + endDate.formatted(format)
		}

		return "\(dateString) · \(L10n.episodeCount(series.firstWatchEpisodeCount))"
	}

	/// Adds the given caption above the marks inside the chart.
	private func addCaption(_ caption: String, atX x: CGFloat, centerY: CGFloat) {
		let font = UIFont.preferredFont(forTextStyle: .caption2)
		let width = ceil((caption as NSString).size(withAttributes: [.font: font]).width) + 1
		self.addTextLayer(caption, font: font, color: KThemePicker.subTextColor.colorValue, origin: CGPoint(x: max(min(x, self.bounds.width - width), 0), y: centerY - 24))
	}

	/// Adds a stroked path layer.
	@discardableResult
	private func addShapeLayer(path: UIBezierPath, strokeColor: UIColor, lineWidth: CGFloat, lineDashPattern: [NSNumber]? = nil) -> CAShapeLayer {
		let shapeLayer = CAShapeLayer()
		shapeLayer.path = path.cgPath
		shapeLayer.fillColor = nil
		shapeLayer.strokeColor = strokeColor.cgColor
		shapeLayer.lineWidth = lineWidth
		shapeLayer.lineCap = .round
		shapeLayer.lineJoin = .round
		shapeLayer.lineDashPattern = lineDashPattern
		self.layer.addSublayer(shapeLayer)
		return shapeLayer
	}

	/// Adds a lane path layer with the palette's outline.
	private func addLaneLayer(path: UIBezierPath, color: UIColor, lineWidth: CGFloat, lineDashPattern: [NSNumber]?) {
		if self.palette.needsOutline {
			self.addShapeLayer(path: path, strokeColor: KThemePicker.textColor.colorValue, lineWidth: lineWidth + 2, lineDashPattern: lineDashPattern)
		}

		self.addShapeLayer(path: path, strokeColor: color, lineWidth: lineWidth, lineDashPattern: lineDashPattern)
	}

	/// Adds a layer of circles at the given centers.
	private func addDots(at centers: [CGPoint], radius: CGFloat, fillColor: UIColor, strokeColor: UIColor?) {
		guard !centers.isEmpty else { return }

		let path = UIBezierPath()
		for center in centers {
			path.move(to: CGPoint(x: center.x + radius, y: center.y))
			path.addArc(withCenter: center, radius: radius, startAngle: 0, endAngle: .pi * 2, clockwise: true)
		}

		if self.palette.needsOutline {
			let outlineLayer = CAShapeLayer()
			outlineLayer.path = path.cgPath
			outlineLayer.fillColor = nil
			outlineLayer.strokeColor = KThemePicker.textColor.colorValue.cgColor
			outlineLayer.lineWidth = (strokeColor == nil ? 0 : 2) + 3
			self.layer.addSublayer(outlineLayer)
		}

		let dotsLayer = CAShapeLayer()
		dotsLayer.path = path.cgPath
		dotsLayer.fillColor = fillColor.cgColor
		dotsLayer.strokeColor = strokeColor?.cgColor
		dotsLayer.lineWidth = strokeColor == nil ? 0 : 2
		self.layer.addSublayer(dotsLayer)
	}

	/// Adds a text layer at the given origin.
	private func addTextLayer(_ string: String, font: UIFont, color: UIColor, origin: CGPoint) {
		let size = (string as NSString).size(withAttributes: [.font: font])
		let textLayer = CATextLayer()
		textLayer.string = NSAttributedString(string: string, attributes: [.font: font, .foregroundColor: color])
		textLayer.frame = CGRect(origin: origin, size: CGSize(width: ceil(size.width) + 1, height: ceil(size.height)))
		textLayer.contentsScale = self.traitCollection.displayScale
		self.layer.addSublayer(textLayer)
	}
}

// MARK: - Marks
extension JournalTimelineChartView {
	/// The marks drawn in a row of the timeline.
	enum Marks {
		/// The span and sessions of an anime.
		case series(JournalTimelineRow)

		/// A viewing of an episode.
		case viewing(Viewing)
	}

	/// A viewing of an episode drawn in the timeline.
	struct Viewing {
		/// The moment the episode was watched.
		let date: Date

		/// Whether the viewing is a rewatch after the anime was finished.
		let isRewatch: Bool

		/// The index of the anime's color.
		let colorIndex: Int

		/// The text shown above the viewing.
		let caption: String
	}
}
