//
//  ThemePreviewView.swift
//  Kurozora
//
//  Created by Khoren Katklian on 30/11/2026.
//  Copyright © 2026 Kurozora. All rights reserved.
//

import SwiftTheme
import UIKit

/// A small drawing of the app in a theme's colors.
final class ThemePreviewView: UIView {
	// MARK: - Properties
	/// The identifier of the previewed theme.
	private var themeIdentifier: String?

	/// The background color of the previewed theme.
	private var fillColor: UIColor = .white

	/// The cell color of the previewed theme.
	private var cellColor: UIColor = .systemGray5

	/// The tint color of the previewed theme.
	private var accentColor: UIColor = .systemOrange

	// MARK: - Initializers
	override init(frame: CGRect) {
		super.init(frame: frame)
		self.sharedInit()
	}

	required init?(coder: NSCoder) {
		super.init(coder: coder)
		self.sharedInit()
	}

	// MARK: - View
	override func draw(_ rect: CGRect) {
		let screen = self.bounds.insetBy(dx: 1, dy: 1)
		let screenPath = UIBezierPath(roundedRect: screen, cornerRadius: 11)
		self.fillColor.setFill()
		screenPath.fill()
		UIColor.separator.setStroke()
		screenPath.lineWidth = 1.5
		screenPath.stroke()

		let content = screen.insetBy(dx: 6, dy: 8)
		let blockHeights: [CGFloat] = [5, 24, 5]
		let blockWidths: [CGFloat] = [0.7, 1, 0.45]
		var originY = content.minY

		for (height, widthRatio) in zip(blockHeights, blockWidths) {
			self.cellColor.setFill()
			UIBezierPath(roundedRect: CGRect(x: content.minX, y: originY, width: content.width * widthRatio, height: height), cornerRadius: 2).fill()
			originY += height + 5
		}

		let dotSize: CGFloat = 8
		let dotSpacing = (content.width - dotSize * 4) / 3
		for index in 0..<4 {
			(index == 0 ? self.accentColor : self.cellColor).setFill()
			let originX = content.minX + CGFloat(index) * (dotSize + dotSpacing)
			UIBezierPath(roundedRect: CGRect(x: originX, y: originY, width: dotSize, height: dotSize), cornerRadius: 2).fill()
		}
		originY += dotSize + 5

		self.cellColor.setFill()
		UIBezierPath(roundedRect: CGRect(x: content.minX, y: originY, width: content.width, height: 16), cornerRadius: 3).fill()

		let tabY = content.maxY - 6
		for index in 0..<4 {
			(index == 0 ? self.accentColor : self.cellColor).setFill()
			let originX = content.minX + CGFloat(index) * (dotSize + dotSpacing) + 1
			UIBezierPath(ovalIn: CGRect(x: originX, y: tabY, width: 6, height: 6)).fill()
		}
	}

	// MARK: - Functions
	/// Shows the theme with the given identifier.
	///
	/// - Parameter themeIdentifier: The identifier of the theme.
	func configure(themeIdentifier: String) {
		self.themeIdentifier = themeIdentifier
		self.reloadColors()
	}

	/// Shows a theme with the given colors.
	///
	/// - Parameters:
	///    - backgroundColor: The background color of the theme.
	///    - cellColor: The cell color of the theme.
	///    - tintColor: The tint color of the theme.
	func configure(backgroundColor: UIColor, cellColor: UIColor, tintColor: UIColor) {
		self.themeIdentifier = nil
		self.fillColor = backgroundColor
		self.cellColor = cellColor
		self.accentColor = tintColor
		self.setNeedsDisplay()
	}

	/// Reads the colors of the previewed theme and redraws the view.
	@objc private func reloadColors() {
		guard let themeIdentifier = self.themeIdentifier else { return }

		let theme = KThemeStyle.themeDictionary(forThemeIdentifier: themeIdentifier)
		let global = theme?["Global"] as? [String: Any]
		let cell = theme?["TableViewCell"] as? [String: Any]

		self.fillColor = Self.color(from: global?["backgroundColor"]) ?? .white
		self.cellColor = Self.color(from: cell?["backgroundColor"]) ?? .systemGray5
		self.accentColor = Self.color(from: global?["tintColor"]) ?? .systemOrange
		self.setNeedsDisplay()
	}

	private func sharedInit() {
		self.isOpaque = false
		self.backgroundColor = .clear
		self.contentMode = .redraw

		NotificationCenter.default.addObserver(self, selector: #selector(self.reloadColors), name: .KSTrueBlackDidChange, object: nil)
	}

	/// Returns the color of the given hex value.
	///
	/// - Parameter value: The hex value from a theme file.
	///
	/// - Returns: the color of the hex value.
	private static func color(from value: Any?) -> UIColor? {
		guard let hex = value as? String else { return nil }
		return UIColor(rgba: hex)
	}
}
