//
//  KThemeStyle.swift
//  Kurozora
//
//  Created by Khoren Katklian on 28/02/2019.
//  Copyright © 2019 Kurozora. All rights reserved.
//

import CoreLocation
import KurozoraKit
import Solar
import SwiftTheme
import UIKit

/// List of app-wide theme styles.
enum KThemeStyle: Int {
	// MARK: - Cases
	/// The default style of the app with purple background.
	case `default` = 0

	/// The day style of the app with white background and bright colors.
	case day = 1

	/// The night style of the app with black background and darker colors.
	case night = 2

	/// The grass style of the app with green background and bright colors.
	case grass = 3

	/// The sky style of the app with blue background and bright colors.
	case sky = 4

	/// The sakura style of the app with pink background and bright colors.
	case sakura = 5

	/// The straw style of the app with dark straw background and warm colors.
	case straw = 6

	/// Other styles of the app.
	case other = 7

	// MARK: Variables
	// FileManager variables
	fileprivate static let cachesURL = FileManager.SearchPathDirectory.cachesDirectory
	fileprivate static let libraryURL = FileManager.SearchPathDomainMask.userDomainMask
	fileprivate static let libraryDirectoryURL = FileManager.default.urls(for: .libraryDirectory, in: .userDomainMask).first
	fileprivate static let themesDirectoryURL = libraryDirectoryURL?.appendingPathComponent("Themes/")

	// Theme variables
	fileprivate static var current: KThemeStyle = .default
	fileprivate static var before: KThemeStyle = .default

	/// The identifier of the theme applied since launch.
	fileprivate static var appliedThemeIdentifier: String?

	// Timer variables
	fileprivate static var automaticDarkThemeSchedule: Timer?
	fileprivate static let calendar = Calendar.current

	/// The string value of the KThemeStyle type.
	var stringValue: String {
		switch self {
		case .default:
			return "Kurozora"
		case .day:
			return "Day"
		case .night:
			return "Night"
		case .grass:
			return "Grass"
		case .sky:
			return "Sky"
		case .sakura:
			return "Sakura"
		case .straw:
			return "Straw"
		case .other:
			return "Other"
		}
	}

	/// The plist value of the KThemeStyle type.
	var plistValue: String {
		switch self {
		case .default:
			return "Default"
		case .night:
			return UserSettings.trueBlackEnabled ? "Black" : self.stringValue
		default:
			return self.stringValue
		}
	}

	// MARK: - Functions
	/// Initializes the app's global theme.
	static func initAppTheme() {
		if ThemeStage.isScheduled {
			KThemeStyle.startAutomaticDarkThemeSchedule(true)
		} else if !UserSettings.currentTheme.isEmpty {
			let currentTheme = UserSettings.currentTheme

			// If themeID is an integer
			if let themeID = Int(currentTheme) {
				// Use a non default theme if it exists
				if let themeDirectoryURLPath = self.themesDirectoryURL?.appendingPathComponent("theme-\(themeID).plist").path, FileManager.default.fileExists(atPath: themeDirectoryURLPath) {
					KThemeStyle.switchTo(themeID: KurozoraItemID(String(themeID)))
				} else {
					// Fallback to default if theme doesn't exist
					KThemeStyle.switchTo(style: .day)
				}
			} else {
				// Use one of the chosen default themes
				let themeStyle = KThemeStyle.themeValue(from: currentTheme)
				KThemeStyle.switchTo(style: themeStyle)
			}
		} else {
			// Fallback to default if no theme is chosen
			KThemeStyle.switchTo(style: .default)
		}

		UIApplication.shared.theme_setStatusBarStyle(ThemeStatusBarStylePicker(keyPath: KThemePicker.statusBarStyle.stringValue), animated: true)
	}

	/// Return a KThemeStyle value for a given string.
	///
	/// - Parameter string: The string from which a
	///
	/// - Returns: a `KThemeStyle` reflecting the given string.
	static func themeValue(from string: String) -> KThemeStyle {
		switch string {
		case "Kurozora":
			return .default
		case "Day":
			return .day
		case "Night":
			return .night
		case "Grass":
			return .grass
		case "Sky":
			return .sky
		case "Sakura":
			return .sakura
		case "Straw":
			return .straw
		default: // a.k.a "Other"
			return .other
		}
	}

