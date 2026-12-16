//
//  SettingsTableViewController.swift
//  Kurozora
//
//  Created by Khoren Katklian on 21/04/2018.
//  Copyright © 2018 Kurozora. All rights reserved.
//

import KurozoraKit
import UIKit

class SettingsTableViewController: KTableViewController, TypedSegueHandling {
	// MARK: - Enums
	enum SegueIdentifiers: String, SegueIdentifier {
		case accountSegue
		case switchAccountSegue
		case contributionsSegue
		case emailVerificationSegue
		case keysSegue
		case syncScenariosSegue
		case themeLabSegue
		case browserSegue
		case displaySegue
		case gesturesSegue
		case iconSegue
		case librarySegue
		case mediaSegue
		case musicSegue
		case lowDataModeSegue
		case motionSegue
		case themeSegue
		case notificationSegue
		case remindersSegue
		case soundSegue
		case biometricsSegue
		case privacySegue
		case subscriptionSegue
		case cacheSegue
		case tipJarSegue
		case requestRefundSegue
	}

	// MARK: - Views
	private var closeBarButtonItem: UIBarButtonItem!

	// MARK: - Properties
	var settingsSection: [Section] {
		return Section.all
	}

	/// The rows shown in the given section.
	///
	/// - Parameter section: The section to list.
	///
	/// - Returns: The section's rows.
	func rows(for section: Section) -> [Row] {
		return section.rowsValue
	}

	/// Whether the given row accepts selection.
	///
	/// - Parameter row: The row to check.
	///
	/// - Returns: `true` when the row is available.
	func isEnabled(_ row: Row) -> Bool {
		return true
	}

	private var selectedIndexPath: IndexPath?

	// Refresh control
	var _prefersRefreshControlDisabled = false {
		didSet {
			self.setNeedsRefreshControlAppearanceUpdate()
		}
	}

	override var prefersRefreshControlDisabled: Bool {
		return self._prefersRefreshControlDisabled
	}

	// Activity indicator
	var _prefersActivityIndicatorHidden = false {
		didSet {
			self.setNeedsActivityIndicatorAppearanceUpdate()
		}
	}

	override var prefersActivityIndicatorHidden: Bool {
		return self._prefersActivityIndicatorHidden
	}

	// MARK: - Initializers
	init() {
		super.init(style: .insetGrouped)
	}

	@available(*, unavailable)
	required init?(coder: NSCoder) {
		fatalError("init(coder:) has not been implemented")
	}

	// MARK: - View
	override func themeWillReload() {
		super.themeWillReload()

		Task { @MainActor [weak self] in
			guard let self = self else { return }
			self.configureTableView()
		}
	}

	override func viewWillReload() {
		super.viewWillReload()

		Task { @MainActor [weak self] in
			guard let self = self else { return }
			self.tableView.reloadData()
		}
	}

	override func viewDidLoad() {
		super.viewDidLoad()

		self.title = L10n.settings

		// Stop activity indicator and disable refresh control
		self._prefersActivityIndicatorHidden = true
		self._prefersRefreshControlDisabled = true

		self.configureView()
	}

