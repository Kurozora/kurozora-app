//
//  JournalLanesView.swift
//  Kurozora
//
//  Created by Khoren Katklian on 22/11/2026.
//  Copyright © 2026 Kurozora. All rights reserved.
//

import UIKit

/// The lanes of a Journal graph row.
class JournalLanesView: UIView {
	// MARK: - Properties
	/// The largest horizontal distance between lanes.
	static let maximumLaneSpacing: CGFloat = 16

	/// The distance between lanes below which the lines get thinner.
	private static let comfortableLaneSpacing: CGFloat = 6

	/// The horizontal inset of the first lane.
	static let laneInset: CGFloat = 10

	/// The horizontal distance between lanes.
	private var laneSpacing = JournalLanesView.maximumLaneSpacing

	/// The lanes passing through the row.
	private var segments: [JournalLaneSegment] = []

	/// The node of the row.
	private var node: JournalLaneNode?

	/// The palette the lanes are drawn with.
	private var palette = JournalLanePalette.current

	// MARK: - Initializers
	override init(frame: CGRect) {
		super.init(frame: frame)
		self.isOpaque = false
		self.contentMode = .redraw
	}

	required init?(coder: NSCoder) {
		super.init(coder: coder)
		self.isOpaque = false
		self.contentMode = .redraw
	}

	// MARK: - Functions
	/// Returns the width the given number of lanes needs.
	///
	/// - Parameters:
	///    - laneCount: The number of lanes.
	///    - laneSpacing: The horizontal distance between lanes.
	///
	/// - Returns: The width of the lanes.
	static func width(forLaneCount laneCount: Int, laneSpacing: CGFloat) -> CGFloat {
		self.laneInset * 2 + CGFloat(max(laneCount - 1, 0)) * laneSpacing
	}

	/// Returns the distance between lanes that fits the given number of lanes in the given width.
	///
	/// - Parameters:
	///    - laneCount: The number of lanes.
	///    - width: The width the lanes may take.
	///
	/// - Returns: The horizontal distance between lanes.
	static func laneSpacing(forLaneCount laneCount: Int, fitting width: CGFloat) -> CGFloat {
		guard laneCount > 1 else { return self.maximumLaneSpacing }

		let spacing = (width - self.laneInset * 2) / CGFloat(laneCount - 1)
		return min(self.maximumLaneSpacing, max(spacing, 1))
	}

	/// The scale of the lines and nodes for the current lane spacing.
	private var lineScale: CGFloat {
		max(0.3, min(1, self.laneSpacing / Self.comfortableLaneSpacing))
	}

	/// Configures the view with the given lanes.
	///
	/// - Parameters:
	///    - segments: The lanes passing through the row.
	///    - node: The node of the row.
	///    - palette: The palette the lanes are drawn with.
	///    - laneSpacing: The horizontal distance between lanes.
	func configure(segments: [JournalLaneSegment], node: JournalLaneNode?, palette: JournalLanePalette, laneSpacing: CGFloat) {
		self.segments = segments
		self.node = node
		self.palette = palette
		self.laneSpacing = laneSpacing
		self.setNeedsDisplay()
	}

	override func draw(_ rect: CGRect) {
		let centerY = self.bounds.midY
		let outlineColor = KThemePicker.textColor.colorValue

		for segment in self.segments {
			let x = Self.laneInset + CGFloat(segment.lane) * self.laneSpacing
			let color = self.palette.color(at: segment.colorIndex)

			if let style = segment.top {
				self.drawLine(from: CGPoint(x: x, y: 0), to: CGPoint(x: x, y: centerY), style: style, color: color, outlineColor: outlineColor)
			}

			if let style = segment.bottom {
				self.drawLine(from: CGPoint(x: x, y: centerY), to: CGPoint(x: x, y: self.bounds.maxY), style: style, color: color, outlineColor: outlineColor)
			}
		}

		guard let node = self.node else { return }

		let center = CGPoint(x: Self.laneInset + CGFloat(node.lane) * self.laneSpacing, y: centerY)
		let color = self.palette.color(at: node.colorIndex)
		let backgroundColor = KThemePicker.backgroundColor.colorValue
		let ringColor = self.palette.needsOutline ? outlineColor : backgroundColor
		let scale = max(0.3, min(1, self.laneSpacing / 12))

		if self.palette.needsOutline {
			outlineColor.setFill()
			self.circle(center: center, radius: (node.kind == .completed ? 9.5 : 7) * scale).fill()
		}

		switch node.kind {
		case .watched:
			let path = self.circle(center: center, radius: 5 * scale)
			color.setFill()
			path.fill()
			ringColor.setStroke()
			path.lineWidth = 2
			path.stroke()
		case .started:
			let path = self.circle(center: center, radius: 5.5 * scale)
			backgroundColor.setFill()
			path.fill()
			color.setStroke()
			path.lineWidth = 2.5
			path.stroke()
		case .completed:
			let outerPath = self.circle(center: center, radius: 8 * scale)
			backgroundColor.setFill()
			outerPath.fill()
			color.setStroke()
			outerPath.lineWidth = 2
			outerPath.stroke()
			color.setFill()
			self.circle(center: center, radius: 4.5 * scale).fill()
		case .rewatch:
			let path = self.circle(center: center, radius: 5 * scale)
			backgroundColor.setFill()
			path.fill()
			color.setStroke()
			path.lineWidth = 2
			path.setLineDash([2, 2], count: 2, phase: 0)
			path.stroke()
		}
	}

	/// Draws a lane segment between two points.
	private func drawLine(from start: CGPoint, to end: CGPoint, style: JournalLaneSegment.Style, color: UIColor, outlineColor: UIColor) {
		let width: CGFloat = (style == .solid ? 2.5 : 2) * self.lineScale
		let path = UIBezierPath()
		path.move(to: start)
		path.addLine(to: end)

		if style == .dashed {
			path.setLineDash([3, 4], count: 2, phase: 0)
		}

		if self.palette.needsOutline {
			outlineColor.setStroke()
			path.lineWidth = width + 2 * self.lineScale
			path.stroke()
		}

		color.setStroke()
		path.lineWidth = width
		path.stroke()
	}

	/// Returns a circle with the given center and radius.
	private func circle(center: CGPoint, radius: CGFloat) -> UIBezierPath {
		UIBezierPath(arcCenter: center, radius: radius, startAngle: 0, endAngle: .pi * 2, clockwise: true)
	}
}
