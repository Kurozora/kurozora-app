//
//  DarkThemeOption.swift
//  Kurozora
//
//  Created by Khoren Katklian on 22/08/2019.
//  Copyright © 2019 Kurozora. All rights reserved.
//

import Foundation

/// List of dark theme options.
enum DarkThemeOption: Int {
	/// The app switches between dark and light theme at sunset and sunrise.
	case automatic	= 0

	/// The app switches between dark and light theme at a custom time specified by the user.
	case custom

	/// The app switches between dark and light theme with the device's appearance.
	case system

	// MARK: - Properties
	/// The options in the order they're listed.
	static let displayOrder: [DarkThemeOption] = [.system, .automatic, .custom]

	/// Whether the option uses the device's location.
	var usesLocation: Bool {
		switch self {
		case .automatic:
			return true
		case .system, .custom:
			return false
		}
	}

	/// The option the user selected.
	static var current: DarkThemeOption {
		guard UserSettings.shared.object(forKey: UserSettingsKey.darkThemeOption.rawValue) != nil else { return .system }
		return DarkThemeOption(rawValue: UserSettings.darkThemeOption) ?? .system
	}

	/// The title of the option.
	var titleValue: String {
		switch self {
		case .automatic:
			return L10n.sunsetToSunrise
		case .custom:
			return L10n.customSchedule
		case .system:
			return L10n.syncWithDeviceSettings
		}
	}
}
