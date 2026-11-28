//
//  TwoFactorSettingsViewController.swift
//  Kurozora
//
//  Created by Khoren Katklian on 28/11/2026.
//  Copyright © 2026 Kurozora. All rights reserved.
//

import KurozoraKit
import UIKit

class TwoFactorSettingsViewController: SubSettingsViewController {
	// MARK: - Properties
	/// The current two-factor authentication state.
	private var state: State = (User.current?.attributes.twoFactorIsEnabled ?? false) ? .on : .off {
		didSet {
			self.tableView.reloadData()
		}
	}

	/// The recovery codes shown to the user.
	private var recoveryCodes: [String] = [] {
		didSet {
			self.tableView.reloadData()
		}
	}

	/// The sections shown for the current state.
	private var sections: [Section] {
		switch self.state {
		case .off:
			return [.turnOn]
		case .settingUp:
			return [.qrCode, .setup]
		case .on:
			return self.recoveryCodes.isEmpty ? [.manage, .turnOff] : [.recoveryCodes, .manage, .turnOff]
		}
	}

	// MARK: - Initializers
	init() {
		super.init(style: .insetGrouped)
		self.headerImage = .Icons.lock
		self.headerTitle = L10n.twoFactorAuthentication
		self.headerDescription = L10n.twoFactorHeaderDescription
	}

	@available(*, unavailable)
	required init?(coder: NSCoder) {
		fatalError("init(coder:) has not been implemented")
	}

	// MARK: - View
	override func viewDidLoad() {
		super.viewDidLoad()

		self.tableView.cellLayoutMarginsFollowReadableWidth = true
	}

	// MARK: - Functions
	/// Starts setting up two-factor authentication.
	private func turnOn() async {
		guard let identityConfirmation = await self.confirmIdentity(title: L10n.turnOnTwoFactor, actionTitle: L10n.turnOnTwoFactor) else { return }

		let request = switch identityConfirmation {
		case .password(let password):
			KService.enableTwoFactor(password: password)
		case .appleIDToken(let token):
			KService.enableTwoFactor(withAppleIDToken: token)
		case .passkey(let passkey):
			KService.enableTwoFactor(withPasskey: passkey)
		}

		guard
			let attributes = await self.perform(request.response),
			let setupKey = attributes.setupKey,
			let setupURL = attributes.setupURL
		else { return }

		self.state = .settingUp(setupKey: setupKey, setupURL: setupURL)
	}

	/// Finishes setting up two-factor authentication with a verification code.
	private func enterVerificationCode() async {
		guard let code = await self.presentVerificationCodeAlert() else { return }
		guard let attributes = await self.perform(KService.confirmTwoFactor(code: code).response) else { return }

		self.state = .on
		self.recoveryCodes = attributes.recoveryCodes ?? []
		await self.refreshProfile()
	}

	/// Shows the recovery codes.
	private func showRecoveryCodes() async {
		guard let identityConfirmation = await self.confirmIdentity(title: L10n.showRecoveryCodes, actionTitle: L10n.showRecoveryCodes) else { return }

		let request = switch identityConfirmation {
		case .password(let password):
			KService.twoFactorRecoveryCodes(password: password)
		case .appleIDToken(let token):
			KService.twoFactorRecoveryCodes(withAppleIDToken: token)
		case .passkey(let passkey):
			KService.twoFactorRecoveryCodes(withPasskey: passkey)
		}

		guard let attributes = await self.perform(request.response) else { return }
		self.recoveryCodes = attributes.recoveryCodes ?? []
	}

	/// Replaces the recovery codes and shows the new ones.
	private func regenerateRecoveryCodes() async {
		guard let identityConfirmation = await self.confirmIdentity(title: L10n.regenerateRecoveryCodes, actionTitle: L10n.regenerateRecoveryCodes) else { return }

		let request = switch identityConfirmation {
		case .password(let password):
			KService.regenerateTwoFactorRecoveryCodes(password: password)
		case .appleIDToken(let token):
			KService.regenerateTwoFactorRecoveryCodes(withAppleIDToken: token)
		case .passkey(let passkey):
			KService.regenerateTwoFactorRecoveryCodes(withPasskey: passkey)
		}

		guard let attributes = await self.perform(request.response) else { return }
		self.recoveryCodes = attributes.recoveryCodes ?? []
	}

