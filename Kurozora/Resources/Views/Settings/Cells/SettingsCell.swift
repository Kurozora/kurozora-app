//
//  SettingsCell.swift
//  Kurozora
//
//  Created by Khoren Katklian on 08/06/2019.
//  Copyright © 2019 Kurozora. All rights reserved.
//

import Kingfisher
import KurozoraKit
import SwiftTheme
import UIKit

class SettingsCell: KTableViewCell {
	// MARK: - IBOutlets
	@IBOutlet weak var iconImageViewContainer: UIView?
	@IBOutlet weak var iconImageView: IconImageView?
	@IBOutlet weak var primaryLabel: KLabel?
	@IBOutlet weak var secondaryLabel: KSecondaryLabel?
	@IBOutlet weak var detailLabel: KSecondaryLabel?
	@IBOutlet weak var selectedView: UIView? {
		didSet {
			self.selectedView?.theme_backgroundColor = KThemePicker.tableViewCellBackgroundColor.rawValue
		}
	}

	@IBOutlet weak var chevronImageView: UIImageView? {
		didSet {
			self.chevronImageView?.theme_tintColor = KThemePicker.tableViewCellChevronColor.rawValue
		}
	}

	// MARK: - Properties
	override var isSkeletonEnabled: Bool {
		return false
	}

	/// Whether the cell can be selected.
	private var isEnabled = true

	/// The badge shown before the chevron.
	private var badgeLabel: BadgeLabel?

	/// Whether the title shows the tint color like a button.
	var isTitleTinted = false {
		didSet {
			self.primaryLabel?.theme_textColor = self.titleTextColor
		}
	}

	/// The color of the title while the cell isn't highlighted.
	var titleTextColor: ThemeColorPicker {
		if !self.isEnabled {
			return KThemePicker.subTextColor.rawValue
		}

		return self.isTitleTinted ? KThemePicker.tintColor.rawValue : KThemePicker.tableViewCellTitleTextColor.rawValue
	}

	/// The color of the title while the cell is highlighted.
	var highlightedTitleTextColor: ThemeColorPicker {
		return self.isTitleTinted ? KThemePicker.tintColor.rawValue : KThemePicker.tableViewCellSelectedTitleTextColor.rawValue
	}

	// MARK: - Functions
	/// Configure the cell with the given title.
	func configure(title: String?, subtitle: String? = nil, detail: String? = nil, icon: UIImage? = nil, isEnabled: Bool = true) {
		self.primaryLabel?.text = title

		self.secondaryLabel?.text = subtitle
		self.secondaryLabel?.isHidden = subtitle == nil

		self.detailLabel?.text = detail
		self.detailLabel?.isHidden = detail == nil

		self.iconImageView?.image = icon
		self.iconImageViewContainer?.isHidden = icon == nil

		self.isEnabled = isEnabled
		self.isTitleTinted = false
		self.contentView.alpha = isEnabled ? 1.0 : 0.5
		self.selectionStyle = isEnabled ? .default : .none
		self.badgeLabel?.isHidden = true
	}

	/// Shows the given count in a badge before the chevron.
	///
	/// - Parameter count: The count to show.
	func setBadgeCount(_ count: Int) {
		if self.badgeLabel == nil, let chevronImageView = self.chevronImageView, let stackView = chevronImageView.superview as? UIStackView {
			let badgeLabel = BadgeLabel(fontSize: 15)
			stackView.insertArrangedSubview(badgeLabel, at: stackView.arrangedSubviews.firstIndex(of: chevronImageView) ?? stackView.arrangedSubviews.count)
			self.badgeLabel = badgeLabel
		}

		self.badgeLabel?.text = count.formatted()
		self.badgeLabel?.isHidden = false
	}

