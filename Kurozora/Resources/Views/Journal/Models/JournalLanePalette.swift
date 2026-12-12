//
//  JournalLanePalette.swift
//  Kurozora
//
//  Created by Khoren Katklian on 22/11/2026.
//  Copyright © 2026 Kurozora. All rights reserved.
//

import UIKit

/// The lane colors of the Journal graph and timeline for a theme.
struct JournalLanePalette {
	// MARK: - Properties
	/// The lane colors in assignment order.
	let colors: [UIColor]

	/// Whether lanes need an outline in the theme's text color.
	let needsOutline: Bool

	/// The palette of the current theme.
	static var current: JournalLanePalette {
		JournalLanePalette(
			background: KThemePicker.backgroundColor.colorValue,
			text: KThemePicker.textColor.colorValue,
			tint: KThemePicker.tintColor.colorValue
		)
	}

	/// The base lane colors.
	private static let baseColors: [String: UInt32] = [
		"blue": 0x3987E5,
		"orange": 0xD95926,
		"aqua": 0x199E70,
		"yellow": 0xC98500,
		"magenta": 0xD55181,
		"green": 0x0CA30C,
		"violet": 0x9085E9,
		"red": 0xE66767
	]

	/// The lane orders for each hue the tint can remove.
	private static let orders: [String: [String]] = [
		"none": ["blue", "orange", "aqua", "yellow", "magenta", "green", "violet"],
		"blue": ["orange", "aqua", "yellow", "magenta", "green", "violet", "red"],
		"orange": ["blue", "aqua", "yellow", "magenta", "green", "violet", "red"],
		"aqua": ["orange", "blue", "yellow", "magenta", "green", "violet", "red"],
		"yellow": ["orange", "aqua", "blue", "magenta", "green", "violet", "red"],
		"magenta": ["orange", "aqua", "yellow", "blue", "green", "violet", "red"],
		"green": ["blue", "orange", "aqua", "yellow", "magenta", "violet", "red"],
		"violet": ["orange", "aqua", "yellow", "magenta", "green", "blue", "red"],
		"red": ["blue", "orange", "aqua", "yellow", "magenta", "green", "violet"]
	]

	// MARK: - Initializers
	/// Creates the palette of a theme with the given colors.
	///
	/// - Parameters:
	///    - background: The theme's background color.
	///    - text: The theme's text color.
	///    - tint: The theme's tint color.
	init(background: UIColor, text: UIColor, tint: UIColor) {
		let backgroundComponents = OKLCH(color: background)
		let textComponents = OKLCH(color: text)
		let tintComponents = OKLCH(color: tint)
		let direction: Double = textComponents.lightness > backgroundComponents.lightness ? 1 : -1
		let backgroundLuminance = Self.relativeLuminance(of: background)
		var removedHue = "none"

		if tintComponents.chroma > 0.08 {
			let nearest = Self.baseColors.min { first, second in
				Self.hueDistance(OKLCH(hex: first.value).hue, tintComponents.hue) < Self.hueDistance(OKLCH(hex: second.value).hue, tintComponents.hue)
			}

			if let nearest, Self.hueDistance(OKLCH(hex: nearest.value).hue, tintComponents.hue) < 35 {
				removedHue = nearest.key
			}
		}

		var needsOutline = false
		self.colors = (Self.orders[removedHue] ?? []).compactMap { name in
			guard let hex = Self.baseColors[name] else { return nil }

			var components = OKLCH(hex: hex)
			var color = components.color

			while Self.contrast(Self.relativeLuminance(of: color), backgroundLuminance) < 3, components.lightness > 0.42, components.lightness < 0.8 {
				components.lightness += direction * 0.005
				color = components.color
			}

			if Self.contrast(Self.relativeLuminance(of: color), backgroundLuminance) < 3 {
				needsOutline = true
				return OKLCH(hex: hex).color
			}

			return color
		}
		self.needsOutline = needsOutline
	}

	// MARK: - Functions
	/// Returns the lane color at the given index.
	///
	/// - Parameter index: The index of the color.
	///
	/// - Returns: The lane color at the given index.
	func color(at index: Int) -> UIColor {
		guard !self.colors.isEmpty else { return KThemePicker.tintColor.colorValue }
		return self.colors[index % self.colors.count]
	}

	/// Returns the distance in degrees between two hues.
	private static func hueDistance(_ first: Double, _ second: Double) -> Double {
		let difference = abs(first - second).truncatingRemainder(dividingBy: 360)
		return difference > 180 ? 360 - difference : difference
	}