	/// Turns off two-factor authentication.
	private func turnOff() async {
		guard let identityConfirmation = await self.confirmIdentity(title: L10n.turnOffTwoFactor, actionTitle: L10n.turnOffTwoFactor, actionStyle: .destructive) else { return }

		let request = switch identityConfirmation {
		case .password(let password):
			KService.disableTwoFactor(password: password)
		case .appleIDToken(let token):
			KService.disableTwoFactor(withAppleIDToken: token)
		case .passkey(let passkey):
			KService.disableTwoFactor(withPasskey: passkey)
		}

		do {
			_ = try await request.response()
			self.recoveryCodes = []
			self.state = .off
			await self.refreshProfile()
		} catch let error as APIError {
			self.presentAlertController(title: L10n.error, message: error.message)
		} catch {
			self.presentAlertController(title: L10n.error, message: error.localizedDescription)
		}
	}

	/// Returns the two-factor attributes of the given request.
	///
	/// - Parameter response: The request to perform.
	///
	/// - Returns: The two-factor attributes, or `nil` when the request fails.
	private func perform(_ response: () async throws -> TwoFactorAuthenticationResponse) async -> TwoFactorAuthentication.Attributes? {
		do {
			return try await response().data.first?.attributes
		} catch let error as APIError {
			self.presentAlertController(title: L10n.error, message: error.message)
		} catch {
			self.presentAlertController(title: L10n.error, message: error.localizedDescription)
		}

		return nil
	}

	/// Refreshes the signed-in user's details.
	private func refreshProfile() async {
		do {
			_ = try await KService.profileDetails().response()
		} catch {
			print("-----", error.localizedDescription)
		}
	}

	/// Asks for the code shown by the authenticator app.
	///
	/// - Returns: The verification code, or `nil` when the user cancels.
	private func presentVerificationCodeAlert() async -> String? {
		await withCheckedContinuation { continuation in
			let alertController = UIAlertController(title: L10n.enterVerificationCode, message: L10n.Onboarding.twoFactorSubheadlineTOTP, preferredStyle: .alert)

			alertController.addTextField { textField in
				textField.placeholder = L10n.Onboarding.twoFactorTOTPPlaceholder
				textField.keyboardType = .numberPad
				textField.textContentType = .oneTimeCode
			}

			alertController.addAction(UIAlertAction(title: L10n.Onboarding.twoFactorVerifyButton, style: .default) { [weak alertController] _ in
				let code = alertController?.textFields?.first?.text?.filter(\.isNumber) ?? ""
				continuation.resume(returning: code)
			})

			alertController.addAction(UIAlertAction(title: L10n.cancel, style: .cancel) { _ in
				continuation.resume(returning: nil)
			})

			self.present(alertController, animated: true)
		}
	}
}

// MARK: - KTableViewDataSource
extension TwoFactorSettingsViewController {
	override func registerCells(for tableView: UITableView) -> [UITableViewCell.Type] {
		return super.registerCells(for: tableView) + [
			SettingsCell.self,
			DestructiveSettingsCell.self,
			QRCodeTableViewCell.self
		]
	}
}

// MARK: - UITableViewDataSource
extension TwoFactorSettingsViewController {
	override func numberOfSections(in tableView: UITableView) -> Int {
		return self.sections.count + self.headerSectionOffset
	}

	override func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int {
		guard
			let contentSection = self.contentSection(for: section),
			let section = self.sections[safe: contentSection]
		else { return 1 }
		return self.rows(for: section).count
	}

	override func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
		if let headerCell = self.settingsHeaderCell(for: tableView, at: indexPath) {
			return headerCell
		}