	/// Returns the localized display name for a stored theme name.
	///
	/// - Parameter storedName: The persisted theme name.
	///
	/// - Returns: the localized display name for the stored theme name.
	static func localizedName(forStoredName storedName: String) -> String {
		switch self.themeValue(from: storedName) {
		case .default:
			return "Kurozora"
		case .day:
			return L10n.themeDay
		case .night:
			return L10n.themeNight
		case .grass:
			return L10n.themeGrass
		case .sky:
			return L10n.themeSky
		case .sakura:
			return L10n.themeSakura
		case .straw:
			return L10n.themeStraw
		case .other:
			return storedName
		}
	}

	/// Starts automatic dark theme schedule if it hasn't been started before.
	static func startAutomaticDarkThemeSchedule(_ firstTime: Bool = false) {
		if firstTime {
			KThemeStyle.checkAutomaticSchedule()
		}

		if self.automaticDarkThemeSchedule == nil {
			self.automaticDarkThemeSchedule = Timer.scheduledTimer(withTimeInterval: 1, repeats: true) { _ in
				MainActor.assumeIsolated {
					KThemeStyle.checkAutomaticSchedule()
				}
			}
		}
	}

	/// Stops the automatic dark theme schedule until it's started again.
	static func stopAutomaticDarkThemeSchedule() {
		self.automaticDarkThemeSchedule?.invalidate()
		self.automaticDarkThemeSchedule = nil
	}

	/// Returns whether the given theme matches the expected version.
	///
	/// - Parameters:
	///    - themeID: The theme used to compare the version.
	///    - version: The expected version.
	///
	/// - Returns: whether the given theme matches the expected version.
	static func isUpToDate(_ themeID: KurozoraItemID, version: String) -> Bool {
		guard let themesDirectoryURL = themesDirectoryURL else { return true }
		guard let themeContents = FileManager.default.contents(atPath: themesDirectoryURL.appendingPathComponent("theme-\(themeID).plist").path) else { return true }
		guard let theme = try? PropertyListSerialization.propertyList(from: themeContents, options: .mutableContainersAndLeaves, format: nil) as? [String: Any] else { return true }
		guard let themeVersion = theme["Version"] as? String else { return true }
		return themeVersion == version
	}
}

// MARK: - Switch Theme
extension KThemeStyle {
	/// Switch theme to one of the default styles.
	///
	/// - Parameter style: The `KThemeStyle` to which to switch to.
	static func switchTo(style: KThemeStyle) {
		self.before = self.current
		self.current = style

		UserSettings.set(style.stringValue, forKey: .currentThemeName)
		UserSettings.set(style.stringValue, forKey: .currentTheme)
		self.appliedThemeIdentifier = style.stringValue

		self.crossFade {
			ThemeManager.setTheme(plistName: style.plistValue, path: .mainBundle)

			switch style {
			case .default, .night, .straw:
				UIApplication.sharedKeyWindow?.overrideUserInterfaceStyle = .dark
			case .day, .grass, .sky, .sakura:
				UIApplication.sharedKeyWindow?.overrideUserInterfaceStyle = .light
			case .other:
				UIApplication.sharedKeyWindow?.overrideUserInterfaceStyle = .unspecified
			}

			NotificationCenter.default.post(name: .KSAppAppearanceDidChange, object: nil)
		}
	}

	/// Switch theme based on the passed theme name.
	///
	/// - Parameter themeName: A string value reflecting the name of the theme.
	static func switchTo(themeName: String) {
		self.before = self.current
		self.current = self.themeValue(from: themeName)

		UserSettings.set(themeName, forKey: .currentThemeName)
		UserSettings.set(themeName, forKey: .currentTheme)
		self.appliedThemeIdentifier = themeName

		self.crossFade {
			ThemeManager.setTheme(plistName: themeName, path: .mainBundle)

			switch self.current {
			case .day, .grass, .sky, .sakura:
				UIApplication.sharedKeyWindow?.overrideUserInterfaceStyle = .light
			case .night, .default, .straw:
				UIApplication.sharedKeyWindow?.overrideUserInterfaceStyle = .dark
			default:
				UIApplication.sharedKeyWindow?.overrideUserInterfaceStyle = .unspecified
			}

			NotificationCenter.default.post(name: .KSAppAppearanceDidChange, object: nil)
		}
	}

