//
//  LibraryEmbed+UIKit.swift
//  Kurozora
//
//  Created by Khoren Katklian on 09/12/2026.
//  Copyright © 2026 Kurozora. All rights reserved.
//

import KurozoraKit
import SwiftTheme
import UIKit

extension LibraryEmbed {
	// MARK: - Properties
	/// The name of the message the preview page sends with its height.
	static let previewMessageName = "libraryEmbedPreview"

	/// The name of the embed in settings.
	var name: String {
		let attributes = self.attributes
		return [attributes.kind.localizedName, attributes.status.stringValue(for: attributes.kind)].joined(separator: " · ")
	}

	/// The host of the first website that can show the embed.
	var websiteSummary: String {
		guard
			let website = self.attributes.websites.first,
			let host = URL(string: website)?.host
		else {
			return L10n.noWebsites
		}

		return host
	}

	/// The name of the order the embed shows titles in.
	var sortDescription: String {
		let attributes = self.attributes

		switch attributes.sortType {
		case .none:
			return L10n.default
		default:
			return [attributes.sortType.stringValue, attributes.sortOption.stringValue].joined(separator: " · ")
		}
	}

	/// The link the preview pages load from.
	var previewBaseURL: URL? {
		return URL(string: self.attributes.embedURL)
	}

	/// The page that previews the embed.
	var embedPreviewHTML: String {
		let attributes = self.attributes
		let frame = """
		<iframe src="\(Self.htmlEscaped(attributes.embedURL))?v=\(attributes.version)" title="\(Self.htmlEscaped(attributes.libraryTitle))" style="width:100%;height:\(attributes.height)px;border:0;border-radius:12px;background:transparent;"></iframe>
		"""
		let automaticHeightScript = """
		addEventListener('message', (event) => {
			const height = event.data && event.data.kurozoraEmbedHeight
			const frame = preview.querySelector('iframe')

			if (!frame || event.source !== frame.contentWindow || !height) {
				return
			}

			frame.style.height = height + 'px'
		})
		"""

		return Self.previewHTML(content: frame, script: attributes.hasAutomaticHeight ? automaticHeightScript : "")
	}

	/// The page that previews the embed's image.
	var imagePreviewHTML: String {
		let attributes = self.attributes
		let image = """
		<img src="\(Self.htmlEscaped(attributes.imageURL))?v=\(attributes.version)" alt="\(Self.htmlEscaped(attributes.libraryTitle))">
		"""

		return Self.previewHTML(content: image, script: "")
	}

	/// The codes that show the embed's image, with the name of each format.
	var imageCodes: [(format: String, code: String)] {
		let attributes = self.attributes
		let imageURL = attributes.imageURL
		let libraryURL = attributes.libraryURL
		let title = attributes.libraryTitle

		return [
			(L10n.markdown, "[![\(title)](\(imageURL))](\(libraryURL))"),
			(L10n.html, "<a href=\"\(libraryURL)\"><img src=\"\(imageURL)\" alt=\"\(Self.htmlEscaped(title))\"></a>"),
			(L10n.bbCode, "[url=\(libraryURL)][img]\(imageURL)[/img][/url]")
		]
	}

	// MARK: - Functions
	/// Returns a page that shows the given content and sends its height.
	///
	/// - Parameters:
	///    - content: The markup of the content.
	///    - script: The script that runs after the content.
	///
	/// - Returns: The markup of the page.
	private static func previewHTML(content: String, script: String) -> String {
		return """
		<!DOCTYPE html>
		<html>
		<head>
		<meta name="viewport" content="width=device-width, initial-scale=1">
		<style>
		html, body { margin: 0; padding: 0; background: transparent; }
		iframe, img { display: block; }
		img { max-width: 100%; height: auto; }
		</style>
		</head>
		<body>
		<div id="preview">\(content)</div>
		<script>
		const preview = document.getElementById('preview')
		let postedHeight = 0

		new ResizeObserver(() => {
			const height = Math.ceil(preview.getBoundingClientRect().height)

			if (height === postedHeight) {
				return
			}

			postedHeight = height
			window.webkit.messageHandlers.\(Self.previewMessageName).postMessage(height)
		}).observe(preview)

		\(script)
		</script>
		</body>
		</html>
		"""
	}

	/// Returns the given text with its markup characters escaped.
	///
	/// - Parameter text: The text to escape.
	///
	/// - Returns: The escaped text.
	private static func htmlEscaped(_ text: String) -> String {
		return text
			.replacingOccurrences(of: "&", with: "&amp;")
			.replacingOccurrences(of: "<", with: "&lt;")
			.replacingOccurrences(of: ">", with: "&gt;")
			.replacingOccurrences(of: "\"", with: "&quot;")
			.replacingOccurrences(of: "'", with: "&#039;")
	}
}

// MARK: - Theme
extension LibraryEmbed.Theme {
	/// The identifier the app uses for the theme.
	var appThemeIdentifier: String {
		return KTheme.defaultCases.first { $0.stringValue.lowercased() == self.id }?.stringValue ?? self.id
	}

	/// The background color of the theme.
	var backgroundColor: UIColor {
		return UIColor(rgba: self.colors.background)
	}

	/// The cell color of the theme.
	var cellColor: UIColor {
		return UIColor(rgba: self.colors.cell)
	}

	/// The tint color of the theme.
	var tintColor: UIColor {
		return UIColor(rgba: self.colors.tint)
	}
}