		guard
			let contentSection = self.contentSection(for: indexPath.section),
			let section = self.sections[safe: contentSection],
			let row = self.rows(for: section)[safe: indexPath.row]
		else {
			return UITableViewCell()
		}

		switch row {
		case .qrCode(let setupURL):
			guard let cell = tableView.dequeueReusableCell(withIdentifier: QRCodeTableViewCell.self, for: indexPath) else {
				return UITableViewCell()
			}
			cell.configure(text: setupURL)
			return cell
		case .turnOff:
			guard let cell = tableView.dequeueReusableCell(withIdentifier: DestructiveSettingsCell.self, for: indexPath) else {
				return UITableViewCell()
			}
			cell.configure(title: L10n.turnOffTwoFactor, isEnabled: KNetworkManager.isConnected)
			return cell
		default:
			guard let cell = tableView.dequeueReusableCell(withIdentifier: SettingsCell.self, for: indexPath) else {
				return UITableViewCell()
			}
			cell.configure(title: row.title, detail: row.detail, isEnabled: KNetworkManager.isConnected)

			if row.isAction {
				cell.primaryLabel?.theme_textColor = KThemePicker.tintColor.rawValue
			}

			cell.primaryLabel?.font = row.usesMonospacedFont ? .monospacedSystemFont(ofSize: UIFont.labelFontSize, weight: .regular) : .preferredFont(forTextStyle: .body)
			cell.chevronImageView?.isHidden = true
			return cell
		}
	}

	override func tableView(_ tableView: UITableView, titleForHeaderInSection section: Int) -> String? {
		guard
			let contentSection = self.contentSection(for: section),
			self.sections[safe: contentSection] == .recoveryCodes
		else { return nil }
		return L10n.recoveryCodes
	}

	override func tableView(_ tableView: UITableView, titleForFooterInSection section: Int) -> String? {
		guard
			let contentSection = self.contentSection(for: section),
			let section = self.sections[safe: contentSection]
		else { return nil }

		switch section {
		case .turnOn:
			return L10n.twoFactorOffFooter
		case .setup:
			return L10n.twoFactorSetupFooter
		case .recoveryCodes:
			return L10n.recoveryCodesFooter
		case .manage:
			return L10n.twoFactorOnFooter
		case .qrCode, .turnOff:
			return nil
		}
	}
}

// MARK: - UITableViewDelegate
extension TwoFactorSettingsViewController {
	override func tableView(_ tableView: UITableView, didSelectRowAt indexPath: IndexPath) {
		tableView.deselectRow(at: indexPath, animated: true)

		guard
			let contentSection = self.contentSection(for: indexPath.section),
			let section = self.sections[safe: contentSection],
			let row = self.rows(for: section)[safe: indexPath.row]
		else { return }

		switch row {
		case .setUpInPasswords(let setupURL):
			guard let url = URL(string: "apple-" + setupURL) else { return }
			UIApplication.shared.open(url)
		case .setupKey(let setupKey):
			UIPasteboard.general.string = setupKey
		case .recoveryCode(let recoveryCode):
			UIPasteboard.general.string = recoveryCode
		case .copyRecoveryCodes:
			UIPasteboard.general.string = self.recoveryCodes.joined(separator: "\n")
		case .qrCode:
			break
		case .turnOn, .enterVerificationCode, .showRecoveryCodes, .regenerateRecoveryCodes, .turnOff:
			guard KNetworkManager.isConnected else { return }

			Task { [weak self] in
				guard let self = self else { return }

				switch row {
				case .turnOn:
					await self.turnOn()
				case .enterVerificationCode:
					await self.enterVerificationCode()
				case .showRecoveryCodes:
					await self.showRecoveryCodes()
				case .regenerateRecoveryCodes:
					await self.regenerateRecoveryCodes()
				case .turnOff:
					await self.turnOff()
				default:
					break
				}
			}
		}
	}
}

