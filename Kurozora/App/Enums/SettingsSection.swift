//
//  SettingsSection.swift
//  Kurozora
//
//  Created by Khoren Katklian on 28/09/2019.
//  Copyright © 2019 Kurozora. All rights reserved.
//

import UIKit
import KurozoraKit

extension SettingsTableViewController {
	enum Accessory {
		// MARK: - Cases
		/// Indicates the cell has no accessory views.
		case none
		/// Indicates the cell has a chevron as accessory.
		case chevron
		/// Indicates the cell has a label as accessory.
		case label
		/// Indicates the cell has a label and a chevron as accessory.
		case labelAndChevron
	}

	enum Section: nonisolated Equatable, nonisolated Hashable {
		// MARK: - Cases
		/// The section representing the account group of cells.
		case account

		/// The section representing the email verification group of cells.
		case emailVerification

		/// The section representing the debug group of cells.
		case debug

		/// The section representing the alerts group of cells.
		case alerts

		/// The section representing the general group of cells.
		case general

		/// The section representing the stickers group of cells.
		case stickers

		/// The section representing the security group of cells.
		case security

		/// The section representing the support group of cells.
		case support

		/// The section representing the social group of cells.
		case social

		/// The section representing the about group of cells.
		case about

		// MARK: - Properties
		/// An array containing all settings sections.
		static var all: [Section] {
			var sections: [Section] = [.account]

			if User.current?.attributes.emailIsVerified == false {
				sections.append(.emailVerification)
			}

			#if DEBUG
			sections.append(.debug)
			#endif

			sections.append(contentsOf: [.general, .alerts, .stickers, .security, .support, .social, .about])
			return sections
		}

		/// The row values of a settings section.
		var rowsValue: [Row] {
			switch self {
			case .account:
				return Row.allAccount
			case .emailVerification:
				return Row.allEmailVerification
			case .debug:
				return Row.allDebug
			case .alerts:
				return Row.allAlerts
			case .general:
				return Row.allGeneral
			case .stickers:
				return Row.allStickers
			case .security:
				return Row.allSecurity
			case .support:
				return Row.allSupport
			case .social:
				return Row.allSocial
			case .about:
				return Row.allAbout
			}
		}

		/// The string value of a settings section.
		var stringValue: String {
			switch self {
			case .account:
				return L10n.account
			case .emailVerification:
				return L10n.confirmEmailAddress
			case .debug:
				return L10n.debug
			case .alerts:
				return L10n.alerts
			case .general:
				return L10n.general
			case .stickers:
				return L10n.stickers
			case .security:
				return L10n.security
			case .support:
				return L10n.supportUs
			case .social:
				return L10n.social
			case .about:
				return L10n.about
			}
		}
	}
}

extension SettingsTableViewController {
	enum Row {
		/// The row representing the account cell.
		case account

		/// The row representing the switch account cell.
		case switchAccount

		/// The row representing the contributions cell.
		case contributions

		/// The row representing the confirm email address cell.
		case confirmEmail

		/// The row representing the keychain cell.
		case keychain

		/// The row representing the library sync scenarios cell.
		case syncScenarios

		/// The row representing the theme lab cell.
		case themeLab

		/// The row representing the browser cell.
		case browser

		/// The row representing the cache cell.
		case cache

		/// The row representing the display and blindness cell.
		case displayBlindness

		/// The row representing the gestures cell.
		case gestures

		/// The row representing the icon cell.
		case icon

		/// The row representing the library cell.
		case library

		/// The row representing the low data mode cell.
		case lowDataMode

		/// The row representing the media cell.
		case media

		/// The row representing the motion cell.
		case motion

		/// The row representing the music cell.
		case music

		/// The row representing the theme cell.
		case theme

		/// The row representing the notifications cell.
		case notifications

		/// The row representing the sounds and haptics cell.
		case soundsAndHaptics

		/// The row representing the reminder cell.
		case reminder

		/// The row representing the Signal sticker cell.
		case signalSticker

		/// The row representing the Telegram sticker cell.
		case telegramSticker

		/// The row representing the WhatsApp sticker cell.
		case whatsAppSticker

		/// The row representing the biometrics cell.
		case biometrics

