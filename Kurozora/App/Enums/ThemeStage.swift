//
//  ThemeStage.swift
//  Kurozora
//
//  Created by Khoren Katklian on 30/11/2026.
//  Copyright © 2026 Kurozora. All rights reserved.
//

import Foundation

/// List of the stages of the day a theme can be set for.
enum ThemeStage: Int {
	// MARK: - Cases
	/// The stage between first light and sunrise.
	case dawn = 0

	/// The stage after sunrise.
	case morning

	/// The stage while the sun is high.
	case midday

	/// The stage after midday.
	case afternoon

	/// The stage while the sun is low before sunset.
	case goldenHour

	/// The stage between sunset and last light.
	case dusk

	/// The stage while the sun is far below the horizon.
	case night

	/// The daytime stage of the Light and Dark themes.
	case light

	/// The nighttime stage of the Light and Dark themes.
	case dark

	// MARK: - Properties
	/// The stages Dynamic changes through.
	static let dynamicCases: [ThemeStage] = [.dawn, .morning, .midday, .afternoon, .goldenHour, .dusk, .night]

	/// Whether the stage changes on its own.
	static var isScheduled: Bool {
		return UserSettings.dynamicTheme || UserSettings.automaticDarkTheme
	}

	/// The stage whose theme is in use.
	static var active: ThemeStage {
		if UserSettings.dynamicTheme, let dynamicStage = self.dynamicStage {
			return dynamicStage
		}

		if UserSettings.automaticDarkTheme {
			return KThemeStyle.isScheduledNighttime ? .dark : .light
		}

		return UserSettings.appearanceOption == AppAppearanceOption.dark.rawValue ? .dark : .light
	}

	/// Today's dynamic schedule where the device is.
	static var dynamicSchedule: DynamicThemeSchedule? {
		guard let coordinate = SolarLocationManager.shared.coordinate else { return nil }
		return DynamicThemeSchedule.schedule(for: Date(), coordinate: coordinate)
	}

	/// The stage the sun is in now where the device is.
	static var dynamicStage: ThemeStage? {
		return self.dynamicSchedule?.stage(at: Date())
	}

	/// The localized name of the stage.
	var titleValue: String {
		switch self {
		case .dawn:
			return L10n.themeStageDawn
		case .morning:
			return L10n.themeStageMorning
		case .midday:
			return L10n.themeStageMidday
		case .afternoon:
			return L10n.themeStageAfternoon
		case .goldenHour:
			return L10n.themeStageGoldenHour
		case .dusk:
			return L10n.themeStageDusk
		case .night:
			return L10n.themeStageNight
		case .light:
			return L10n.light
		case .dark:
			return L10n.dark
		}
	}

	/// The default theme of the stage.
	var defaultThemeIdentifier: String {
		switch self {
		case .dawn:
			return KThemeStyle.sakura.stringValue
		case .morning:
			return KThemeStyle.sky.stringValue
		case .midday:
			return KThemeStyle.day.stringValue
		case .afternoon:
			return KThemeStyle.grass.stringValue
		case .goldenHour:
			return KThemeStyle.straw.stringValue
		case .dusk:
			return KThemeStyle.default.stringValue
		case .night, .dark:
			return KThemeStyle.night.stringValue
		case .light:
			return KThemeStyle.day.stringValue
		}
	}

	/// The identifier of the theme the stage uses.
	var themeIdentifier: String {
		guard
			let themeIdentifier = UserSettings.stageThemes[String(self.rawValue)],
			KThemeStyle.isAvailable(themeIdentifier: themeIdentifier)
		else { return self.defaultThemeIdentifier }

		return themeIdentifier
	}

	// MARK: - Functions
	/// Sets the theme the stage uses.
	///
	/// - Parameter themeIdentifier: The identifier of the theme.
	func setThemeIdentifier(_ themeIdentifier: String) {
		var stageThemes = UserSettings.stageThemes
		stageThemes[String(self.rawValue)] = themeIdentifier
		UserSettings.set(stageThemes, forKey: .stageThemes)
	}
}