	override func viewDidAppear(_ animated: Bool) {
		super.viewDidAppear(animated)

		if self.selectedIndexPath == nil {
			if #available(iOS 26.0, macOS 26.0, tvOS 26.0, visionOS 26.0, watchOS 26.0, *), !UIDevice.isPhone {
				guard let sectionIndex = self.settingsSection.firstIndex(of: .general) else { return }
				guard let section = self.settingsSection[safe: sectionIndex] else { return }
				guard let rowIndex = self.rows(for: section).firstIndex(of: .displayBlindness) else { return }

				let indexPath = IndexPath(row: rowIndex, section: sectionIndex)
				self.tableView(self.tableView, didSelectRowAt: indexPath)
			}
		}
	}

	private func configureView() {
		self.configureNavigationItems()
		self.configureTableView()
	}

	private func configureTableView() {
		if #available(iOS 26.0, macOS 26.0, tvOS 26.0, visionOS 26.0, watchOS 26.0, *), !UIDevice.isPhone {
			self.clearsSelectionOnViewWillAppear = false
			self.view.theme_backgroundColor = nil
			self.view.backgroundColor = .clear
			self.tableView.theme_backgroundColor = nil
			self.tableView.backgroundColor = .clear
			self.tableView.theme_separatorColor = nil
			self.tableView.separatorColor = .clear
		}
	}

	/// Configures the close bar button item.
	private func configureCloseBarButtonItem() {
		self.closeBarButtonItem = UIBarButtonItem(systemItem: .close, primaryAction: UIAction { [weak self] _ in
			guard let self = self else { return }
			self.dismiss(animated: true, completion: nil)
		})
		self.navigationItem.leftBarButtonItem = self.closeBarButtonItem
	}

	/// Configures the navigation items.
	private func configureNavigationItems() {
		self.configureCloseBarButtonItem()
	}

	// MARK: - Segue
	override func makeDestination(for identifier: any SegueIdentifier) -> UIViewController? {
		guard let identifier = identifier as? SegueIdentifiers else { return nil }

		switch identifier {
		case .accountSegue: return AccountTableViewController()
		case .switchAccountSegue: return SwitchAccountsTableViewController()
		case .contributionsSegue: return ContributionsViewController.hasMoreThanYourContributions ? ContributionsViewController() : YourContributionsViewController()
		case .emailVerificationSegue: return EmailVerificationSettingsViewController()
		case .keysSegue: return DebugSettingsTableViewController()
		case .syncScenariosSegue:
			#if DEBUG
			return LibrarySyncScenariosViewController()
			#else
			return nil
			#endif
		case .themeLabSegue:
			#if DEBUG
			return ThemeLabViewController()
			#else
			return nil
			#endif
		case .cacheSegue: return CacheSettingsTableViewController()
		case .browserSegue: return BrowserSettingsTableViewController()
		case .displaySegue: return DisplaySettingsTableViewController()
		case .gesturesSegue: return GesturesSettingsViewController()
		case .iconSegue: return ManageIconTableViewController()
		case .librarySegue: return LibrarySettingsViewController()
		case .mediaSegue: return MediaSettingsViewController()
		case .musicSegue: return MusicSettingsViewController()
		case .lowDataModeSegue: return LowDataModeSettingsViewController()
		case .motionSegue: return MotionSettingsViewController()
		case .themeSegue: return ManageThemesCollectionViewController()
		case .notificationSegue: return NotificationsSettingsViewController()
		case .remindersSegue: return RemindersSettingsViewController()
		case .soundSegue: return SoundSettingsViewController()
		case .biometricsSegue: return AuthenticationSettingsViewController()
		case .privacySegue: return PrivacySettingsViewController()
		case .subscriptionSegue: return SubscriptionCollectionViewController()
		case .tipJarSegue: return TipJarCollectionViewController()
		case .requestRefundSegue: return RequestRefundTableViewController()
		}
	}

	override func prepare(for identifier: any SegueIdentifier, destination: UIViewController, sender: Any?) {
		guard let identifier = identifier as? SegueIdentifiers else { return }

		switch identifier {
		case .accountSegue, .switchAccountSegue, .contributionsSegue, .emailVerificationSegue, .keysSegue, .syncScenariosSegue, .themeLabSegue,
		     .browserSegue, .displaySegue, .gesturesSegue, .iconSegue,
		     .librarySegue, .mediaSegue, .musicSegue, .lowDataModeSegue, .motionSegue, .themeSegue,
		     .notificationSegue, .remindersSegue, .soundSegue,
		     .biometricsSegue, .privacySegue,
		     .subscriptionSegue, .tipJarSegue, .requestRefundSegue:
			return
		case .cacheSegue:
			guard let cacheSettingsTableViewController = destination as? CacheSettingsTableViewController else { return }
			cacheSettingsTableViewController.onCacheCleared = { [weak self] in
				guard let self = self else { return }
				self.tableView.reloadData()
			}
		}
	}
}

// MARK: - UITableViewDataSource
extension SettingsTableViewController {
	override func numberOfSections(in tableView: UITableView) -> Int {
		return self.settingsSection.count
	}

	override func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int {
		return self.rows(for: self.settingsSection[section]).count
	}

	override func tableView(_ tableView: UITableView, titleForHeaderInSection section: Int) -> String? {
		let section = self.settingsSection[section]
		return section == .about || section == .emailVerification ? nil : section.stringValue
	}

	override func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
		var identifier = SettingsCell.self
		let settingsRow = self.rows(for: self.settingsSection[indexPath.section])[safe: indexPath.row]

		switch settingsRow {
		case .account:
			identifier = AccountSettingsCell.self
		default: break
		}

		guard let settingsCell = tableView.dequeueReusableCell(withIdentifier: identifier, for: indexPath) else {
			fatalError("Cannot dequeue cell with reuse identifier \(identifier.reuseID)")
		}
		settingsCell.configure(using: settingsRow, isEnabled: settingsRow.map { self.isEnabled($0) } ?? true)