	/// Configure the cell with the given details.
	func configure(using sectionRow: SettingsTableViewController.Row?, isEnabled: Bool = true) {
		self.configure(title: sectionRow?.primaryStringValue, subtitle: sectionRow?.secondaryStringValue, icon: sectionRow?.imageValue, isEnabled: isEnabled)

		NotificationCenter.default.removeObserver(self, name: .KSSplashScreenAnimationDidChange, object: nil)
		NotificationCenter.default.removeObserver(self, name: .KSAppBrowserDidChange, object: nil)
		NotificationCenter.default.removeObserver(self, name: .KSAppAppearanceDidChange, object: nil)
		NotificationCenter.default.removeObserver(self, name: .KSAppIconDidChange, object: nil)

		switch sectionRow {
		case .account:
			if let iconImageView = self.iconImageView {
				User.current?.attributes.profileImage(imageView: iconImageView)
			}
		case .motion:
			self.updateSplashScreenAnimation()
			NotificationCenter.default.addObserver(self, selector: #selector(self.updateSplashScreenAnimation), name: .KSSplashScreenAnimationDidChange, object: nil)
		case .browser:
			self.updateAppBrowser()
			NotificationCenter.default.addObserver(self, selector: #selector(self.updateAppBrowser), name: .KSAppBrowserDidChange, object: nil)
		case .cache:
			Task { [weak self] in
				guard let self = self else { return }
				self.detailLabel?.text = await self.calculateCache()
			}
		case .icon:
			self.updateAppIcon()
			NotificationCenter.default.addObserver(self, selector: #selector(self.updateAppIcon), name: .KSAppIconDidChange, object: nil)
		case .theme:
			self.updateAppTheme()
			NotificationCenter.default.addObserver(self, selector: #selector(self.updateAppTheme), name: .KSAppAppearanceDidChange, object: nil)
		default:
			break
		}

		if sectionRow == .confirmEmail {
			self.setBadgeCount(1)
		}

		switch sectionRow?.accessoryValue ?? .none {
		case .none:
			self.chevronImageView?.isHidden = true
			self.detailLabel?.isHidden = self.reuseIdentifier == SettingsCell.reuseID
		case .chevron:
			self.detailLabel?.isHidden = self.reuseIdentifier == SettingsCell.reuseID
			self.chevronImageView?.isHidden = false
		case .label:
			self.chevronImageView?.isHidden = true
			self.detailLabel?.isHidden = false
		case .labelAndChevron:
			self.detailLabel?.isHidden = self.reuseIdentifier == SettingsCell.reuseID
			self.chevronImageView?.isHidden = false
			self.detailLabel?.isHidden = false
		}
	}
}

// MARK: - Helpers
extension SettingsCell {
	/// Calculates the total cache size across all components and returns a formatted string.
	fileprivate func calculateCache() async -> String {
		let richLink = RichLink.shared
		let richLinkBytes = await Task.detached(priority: .userInitiated) {
			richLink.cacheSize()
		}.value

		let imageCacheBytes: UInt
		do {
			imageCacheBytes = try await ImageCache.default.diskStorageSize
		} catch {
			print("----- Cache size calculation error: \(error)")
			imageCacheBytes = 0
		}

		let totalBytes = richLinkBytes + imageCacheBytes
		let sizeInMiB = Double(totalBytes) / 1024 / 1024
		return String(format: "%.2f", sizeInMiB) + "MiB"
	}

	/// Updates the app browser text with the one selected by the user.
	@objc func updateAppBrowser() {
		self.detailLabel?.text = UserSettings.defaultBrowser.shortStringValue
	}

	/// Updates the app icon image with the one selected by the user.
	@objc func updateAppIcon() {
		let appIcon = UserSettings.appIcon
		self.iconImageView?.image = .appIconPreview(named: appIcon)
		self.detailLabel?.text = appIcon == UserSettings.defaultAppIcon ? L10n.`default` : appIcon
	}

	/// Updates the app theme text with the one selected by the user.
	@objc func updateAppTheme() {
		let themeName = UserSettings.currentThemeName
		self.detailLabel?.text = (themeName.isEmpty || themeName == KThemeStyle.default.stringValue) ? L10n.`default` : KThemeStyle.localizedName(forStoredName: themeName)
	}

	/// Updates the splash screen animation text with the one selected by the user.
	@objc func updateSplashScreenAnimation() {
		self.detailLabel?.text = UserSettings.currentSplashScreenAnimation.titleValue
	}
}