		/// The row representing the privacy cell.
		case privacy

		/// The row representing the unlock features cell.
		case unlockFeatures

		/// The row representing the tip jar cell.
		case tipjar

		/// The row representing the manage subscriptions cell.
		case manageSubscriptions

		/// The row representing the restore cell.
		case restoreFeatures

		/// The row representing the refund request cell.
		case requestRefund

		/// The row representing the rate cell.
		case rate

		/// The row representing the Discord cell.
		case joinDiscord

		/// The row representing the GitHub cell.
		case followGitHub

		/// The row representing the Mastodon cell.
		case followMastodon

		/// The row representing the Twitter cell.
		case followTwitter

		#if DEBUG
		/// An array containing all settings rows.
		static let all: [Row] = [
			.account, .switchAccount, .contributions, .confirmEmail,
			.keychain, .syncScenarios, .themeLab,
			.browser, .cache, .displayBlindness, .gestures, .icon, .library, .lowDataMode, .media, .motion, .music, .theme,
			.notifications, .soundsAndHaptics, .reminder,
			.biometrics, .privacy,
			.signalSticker, .telegramSticker, .whatsAppSticker,
			.unlockFeatures, .tipjar, .manageSubscriptions, .restoreFeatures, .requestRefund,
			.rate, .joinDiscord, .followGitHub, .followMastodon, .followTwitter
		]
		#else
		/// An array containing all normal user settings rows.
		static let all: [Row] = [
			.account, .switchAccount, .contributions, .confirmEmail,
			.browser, .cache, .displayBlindness, .gestures, .icon, .library, .lowDataMode, .media, .motion, .music, .theme,
			.notifications, .soundsAndHaptics, .reminder,
			.biometrics, .privacy,
			.signalSticker, .telegramSticker, .whatsAppSticker,
			.unlockFeatures, .tipjar, .manageSubscriptions, .restoreFeatures,
			.rate, .joinDiscord, .followGitHub, .followMastodon, .followTwitter
		]
		#endif

		/// An array containing all account section settings rows.
		static var allAccount: [Row] {
			if User.current?.attributes.canContribute == true {
				return [.account, .switchAccount, .contributions]
			}

			if User.isSignedIn || !AccountManager.shared.allAccounts().isEmpty {
				return [.account, .switchAccount]
			}

			return [.account]
		}

		/// An array containing all email verification section settings rows.
		static let allEmailVerification: [Row] = [.confirmEmail]

		/// An array containing all debug section settings rows.
		static let allDebug: [Row] = [.keychain, .syncScenarios, .themeLab]

		/// An array containing all alerts section settings rows.
		static var allAlerts: [Row] = [.notifications, .soundsAndHaptics, .reminder]

		/// An array containing all general section settings rows.
		static var allGeneral: [Row] {
			#if targetEnvironment(macCatalyst)
			return [.cache, .displayBlindness, .gestures, .library, .lowDataMode, .media, .motion, .music, .theme]
			#else
			return [.browser, .cache, .displayBlindness, .gestures, .icon, .library, .lowDataMode, .media, .motion, .music, .theme]
			#endif
		}

		/// An array containing all general section settings rows.
		static var allStickers: [Row] = [.signalSticker, .telegramSticker, .whatsAppSticker]

		/// An array containing all support section settings rows.
		static var allSupport: [Row] {
			var rows: [Row]
			#if targetEnvironment(macCatalyst)
			rows = [.unlockFeatures, .tipjar, .restoreFeatures, .requestRefund]
			#else
			if ProcessInfo.processInfo.isiOSAppOnMac {
				rows = [.unlockFeatures, .tipjar, .restoreFeatures, .requestRefund]
			} else {
				rows = [.unlockFeatures, .tipjar, .manageSubscriptions, .restoreFeatures, .requestRefund]
			}
			#endif
			return rows
		}

		/// An array containing all security section settings rows.
		static let allSecurity: [Row] = [.biometrics, .privacy]

		/// An array containing all social section settings rows.
		static let allSocial: [Row] = [.rate, .joinDiscord, .followGitHub, .followMastodon, .followTwitter]

		/// An array containing all about section settings rows.
		static let allAbout: [Row] = []