		if #available(iOS 26.0, macOS 26.0, tvOS 26.0, visionOS 26.0, watchOS 26.0, *), !UIDevice.isPhone {
			settingsCell.contentView.theme_backgroundColor = nil
			settingsCell.contentView.backgroundColor = .clear
			settingsCell.selectedView?.theme_backgroundColor = nil
			settingsCell.selectedView?.backgroundColor = .clear
			settingsCell.chevronImageView?.isHidden = true
			settingsCell.selectionStyle = .none
			settingsCell.selectedView?.layerCornerRadius = (settingsCell.selectedView?.frame.height ?? 44) / 2
		}

		return settingsCell
	}

	override func tableView(_ tableView: UITableView, titleForFooterInSection section: Int) -> String? {
		switch self.settingsSection[section] {
		case .about:
			return L10n.appCreditFooter("\(Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") ?? "1.0.0")", "\(Bundle.main.object(forInfoDictionaryKey: kCFBundleVersionKey as String) ?? "0")")
		default:
			return nil
		}
	}
}

// MARK: - UITableViewDelegate
extension SettingsTableViewController {
	override func tableView(_ tableView: UITableView, shouldHighlightRowAt indexPath: IndexPath) -> Bool {
		guard let sectionRow = self.rows(for: self.settingsSection[indexPath.section])[safe: indexPath.row] else { return false }

		return self.isEnabled(sectionRow)
	}

	override func tableView(_ tableView: UITableView, willDisplayHeaderView view: UIView, forSection section: Int) {
		if let headerView = view as? UITableViewHeaderFooterView {
			headerView.textLabel?.font = .systemFont(ofSize: 15)
			headerView.textLabel?.theme_textColor = KThemePicker.tableViewCellSubTextColor.rawValue
		}
	}

	override func tableView(_ tableView: UITableView, willDisplayFooterView view: UIView, forSection section: Int) {
		if let footerView = view as? UITableViewHeaderFooterView {
			footerView.textLabel?.theme_textColor = KThemePicker.subTextColor.rawValue
		}
	}

