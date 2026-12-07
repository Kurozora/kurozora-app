//
//  LibraryEmbedPreviewCell.swift
//  Kurozora
//
//  Created by Khoren Katklian on 09/12/2026.
//  Copyright © 2026 Kurozora. All rights reserved.
//

import KurozoraKit
import UIKit
import WebKit

/// The delegate of a library embed preview cell.
protocol LibraryEmbedPreviewCellDelegate: AnyObject {
	/// Tells the delegate that the height of the preview changed.
	///
	/// - Parameter cell: The cell whose preview changed height.
	func libraryEmbedPreviewCellDidChangeHeight(_ cell: LibraryEmbedPreviewCell)
}

/// A cell that previews a library embed or its image.
final class LibraryEmbedPreviewCell: KTableViewCell {
	// MARK: - Views
	/// The web view that shows the preview.
	private let webView: WKWebView = {
		let unselectableScript = WKUserScript(
			source: """
			const style = document.createElement('style')
			style.textContent = '* { -webkit-user-select: none !important; -webkit-user-drag: none !important; -webkit-touch-callout: none !important; -webkit-tap-highlight-color: transparent !important; }'
			document.documentElement.appendChild(style)
			""",
			injectionTime: .atDocumentEnd,
			forMainFrameOnly: false
		)
		let configuration = WKWebViewConfiguration()
		configuration.userContentController.addUserScript(unselectableScript)

		let webView = WKWebView(frame: .zero, configuration: configuration)
		webView.translatesAutoresizingMaskIntoConstraints = false
		webView.isOpaque = false
		webView.backgroundColor = .clear
		webView.allowsLinkPreview = false
		webView.scrollView.backgroundColor = .clear
		webView.scrollView.isScrollEnabled = false
		return webView
	}()

	// MARK: - Properties
	override var isSkeletonEnabled: Bool {
		return false
	}

	/// The object that's notified of the preview's height.
	weak var delegate: LibraryEmbedPreviewCellDelegate?

	/// The height of the preview.
	private var heightConstraint: NSLayoutConstraint?

	/// The markup the web view shows.
	private var html: String?

	// MARK: - Functions
	override func sharedInit() {
		super.sharedInit()

		self.selectionStyle = .none

		self.webView.navigationDelegate = self
		self.webView.uiDelegate = self
		self.webView.configuration.userContentController.add(WeakScriptMessageHandler(handler: self), name: LibraryEmbed.previewMessageName)
		self.contentView.addSubview(self.webView)

		let heightConstraint = self.webView.heightAnchor.constraint(equalToConstant: 0)
		heightConstraint.priority = .required - 1
		self.heightConstraint = heightConstraint

		NSLayoutConstraint.activate([
			heightConstraint,
			self.webView.topAnchor.constraint(equalTo: self.contentView.topAnchor, constant: 12),
			self.webView.bottomAnchor.constraint(equalTo: self.contentView.bottomAnchor, constant: -12),
			self.webView.leadingAnchor.constraint(equalTo: self.contentView.layoutMarginsGuide.leadingAnchor),
			self.webView.trailingAnchor.constraint(equalTo: self.contentView.layoutMarginsGuide.trailingAnchor)
		])
	}

	/// Shows the given preview page.
	///
	/// - Parameters:
	///    - html: The markup of the preview page.
	///    - baseURL: The link the preview page loads from.
	///    - initialHeight: The height of the preview until the page reports its own.
	func configure(html: String, baseURL: URL?, initialHeight: CGFloat) {
		guard html != self.html else { return }

		if self.html == nil {
			self.heightConstraint?.constant = initialHeight
		}

		self.html = html
		self.webView.loadHTMLString(html, baseURL: baseURL)
	}
}

// MARK: - WKScriptMessageHandler
extension LibraryEmbedPreviewCell: WKScriptMessageHandler {
	func userContentController(_ userContentController: WKUserContentController, didReceive message: WKScriptMessage) {
		guard
			let height = message.body as? NSNumber,
			let heightConstraint = self.heightConstraint,
			heightConstraint.constant != CGFloat(height.doubleValue)
		else { return }

		heightConstraint.constant = CGFloat(height.doubleValue)
		self.delegate?.libraryEmbedPreviewCellDidChangeHeight(self)
	}
}

// MARK: - WKNavigationDelegate
extension LibraryEmbedPreviewCell: WKNavigationDelegate {
	func webView(_ webView: WKWebView, decidePolicyFor navigationAction: WKNavigationAction) async -> WKNavigationActionPolicy {
		return navigationAction.navigationType == .linkActivated ? .cancel : .allow
	}
}

// MARK: - WKUIDelegate
extension LibraryEmbedPreviewCell: WKUIDelegate {
	func webView(_ webView: WKWebView, createWebViewWith configuration: WKWebViewConfiguration, for navigationAction: WKNavigationAction, windowFeatures: WKWindowFeatures) -> WKWebView? {
		return nil
	}
}