	/// Switch theme based on the passed `AppTheme` object.
	///
	/// - Parameter appTheme: The `AppTheme` object to switch to.
	static func switchTo(appTheme: AppTheme) {
		self.before = self.current
		self.current = .other

		UserSettings.set(appTheme.attributes.name, forKey: .currentThemeName)
		self.recordName(of: appTheme)
		self.setTheme(themeID: appTheme.id)
	}

	/// Switch theme based on the passed theme id.
	///
	/// - Parameter themeID: An integer value reflecting the ID of the theme.
	fileprivate static func switchTo(themeID: KurozoraItemID) {
		self.before = self.current
		self.current = .other

		self.setTheme(themeID: themeID)
	}

	/// Sets the theme with the given theme id.
	///
	/// - Parameter themeID: The theme ID used to set the theme.
	fileprivate static func setTheme(themeID: KurozoraItemID) {
		UserSettings.set("\(themeID)", forKey: .currentTheme)
		self.appliedThemeIdentifier = "\(themeID)"
		guard let themesDirectoryURL = self.themesDirectoryURL else { return }

		self.crossFade {
			ThemeManager.setTheme(plistName: "theme-\(themeID)", path: .sandbox(themesDirectoryURL))
			UIApplication.sharedKeyWindow?.overrideUserInterfaceStyle = KThemePicker.statusBarStyle.userInterfaceStyleValue
			NotificationCenter.default.post(name: .KSAppAppearanceDidChange, object: nil)
		}
	}

	/// Applies a theme change with a cross-fade on the key window.
	///
	/// - Parameter changes: The closure that applies the theme.
	fileprivate static func crossFade(_ changes: () -> Void) {
		guard
			let window = UIApplication.sharedKeyWindow,
			!window.isHidden,
			let snapshot = window.snapshotView(afterScreenUpdates: false)
		else {
			changes()
			return
		}

		snapshot.isUserInteractionEnabled = false
		window.addSubview(snapshot)
		changes()

		UIView.animate(withDuration: 0.4, delay: 0, options: [.curveEaseInOut, .allowUserInteraction]) {
			snapshot.alpha = 0
		} completion: { _ in
			snapshot.removeFromSuperview()
		}
	}
}

// MARK: - Download
extension KThemeStyle {
	/// Remove a theme for a given theme element.
	///
	/// - Parameter appTheme: The app theme whose file to remove.
	static func removeTheme(for appTheme: AppTheme) throws {
		guard let themesDirectoryURL = self.themesDirectoryURL else {
			throw ThemeStyleError.themeStorageUnavailable
		}

		let url = themesDirectoryURL.appendingPathComponent("theme-\(appTheme.id).plist")
		guard FileManager.default.fileExists(atPath: url.path) else {
			return
		}

		try FileManager.default.removeItem(at: url)
	}

	/// Download a theme for a given theme element.
	///
	/// - Parameter appTheme: The app theme element which contains the link.
	static func downloadTheme(for appTheme: AppTheme) async throws {
		guard let libraryDirectoryURL = self.libraryDirectoryURL,
			  let themesDirectoryURL = self.themesDirectoryURL else {
			throw ThemeStyleError.themeStorageUnavailable
		}

		let data = try await KService.themeDownload(appTheme.id).response()

		if !self.directoryExist(atPath: themesDirectoryURL.path) {
			try FileManager.default.createDirectory(at: libraryDirectoryURL.appendingPathComponent("Themes/"), withIntermediateDirectories: true)
		}

		try data.write(to: themesDirectoryURL.appendingPathComponent("theme-\(appTheme.id).plist"), options: .atomic)
		self.recordName(of: appTheme)
	}

	static func downloadTheme(
		for appTheme: AppTheme,
		onProgress: @escaping @MainActor @Sendable (Double) -> Void
	) async throws {
		guard let libraryDirectoryURL = self.libraryDirectoryURL,
			  let themesDirectoryURL = self.themesDirectoryURL else {
			throw ThemeStyleError.themeStorageUnavailable
		}

		let data = try await KService.themeDownload(appTheme.id)
			.onProgress(onProgress)
			.response()

		try Task.checkCancellation()

		if !self.directoryExist(atPath: themesDirectoryURL.path) {
			try FileManager.default.createDirectory(at: libraryDirectoryURL.appendingPathComponent("Themes/"), withIntermediateDirectories: true)
		}

		try data.write(to: themesDirectoryURL.appendingPathComponent("theme-\(appTheme.id).plist"), options: .atomic)
		self.recordName(of: appTheme)
	}