// MARK: - State, Sections and Rows
private extension TwoFactorSettingsViewController {
	/// The two-factor authentication states.
	enum State {
		/// Two-factor authentication is off.
		case off

		/// Two-factor authentication waits for its first verification code.
		case settingUp(setupKey: String, setupURL: String)

		/// Two-factor authentication is on.
		case on
	}

	/// The sections of the two-factor authentication settings.
	enum Section {
		/// The section that turns on two-factor authentication.
		case turnOn

		/// The section that shows the QR code of the setup key.
		case qrCode

		/// The section that finishes setting up two-factor authentication.
		case setup

		/// The section that lists the recovery codes.
		case recoveryCodes

		/// The section that shows or replaces the recovery codes.
		case manage

		/// The section that turns off two-factor authentication.
		case turnOff
	}

	/// The rows of the two-factor authentication settings.
	enum Row {
		/// The row that turns on two-factor authentication.
		case turnOn

		/// The row that shows the QR code of the setup link.
		case qrCode(String)

		/// The row that adds the setup link to the Passwords app.
		case setUpInPasswords(String)

		/// The row that shows the setup key.
		case setupKey(String)

		/// The row that asks for the first verification code.
		case enterVerificationCode

		/// The row that shows a recovery code.
		case recoveryCode(String)

		/// The row that copies the recovery codes.
		case copyRecoveryCodes

		/// The row that shows the recovery codes.
		case showRecoveryCodes

		/// The row that replaces the recovery codes.
		case regenerateRecoveryCodes

		/// The row that turns off two-factor authentication.
		case turnOff

		/// The title of the row.
		var title: String {
			switch self {
			case .turnOn:
				return L10n.turnOnTwoFactor
			case .qrCode:
				return ""
			case .setUpInPasswords:
				return L10n.setUpInPasswords
			case .setupKey:
				return L10n.setupKey
			case .enterVerificationCode:
				return L10n.enterVerificationCode
			case .recoveryCode(let recoveryCode):
				return recoveryCode
			case .copyRecoveryCodes:
				return L10n.copyRecoveryCodes
			case .showRecoveryCodes:
				return L10n.showRecoveryCodes
			case .regenerateRecoveryCodes:
				return L10n.regenerateRecoveryCodes
			case .turnOff:
				return L10n.turnOffTwoFactor
			}
		}

		/// The detail of the row.
		var detail: String? {
			switch self {
			case .setupKey(let setupKey):
				return setupKey
			default:
				return nil
			}
		}

		/// Whether the row performs an action.
		var isAction: Bool {
			switch self {
			case .turnOn, .setUpInPasswords, .enterVerificationCode, .copyRecoveryCodes, .showRecoveryCodes, .regenerateRecoveryCodes:
				return true
			case .qrCode, .setupKey, .recoveryCode, .turnOff:
				return false
			}
		}

		/// Whether the row's title is a code.
		var usesMonospacedFont: Bool {
			switch self {
			case .recoveryCode:
				return true
			default:
				return false
			}
		}
	}

	/// Returns the rows of the given section.
	///
	/// - Parameter section: The section whose rows are returned.
	///
	/// - Returns: The rows of the section.
	func rows(for section: Section) -> [Row] {
		switch section {
		case .turnOn:
			return [.turnOn]
		case .qrCode:
			guard case .settingUp(_, let setupURL) = self.state else { return [] }
			return [.qrCode(setupURL)]
		case .setup:
			guard case .settingUp(let setupKey, let setupURL) = self.state else { return [] }
			return [.setUpInPasswords(setupURL), .setupKey(setupKey), .enterVerificationCode]
		case .recoveryCodes:
			return self.recoveryCodes.map { .recoveryCode($0) } + [.copyRecoveryCodes]
		case .manage:
			return self.recoveryCodes.isEmpty ? [.showRecoveryCodes] : [.regenerateRecoveryCodes]
		case .turnOff:
			return [.turnOff]
		}
	}
}