	/// Returns the relative luminance of a color.
	private static func relativeLuminance(of color: UIColor) -> Double {
		let (red, green, blue) = color.linearComponents
		return 0.2126 * red + 0.7152 * green + 0.0722 * blue
	}

	/// Returns the contrast ratio between two relative luminances.
	private static func contrast(_ first: Double, _ second: Double) -> Double {
		(max(first, second) + 0.05) / (min(first, second) + 0.05)
	}
}

// MARK: - OKLCH
extension JournalLanePalette {
	/// A color in the OKLCH color space.
	struct OKLCH {
		/// The perceived lightness, from 0 to 1.
		var lightness: Double

		/// The chroma.
		var chroma: Double

		/// The hue in degrees.
		var hue: Double

		/// Creates the OKLCH components of a hexadecimal sRGB color.
		init(hex: UInt32) {
			self.init(color: UIColor(red: CGFloat((hex >> 16) & 0xFF) / 255, green: CGFloat((hex >> 8) & 0xFF) / 255, blue: CGFloat(hex & 0xFF) / 255, alpha: 1))
		}

		/// Creates the OKLCH components of a color.
		init(color: UIColor) {
			let (red, green, blue) = color.linearComponents
			let long = cbrt(0.4122214708 * red + 0.5363325363 * green + 0.0514459929 * blue)
			let medium = cbrt(0.2119034982 * red + 0.6806995451 * green + 0.1073969566 * blue)
			let short = cbrt(0.0883024619 * red + 0.2817188376 * green + 0.6299787005 * blue)
			let labA = 1.9779984951 * long - 2.4285922050 * medium + 0.4505937099 * short
			let labB = 0.0259040371 * long + 0.7827717662 * medium - 0.8086757660 * short

			self.lightness = 0.2104542553 * long + 0.7936177850 * medium - 0.0040720468 * short
			self.chroma = hypot(labA, labB)
			self.hue = (atan2(labB, labA) * 180 / .pi + 360).truncatingRemainder(dividingBy: 360)
		}

		/// The closest sRGB color within the gamut.
		var color: UIColor {
			var chroma = self.chroma
			var linear = Self.linearComponents(lightness: self.lightness, chroma: chroma, hue: self.hue)

			while chroma > 0, !(linear.allSatisfy { $0 >= -0.0001 && $0 <= 1.0001 }) {
				chroma -= 0.002
				linear = Self.linearComponents(lightness: self.lightness, chroma: max(chroma, 0), hue: self.hue)
			}

			let encoded = linear.map { Self.gammaEncoded(min(1, max(0, $0))) }
			return UIColor(red: encoded[0], green: encoded[1], blue: encoded[2], alpha: 1)
		}

		/// Returns the linear sRGB components of the given OKLCH components.
		private static func linearComponents(lightness: Double, chroma: Double, hue: Double) -> [Double] {
			let labA = chroma * cos(hue * .pi / 180)
			let labB = chroma * sin(hue * .pi / 180)
			let long = pow(lightness + 0.3963377774 * labA + 0.2158037573 * labB, 3)
			let medium = pow(lightness - 0.1055613458 * labA - 0.0638541728 * labB, 3)
			let short = pow(lightness - 0.0894841775 * labA - 1.2914855480 * labB, 3)

			return [
				4.0767416621 * long - 3.3077115913 * medium + 0.2309699292 * short,
				-1.2684380046 * long + 2.6097574011 * medium - 0.3413193965 * short,
				-0.0041960863 * long - 0.7034186147 * medium + 1.7076147010 * short
			]
		}

		/// Returns the gamma-encoded value of a linear sRGB component.
		private static func gammaEncoded(_ value: Double) -> Double {
			value <= 0.0031308 ? value * 12.92 : 1.055 * pow(value, 1 / 2.4) - 0.055
		}
	}
}

// MARK: - UIColor
private extension UIColor {
	/// The linear sRGB components of the color.
	var linearComponents: (Double, Double, Double) {
		var red: CGFloat = 0
		var green: CGFloat = 0
		var blue: CGFloat = 0
		var alpha: CGFloat = 0
		self.getRed(&red, green: &green, blue: &blue, alpha: &alpha)

		let decode = { (value: CGFloat) -> Double in
			let value = Double(min(1, max(0, value)))
			return value <= 0.04045 ? value / 12.92 : pow((value + 0.055) / 1.055, 2.4)
		}

		return (decode(red), decode(green), decode(blue))
	}
}