		/// The segue identifier string of a settings row.
		var segueIdentifier: SegueIdentifiers? {
			switch self {
			case .signalSticker, .telegramSticker, .whatsAppSticker,
			     .manageSubscriptions, .restoreFeatures,
			     .rate, .joinDiscord, .followGitHub, .followMastodon, .followTwitter:
				return nil
			case .account:
				return .accountSegue
			case .switchAccount:
				return .switchAccountSegue
			case .contributions:
				return .contributionsSegue
			case .confirmEmail:
				return .emailVerificationSegue
			case .keychain:
				return .keysSegue
			case .syncScenarios:
				return .syncScenariosSegue
			case .themeLab:
				return .themeLabSegue
			case .browser:
				return .browserSegue
			case .cache:
				return .cacheSegue
			case .displayBlindness:
				return .displaySegue
			case .gestures:
				return .gesturesSegue
			case .icon:
				return .iconSegue
			case .library:
				return .librarySegue
			case .lowDataMode:
				return .lowDataModeSegue
			case .media:
				return .mediaSegue
			case .motion:
				return .motionSegue
			case .music:
				return .musicSegue
			case .theme:
				return .themeSegue
			case .notifications:
				return .notificationSegue
			case .soundsAndHaptics:
				return .soundSegue
			case .reminder:
				return .remindersSegue
			case .biometrics:
				return .biometricsSegue
			case .privacy:
				return .privacySegue
			case .unlockFeatures:
				return .subscriptionSegue
			case .tipjar:
				return .tipJarSegue
			case .requestRefund:
				return .requestRefundSegue
			}
		}

		/// The accessory value of a settings row.
		var accessoryValue: SettingsTableViewController.Accessory {
			switch self {
			case .account:
				return User.isSignedIn ? .chevron : .none
			case .switchAccount, .contributions:
				return .chevron
			case .confirmEmail:
				return .chevron
			case .keychain:
				return .chevron
			case .syncScenarios:
				return .chevron
			case .themeLab:
				return .chevron
			case .browser:
				return .labelAndChevron
			case .cache:
				return .labelAndChevron
			case .displayBlindness:
				return .chevron
			case .gestures:
				return .chevron
			case .icon:
				return .labelAndChevron
			case .library:
				return .chevron
			case .lowDataMode:
				return .chevron
			case .media:
				return .chevron
			case .motion:
				return .labelAndChevron
			case .music:
				return .chevron
			case .theme:
				return .labelAndChevron
			case .notifications:
				return .chevron
			case .soundsAndHaptics:
				return .chevron
			case .reminder:
				return .chevron
			case .signalSticker:
				return .chevron
			case .telegramSticker:
				return .chevron
			case .whatsAppSticker:
				return .chevron
			case .biometrics:
				return .chevron
			case .privacy:
				return .chevron
			case .unlockFeatures:
				return .chevron
			case .tipjar:
				return .chevron
			case .manageSubscriptions:
				return .none
			case .restoreFeatures:
				return .none
			case .requestRefund:
				return .chevron
			case .rate:
				return .none
			case .joinDiscord:
				return .none
			case .followGitHub:
				return .none
			case .followMastodon:
				return .none
			case .followTwitter:
				return .none
			}
		}

