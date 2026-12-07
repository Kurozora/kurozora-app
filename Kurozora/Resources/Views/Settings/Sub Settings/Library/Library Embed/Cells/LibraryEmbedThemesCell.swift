//
//  LibraryEmbedThemesCell.swift
//  Kurozora
//
//  Created by Khoren Katklian on 09/12/2026.
//  Copyright © 2026 Kurozora. All rights reserved.
//

import KurozoraKit
import UIKit

/// A cell that shows the light and dark themes of a library embed.
final class LibraryEmbedThemesCell: KTableViewCell {
	// MARK: - Views
	/// The view that shows the light theme.
	private let lightThemeView: LibraryEmbedThemeView = {
		let themeView = LibraryEmbedThemeView()
		themeView.translatesAutoresizingMaskIntoConstraints = false
		return themeView
	}()

	/// The view that shows the dark theme.
	private let darkThemeView: LibraryEmbedThemeView = {
		let themeView = LibraryEmbedThemeView()
		themeView.translatesAutoresizingMaskIntoConstraints = false
		return themeView
	}()

	// MARK: - Properties
	override var isSkeletonEnabled: Bool {
		return false
	}

	/// The action performed when the theme name of an appearance is tapped.
	var didTapTheme: ((LibraryEmbedAppearance) -> Void)?

	// MARK: - Functions
	override func sharedInit() {
		super.sharedInit()

		self.selectionStyle = .none

		self.lightThemeView.didTapTheme = { [weak self] in
			self?.didTapTheme?(.light)
		}
		self.darkThemeView.didTapTheme = { [weak self] in
			self?.didTapTheme?(.dark)
		}

		let stackView = UIStackView(arrangedSubviews: [self.lightThemeView, self.darkThemeView])
		stackView.translatesAutoresizingMaskIntoConstraints = false
		stackView.axis = .horizontal
		stackView.alignment = .top
		stackView.spacing = 16
		self.contentView.addSubview(stackView)

		NSLayoutConstraint.activate([
			stackView.topAnchor.constraint(equalTo: self.contentView.topAnchor, constant: 16),
			stackView.bottomAnchor.constraint(equalTo: self.contentView.bottomAnchor, constant: -16),
			stackView.centerXAnchor.constraint(equalTo: self.contentView.centerXAnchor)
		])
	}

	/// Shows the given light and dark themes.
	///
	/// - Parameters:
	///    - lightTheme: The theme in light appearance.
	///    - darkTheme: The theme in dark appearance.
	///    - isEnabled: Whether the themes are in use and can be changed.
	func configure(lightTheme: LibraryEmbed.Theme, darkTheme: LibraryEmbed.Theme, isEnabled: Bool) {
		self.lightThemeView.configure(themeName: lightTheme.name, backgroundColor: lightTheme.backgroundColor, cellColor: lightTheme.cellColor, tintColor: lightTheme.tintColor, slotTitle: L10n.light, isEnabled: isEnabled)
		self.darkThemeView.configure(themeName: darkTheme.name, backgroundColor: darkTheme.backgroundColor, cellColor: darkTheme.cellColor, tintColor: darkTheme.tintColor, slotTitle: L10n.dark, isEnabled: isEnabled)
	}
}
