//
//  LibraryEmbedThemeView.swift
//  Kurozora
//
//  Created by Khoren Katklian on 09/12/2026.
//  Copyright © 2026 Kurozora. All rights reserved.
//

import UIKit

/// A view that shows the theme of a library embed's appearance slot.
final class LibraryEmbedThemeView: UIView {
	// MARK: - Views
	/// The drawing of the theme.
	private let previewView: ThemePreviewView = {
		let previewView = ThemePreviewView()
		previewView.translatesAutoresizingMaskIntoConstraints = false
		return previewView
	}()

	/// The button that shows the name of the theme.
	private let themeButton: UIButton = {
		var configuration = UIButton.Configuration.plain()
		configuration.contentInsets = NSDirectionalEdgeInsets(top: 2, leading: 2, bottom: 2, trailing: 2)
		configuration.titleLineBreakMode = .byTruncatingTail
		configuration.titleTextAttributesTransformer = UIConfigurationTextAttributesTransformer { attributes in
			var attributes = attributes
			attributes.font = UIFont.systemFont(ofSize: UIFont.preferredFont(forTextStyle: .subheadline).pointSize, weight: .semibold)
			return attributes
		}

		let button = UIButton(configuration: configuration)
		button.translatesAutoresizingMaskIntoConstraints = false
		button.theme_tintColor = KThemePicker.tintColor.rawValue
		return button
	}()

	/// The label that names the appearance slot.
	private let slotLabel: KSecondaryLabel = {
		let label = KSecondaryLabel()
		label.translatesAutoresizingMaskIntoConstraints = false
		label.textAlignment = .center
		label.font = UIFont.preferredFont(forTextStyle: .caption1)
		return label
	}()

	// MARK: - Properties
	/// The action performed when the theme name is tapped.
	var didTapTheme: (() -> Void)?

	// MARK: - Initializers
	override init(frame: CGRect) {
		super.init(frame: frame)
		self.sharedInit()
	}

	required init?(coder: NSCoder) {
		super.init(coder: coder)
		self.sharedInit()
	}

	// MARK: - Functions
	/// Shows the given theme for the given appearance slot.
	///
	/// - Parameters:
	///    - themeName: The name of the theme.
	///    - backgroundColor: The background color of the theme.
	///    - cellColor: The cell color of the theme.
	///    - tintColor: The tint color of the theme.
	///    - slotTitle: The name of the appearance slot.
	///    - isEnabled: Whether the theme is in use and can be changed.
	func configure(themeName: String, backgroundColor: UIColor, cellColor: UIColor, tintColor: UIColor, slotTitle: String, isEnabled: Bool) {
		self.previewView.configure(backgroundColor: backgroundColor, cellColor: cellColor, tintColor: tintColor)
		self.themeButton.configuration?.title = themeName
		self.themeButton.isEnabled = isEnabled
		self.slotLabel.text = slotTitle
		self.alpha = isEnabled ? 1.0 : 0.5
	}

	private func sharedInit() {
		self.themeButton.addTarget(self, action: #selector(self.themeTapped), for: .touchUpInside)

		self.addSubview(self.previewView)
		self.addSubview(self.themeButton)
		self.addSubview(self.slotLabel)

		NSLayoutConstraint.activate([
			self.widthAnchor.constraint(equalToConstant: 100),

			self.previewView.topAnchor.constraint(equalTo: self.topAnchor),
			self.previewView.centerXAnchor.constraint(equalTo: self.centerXAnchor),
			self.previewView.widthAnchor.constraint(equalToConstant: 62),
			self.previewView.heightAnchor.constraint(equalToConstant: 120),

			self.themeButton.topAnchor.constraint(equalTo: self.previewView.bottomAnchor, constant: 6),
			self.themeButton.leadingAnchor.constraint(greaterThanOrEqualTo: self.leadingAnchor),
			self.trailingAnchor.constraint(greaterThanOrEqualTo: self.themeButton.trailingAnchor),
			self.themeButton.centerXAnchor.constraint(equalTo: self.centerXAnchor),

			self.slotLabel.topAnchor.constraint(equalTo: self.themeButton.bottomAnchor),
			self.slotLabel.leadingAnchor.constraint(equalTo: self.leadingAnchor),
			self.slotLabel.trailingAnchor.constraint(equalTo: self.trailingAnchor),
			self.slotLabel.bottomAnchor.constraint(equalTo: self.bottomAnchor)
		])
	}

	@objc private func themeTapped() {
		self.didTapTheme?()
	}
}