	override func tableView(_ tableView: UITableView, didHighlightRowAt indexPath: IndexPath) {
		if let settingsCell = tableView.cellForRow(at: indexPath) as? SettingsCell {
			if #available(iOS 26.0, macOS 26.0, tvOS 26.0, visionOS 26.0, watchOS 26.0, *), !UIDevice.isPhone {
				settingsCell.selectedView?.theme_backgroundColor = KThemePicker.tintColor.rawValue
				settingsCell.primaryLabel?.theme_textColor = KThemePicker.tintedButtonTextColor.rawValue
				settingsCell.secondaryLabel?.theme_textColor = KThemePicker.tintedButtonTextColor.rawValue
				settingsCell.detailLabel?.theme_textColor = KThemePicker.tintedButtonTextColor.rawValue
			} else {
				settingsCell.selectedView?.theme_backgroundColor = KThemePicker.tableViewCellSelectedBackgroundColor.rawValue
				settingsCell.chevronImageView?.theme_tintColor = KThemePicker.tableViewCellSelectedChevronColor.rawValue

				settingsCell.primaryLabel?.theme_textColor = KThemePicker.tableViewCellSelectedTitleTextColor.rawValue
				settingsCell.secondaryLabel?.theme_textColor = KThemePicker.tableViewCellSelectedSubTextColor.rawValue
				settingsCell.detailLabel?.theme_textColor = KThemePicker.tableViewCellSelectedSubTextColor.rawValue
			}
		}
	}

	override func tableView(_ tableView: UITableView, didUnhighlightRowAt indexPath: IndexPath) {
		if let settingsCell = tableView.cellForRow(at: indexPath) as? SettingsCell {
			if #available(iOS 26.0, macOS 26.0, tvOS 26.0, visionOS 26.0, watchOS 26.0, *), !UIDevice.isPhone {
				settingsCell.selectedView?.theme_backgroundColor = nil
				settingsCell.selectedView?.backgroundColor = .clear
			} else {
				settingsCell.selectedView?.theme_backgroundColor = KThemePicker.tableViewCellBackgroundColor.rawValue
				settingsCell.chevronImageView?.theme_tintColor = KThemePicker.tableViewCellChevronColor.rawValue
			}

			settingsCell.primaryLabel?.theme_textColor = KThemePicker.tableViewCellTitleTextColor.rawValue
			settingsCell.secondaryLabel?.theme_textColor = KThemePicker.tableViewCellSubTextColor.rawValue
			settingsCell.detailLabel?.theme_textColor = KThemePicker.tableViewCellSubTextColor.rawValue
		}
	}

	override func tableView(_ tableView: UITableView, didDeselectRowAt indexPath: IndexPath) {
		if #available(iOS 26.0, macOS 26.0, tvOS 26.0, visionOS 26.0, watchOS 26.0, *), !UIDevice.isPhone {
			guard let settingsCell = tableView.cellForRow(at: indexPath) as? SettingsCell else { return }
			settingsCell.selectedView?.theme_backgroundColor = nil
			settingsCell.selectedView?.backgroundColor = .clear
			settingsCell.primaryLabel?.theme_textColor = KThemePicker.tableViewCellTitleTextColor.rawValue
			settingsCell.secondaryLabel?.theme_textColor = KThemePicker.tableViewCellSubTextColor.rawValue
			settingsCell.detailLabel?.theme_textColor = KThemePicker.tableViewCellSubTextColor.rawValue
		}
	}

	override func tableView(_ tableView: UITableView, didSelectRowAt indexPath: IndexPath) {
		let sectionRow = self.rows(for: self.settingsSection[indexPath.section])[indexPath.row]

		if #available(iOS 26.0, macOS 26.0, tvOS 26.0, visionOS 26.0, watchOS 26.0, *), !UIDevice.isPhone {
			if let previousIndexPath = self.selectedIndexPath, previousIndexPath != indexPath {
				self.tableView(tableView, didDeselectRowAt: previousIndexPath)
			}

			self.selectedIndexPath = indexPath

			if let settingsCell = tableView.cellForRow(at: indexPath) as? SettingsCell {
				settingsCell.selectedView?.theme_backgroundColor = KThemePicker.tintColor.rawValue
				settingsCell.primaryLabel?.theme_textColor = KThemePicker.tintedButtonTextColor.rawValue
				settingsCell.secondaryLabel?.theme_textColor = KThemePicker.tintedButtonTextColor.rawValue
				settingsCell.detailLabel?.theme_textColor = KThemePicker.tintedButtonTextColor.rawValue
			}
		}

		switch sectionRow {
		case .switchAccount, .contributions, .confirmEmail,
		     .keychain, .syncScenarios, .themeLab,
		     .browser, .cache, .displayBlindness, .gestures, .icon, .library, .media, .music, .lowDataMode, .motion, .theme,
		     .soundsAndHaptics, .reminder,
		     .biometrics, .privacy,
		     .unlockFeatures, .tipjar, .requestRefund:
			guard let segueID = sectionRow.segueIdentifier else { return }
			self.showSecondary(segueID, sender: nil)
		case .account, .notifications:
			guard let segueID = sectionRow.segueIdentifier else { return }
			self.authAndSegue(to: segueID)
		case .signalSticker:
			UIApplication.shared.open(KService.signalStickerURL)
		case .telegramSticker:
			UIApplication.shared.open(KService.telegramStickerURL)
		case .whatsAppSticker:
			let context = self.view.window?.windowScene.flatMap { NavigationContext(scene: $0) }

			Task { @MainActor [weak self] in
				await WhatsAppStickerInstaller.shared.install(on: context, presenter: self)
			}
		case .manageSubscriptions:
			Task { [weak self] in
				await Store.shared.manageSubscriptions(in: self?.view.window?.windowScene)
			}
		case .restoreFeatures:
			Task { [weak self] in
				guard let self = self else { return }
				guard await WorkflowController.shared.isSignedIn(on: self) else { return }
				await Store.shared.restore()
			}
		case .rate:
			guard let rateURL = URL.rateURL else { return }
			UIApplication.shared.open(rateURL)
		case .joinDiscord:
			UIApplication.shared.kOpen(.discordPageURL)
		case .followGitHub:
			UIApplication.shared.kOpen(.gitHubPageURL)
		case .followMastodon:
			UIApplication.shared.kOpen(.mastodonPageURL)
		case .followTwitter:
			UIApplication.shared.kOpen(.twitterPageURL, deepLink: .twitterPageDeepLink)
		}
	}

	/// Authenticate user and perform segue.
	///
	/// - Parameter identifier: The segue identifier.
	private func authAndSegue(to identifier: SegueIdentifiers) {
		Task {
			let signedIn = await WorkflowController.shared.isSignedIn(on: self)
			guard signedIn else { return }
			self.showSecondary(identifier, sender: nil)
		}
	}
}

// MARK: - KTableViewDataSource
extension SettingsTableViewController {
	override func registerCells(for tableView: UITableView) -> [UITableViewCell.Type] {
		return [
			AccountSettingsCell.self,
			SettingsCell.self
		]
	}
}