	/// Check if directory exists at a given path.
	///
	/// - Parameter path: The string of the path which should be checked.
	///
	/// - Returns: a boolean indicating whether a path exists.
	static func directoryExist(atPath path: String) -> Bool {
		var isDirectory = ObjCBool(true)
		let exists = FileManager.default.fileExists(atPath: path, isDirectory: &isDirectory)
		return exists && isDirectory.boolValue
	}

	/// Check if theme exists for a given app theme.
	///
	/// - Parameter appTheme: The app theme which should be checked
	///
	/// - Returns: a boolean indicating whether a theme exists.
	static func themeExist(for appTheme: AppTheme) -> Bool {
		guard let themesDirectoryURL = self.themesDirectoryURL else { return false }
		let themeFileDirectoryURL: URL = themesDirectoryURL.appendingPathComponent("theme-\(appTheme.id).plist")
		return FileManager.default.fileExists(atPath: themeFileDirectoryURL.path)
	}
}

// MARK: - Icon
extension KThemeStyle {
	/// Changes the app icon to a given icon name.
	///
	/// - Parameter iconName: The name of the icon to switch to.
	@MainActor
	static func changeIcon(to iconName: String?) async throws {
		// Check if app supports alternate icons
		guard UIApplication.shared.supportsAlternateIcons else { return }

		// Set alternate icon
		try await UIApplication.shared.setAlternateIconName(iconName)
	}
}

// MARK: - Night theme
extension KThemeStyle {
	/// Whether the specified custom `start` and `end` time is in daytime on `date`.
	static var isCustomDaytime: Bool {
		let startTime = UserSettings.darkThemeOptionStart
		let startHour = calendar.component(.hour, from: startTime)
		let startMinute = calendar.component(.minute, from: startTime)

		let endTime = UserSettings.darkThemeOptionEnd
		let endHour = calendar.component(.hour, from: endTime)
		let endMinute = calendar.component(.minute, from: endTime)

		guard let calendarStartTime = calendar.date(bySettingHour: startHour, minute: startMinute, second: 0, of: Date()) else { return false }
		guard let calendarEndTime = calendar.date(bySettingHour: endHour, minute: endMinute, second: 0, of: Date()) else { return false }

		let beginningOfDay = calendarStartTime.timeIntervalSince1970
		let endOfDay = calendarEndTime.timeIntervalSince1970
		let currentTime = Date().timeIntervalSince1970

		let isStartOrLater = currentTime >= beginningOfDay
		let isBeforeEnd = currentTime < endOfDay

		return isStartOrLater && isBeforeEnd
	}

	/// Whether the specified custom `start` and `end` time is in nighttime on `date`.
	static var isCustomNighttime: Bool {
		return !self.isCustomDaytime
	}

	/// Switch between Night them and the theme before.
	///
	/// - Parameter isToNight: A boolean indicating whether to switch to night theme.
	static func switchNight(_ isToNight: Bool) {
		if self.before == .night, self.current == .night {
			self.switchTo(style: .day)
		} else {
			self.switchTo(style: isToNight ? .night : self.before)
		}
	}

	/// Decides whether the current theme is the `Night` theme.
	///
	/// - Returns: a boolean value indicating if current theme is the Night theme.
	static func isNightTheme() -> Bool {
		return self.current == .night
	}

	/// Whether it's currently night time.
	static var isSolarNighttime: Bool {
		guard let coordinate = SolarLocationManager.shared.coordinate else { return false }
		guard let solar = Solar(coordinate: coordinate) else { return false }
		return solar.isNighttime
	}

	/// Whether the device currently uses the dark appearance.
	static var isSystemNighttime: Bool {
		return UIApplication.sharedKeyWindow?.windowScene?.traitCollection.userInterfaceStyle == .dark
	}