		/// The primary string value of a settings row.
		var primaryStringValue: String {
			switch self {
			case .account:
				return User.current?.attributes.username ?? L10n.accountHeadline
			case .switchAccount:
				return L10n.switchAccount
			case .contributions:
				return ContributionsViewController.hasMoreThanYourContributions ? L10n.contributions : L10n.yourContributions
			case .confirmEmail:
				return L10n.confirmEmailAddress
			case .keychain:
				return L10n.keysManager
			case .syncScenarios:
				return "Sync Scenarios"
			case .themeLab:
				return "Theme Lab"
			case .browser:
				return L10n.browser
			case .cache:
				return L10n.cache
			case .displayBlindness:
				return L10n.displayBlindness
			case .gestures:
				return L10n.gestures
			case .icon:
				return L10n.icon
			case .library:
				return L10n.library
			case .lowDataMode:
				return L10n.lowDataMode
			case .media:
				return L10n.media
			case .motion:
				return L10n.motion
			case .music:
				return L10n.music
			case .theme:
				return L10n.theme
			case .notifications:
				return L10n.notifications
			case .reminder:
				return L10n.reminders
			case .soundsAndHaptics:
				#if targetEnvironment(macCatalyst)
				return L10n.sound
				#else
				return L10n.soundsAndHaptics
				#endif
			case .signalSticker:
				return L10n.addStickerToSignal
			case .telegramSticker:
				return L10n.addStickerToTelegram
			case .whatsAppSticker:
				return L10n.addStickerToWhatsApp
			case .biometrics:
				return UIDevice.supportedBiometric.localizedSettingsName
			case .privacy:
				return L10n.privacy
			case .unlockFeatures:
				return L10n.unlockFeatures
			case .tipjar:
				return L10n.tipJar
			case .manageSubscriptions:
				return L10n.manageSubscriptions
			case .restoreFeatures:
				return L10n.restorePurchase
			case .requestRefund:
				return L10n.requestRefund
			case .rate:
				return L10n.rateAppStore
			case .joinDiscord:
				return L10n.joinDiscord
			case .followGitHub:
				return L10n.followGitHub
			case .followMastodon:
				return L10n.followMastodon
			case .followTwitter:
				return L10n.followTwitter
			}
		}

		/// The secondary string value of a settings row.
		var secondaryStringValue: String {
			switch self {
			case .account:
				return User.isSignedIn ? L10n.accountSignedInSubheadline : L10n.accountSubheadline
			case .browser:
				return UserSettings.defaultBrowser.shortStringValue
			case .icon:
				return UserSettings.appIcon
			case .motion:
				return UserSettings.currentSplashScreenAnimation.titleValue
			case .theme:
				return KThemeStyle.localizedName(forStoredName: UserSettings.currentThemeName)
			default:
				return ""
			}
		}

		/// The image value of a settings row.
		var imageValue: UIImage? {
			switch self {
			case .account:
                return .Placeholders.userProfile
			case .switchAccount:
                return .Icons.personArrow2Circlepath
			case .contributions:
				return .Icons.checkmarkSeal
			case .confirmEmail:
				return nil
			case .keychain:
                return .Icons.keyShield
			case .syncScenarios:
				return .Icons.wrenchAndScrewdriverFill
			case .themeLab:
				return .Icons.swatchplateFill
			case .browser:
                return .Icons.compassCircle
			case .cache:
                return .Icons.broom
			case .displayBlindness:
                return .Icons.textformatSize
			case .gestures:
				return .Icons.handPointUp
			case .icon:
				return .appIconPreview(named: UserSettings.appIcon)
			case .library:
                return .Icons.library
			case .lowDataMode:
				return .Icons.wifiExclamationmark
			case .media:
				return .Icons.photoStack
			case .motion:
				return .Icons.circleDottedCircle
			case .music:
                return .Icons.musicNoteCircle
			case .theme:
                return .Icons.swatchplateFill
			case .notifications:
                return .Icons.appBadge
			case .reminder:
                return .Icons.bell
			case .soundsAndHaptics:
                return .Icons.speakerWave2
			case .signalSticker:
                return .Icons.kurochanStickerSignal
			case .telegramSticker:
                return .Icons.kurochanStickerTelegram
			case .whatsAppSticker:
				return .Icons.kurochanStickerWhatsapp
			case .biometrics:
				return UIDevice.supportedBiometric.imageValue
			case .privacy:
                return .Icons.handRaised
			case .unlockFeatures:
                return .Icons.lockOpen
			case .tipjar:
                return .Icons.jarHeart
			case .manageSubscriptions:
                return .Icons.gearArrow2Circlepath
			case .restoreFeatures:
                return .Icons.arrowDownCirclepath
			case .requestRefund:
				return .Icons.arrowCirclepathPlus
			case .rate:
                return .Icons.star
			case .joinDiscord:
                return .Icons.Brands.discord
			case .followGitHub:
                return .Icons.Brands.gitHub
			case .followMastodon:
                return .Icons.Brands.mastodon
			case .followTwitter:
                return .Icons.Brands.twitter
			}
		}
	}
}