	/// Whether the selected schedule is currently in nighttime.
	static var isScheduledNighttime: Bool {
		switch DarkThemeOption.current {
		case .system:
			return self.isSystemNighttime
		case .automatic:
			return self.isSolarNighttime
		case .custom:
			return self.isCustomNighttime
		}
	}

	/// Switch to the theme of the active stage of the selected schedule.
	static func checkAutomaticSchedule() {
		guard ThemeStage.isScheduled else { return }

		let stage = ThemeStage.active
		guard self.appliedThemeIdentifier != stage.themeIdentifier else { return }

		self.apply(stage: stage)

		guard !UserSettings.dynamicTheme else { return }

		let option = stage == .dark ? AppAppearanceOption.dark.rawValue : AppAppearanceOption.light.rawValue
		UserSettings.set(option, forKey: .appearanceOption)
		NotificationCenter.default.post(name: .KSAppAppearanceDidChange, object: nil, userInfo: ["option": option])
	}
}

// MARK: - Stages
extension KThemeStyle {
	/// Returns whether the theme with the given identifier is built in or downloaded.
	///
	/// - Parameter themeIdentifier: The identifier of the theme.
	///
	/// - Returns: a boolean indicating whether the theme can be applied.
	static func isAvailable(themeIdentifier: String) -> Bool {
		guard Int(themeIdentifier) != nil else {
			return self.themeValue(from: themeIdentifier) != .other
		}
		guard let themesDirectoryURL = self.themesDirectoryURL else { return false }
		return FileManager.default.fileExists(atPath: themesDirectoryURL.appendingPathComponent("theme-\(themeIdentifier).plist").path)
	}

	/// Applies the theme of the given stage.
	///
	/// - Parameter stage: The stage whose theme to apply.
	static func apply(stage: ThemeStage) {
		self.apply(themeIdentifier: stage.themeIdentifier)
	}

	/// Applies the theme with the given identifier.
	///
	/// - Parameter themeIdentifier: The identifier of the theme.
	static func apply(themeIdentifier: String) {
		guard self.appliedThemeIdentifier != themeIdentifier else { return }

		if Int(themeIdentifier) != nil {
			UserSettings.set(self.displayName(forThemeIdentifier: themeIdentifier), forKey: .currentThemeName)
			self.switchTo(themeID: KurozoraItemID(themeIdentifier))
		} else {
			self.switchTo(style: self.themeValue(from: themeIdentifier))
		}
	}

	/// Returns the display name of the theme with the given identifier.
	///
	/// - Parameter themeIdentifier: The identifier of the theme.
	///
	/// - Returns: the localized name of a built-in theme or the name of a downloaded theme.
	static func displayName(forThemeIdentifier themeIdentifier: String) -> String {
		guard Int(themeIdentifier) != nil else {
			return self.localizedName(forStoredName: themeIdentifier)
		}

		if let themeName = UserSettings.themeNames[themeIdentifier] {
			return themeName
		}

		return UserSettings.currentTheme == themeIdentifier ? UserSettings.currentThemeName : themeIdentifier
	}

	/// Returns the contents of the theme file with the given identifier.
	///
	/// - Parameter themeIdentifier: The identifier of the theme.
	///
	/// - Returns: the theme's properties.
	static func themeDictionary(forThemeIdentifier themeIdentifier: String) -> NSDictionary? {
		if Int(themeIdentifier) != nil {
			guard let themeURL = self.themesDirectoryURL?.appendingPathComponent("theme-\(themeIdentifier).plist") else { return nil }
			return NSDictionary(contentsOf: themeURL)
		}

		guard let themeURL = Bundle.main.url(forResource: self.themeValue(from: themeIdentifier).plistValue, withExtension: "plist") else { return nil }
		return NSDictionary(contentsOf: themeURL)
	}

	/// Records the name of the given downloaded theme.
	///
	/// - Parameter appTheme: The theme whose name to record.
	static func recordName(of appTheme: AppTheme) {
		var themeNames = UserSettings.themeNames
		themeNames["\(appTheme.id)"] = appTheme.attributes.name
		UserSettings.set(themeNames, forKey: .themeNames)
	}
}

enum ThemeStyleError: LocalizedError {
	case themeStorageUnavailable

	var errorDescription: String? {
		switch self {
		case .themeStorageUnavailable:
			return MainActor.assumeIsolated {
				L10n.themeStorageUnavailable
			}
		}
	}
}
