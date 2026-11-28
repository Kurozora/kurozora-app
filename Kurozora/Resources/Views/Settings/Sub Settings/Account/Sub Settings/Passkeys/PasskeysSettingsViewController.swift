//
//  PasskeysSettingsViewController.swift
//  Kurozora
//
//  Created by Khoren Katklian on 28/11/2026.
//  Copyright © 2026 Kurozora. All rights reserved.
//

import KurozoraKit
import UIKit

class PasskeysSettingsViewController: SubSettingsViewController {
	// MARK: - Properties
	/// The user's passkeys, newest first.
	private var passkeys: [Passkey] {
		didSet {
			self.tableView.reloadData()
		}
	}

	/// The formatter of the dates shown below each passkey.
	private let relativeDateFormatter: RelativeDateTimeFormatter = {
		let formatter = RelativeDateTimeFormatter()
		formatter.locale = LanguageManager.shared.locale
		return formatter
	}()

	// MARK: - Initializers
	/// Creates the passkeys settings with the given passkeys.
	///
	/// - Parameter passkeys: The user's passkeys, newest first.
	init(passkeys: [Passkey]) {
		self.passkeys = passkeys
		super.init(style: .insetGrouped)
		self.headerImage = .Icons.personBadgeKeyFill
		self.headerTitle = L10n.passkeys
		self.headerDescription = L10n.passkeysHeaderDescription
	}

	@available(*, unavailable)
	required init?(coder: NSCoder) {
		fatalError("init(coder:) has not been implemented")
	}

	// MARK: - View
	override func viewDidLoad() {
		super.viewDidLoad()

		self.tableView.cellLayoutMarginsFollowReadableWidth = true

		self.navigationItem.rightBarButtonItem = UIBarButtonItem(barButtonSystemItem: .add, target: self, action: #selector(self.addBarButtonItemPressed(_:)))
	}

	// MARK: - Functions
	/// Adds a passkey to the user's account.
	private func addPasskey() async {
		guard KNetworkManager.isConnected else { return }

		guard let identityConfirmation = await self.confirmIdentity(title: L10n.addPasskey, actionTitle: L10n.continue) else { return }

		let optionsRequest = switch identityConfirmation {
		case .password(let password):
			KService.passkeyRegistrationOptions(password: password)
		case .appleIDToken(let token):
			KService.passkeyRegistrationOptions(withAppleIDToken: token)
		case .passkey(let passkey):
			KService.passkeyRegistrationOptions(withPasskey: passkey)
		}

		do {
			let options = try await optionsRequest.response().data.first?.attributes
			guard let registration = try await PasskeyRegistrationRequester().registration(with: options, presentingFrom: self) else { return }

			let addedPasskeys = try await KService.addPasskey(registration, named: L10n.passkeyName).response().data
			self.passkeys = addedPasskeys + self.passkeys
			await self.refreshProfile()
		} catch let error as APIError {
			self.presentAlertController(title: L10n.error, message: error.message)
		} catch {
			self.presentAlertController(title: L10n.error, message: error.localizedDescription)
		}
	}

	/// Removes the given passkey from the user's account.
	///
	/// - Parameter passkey: The passkey to remove.
	private func removePasskey(_ passkey: Passkey) async {
		guard let identityConfirmation = await self.confirmIdentity(title: L10n.removePasskey, actionTitle: L10n.remove, actionStyle: .destructive) else { return }

		let request = switch identityConfirmation {
		case .password(let password):
			KService.deletePasskey(passkey, password: password)
		case .appleIDToken(let token):
			KService.deletePasskey(passkey, withAppleIDToken: token)
		case .passkey(let assertion):
			KService.deletePasskey(passkey, withPasskey: assertion)
		}

		do {
			_ = try await request.response()
			self.passkeys.removeAll { $0.id == passkey.id }
			await self.refreshProfile()
		} catch let error as APIError {
			self.presentAlertController(title: L10n.error, message: error.message)
		} catch {
			self.presentAlertController(title: L10n.error, message: error.localizedDescription)
		}
	}

	/// Refreshes the signed-in user's details.
	private func refreshProfile() async {
		do {
			_ = try await KService.profileDetails().response()
		} catch {
			print("-----", error.localizedDescription)
		}
	}

	/// Returns the dates shown below the given passkey.
	///
	/// - Parameter passkey: The passkey whose dates are returned.
	///
	/// - Returns: When the passkey was added and last used.
	private func subtitle(for passkey: Passkey) -> String? {
		let now = Date()
		var dates: [String] = []

		if let createdAt = passkey.attributes.createdAt {
			dates.append(L10n.passkeyAdded(self.relativeDateFormatter.localizedString(for: createdAt, relativeTo: now)))
		}

		if let lastUsedAt = passkey.attributes.lastUsedAt {
			dates.append(L10n.passkeyLastUsed(self.relativeDateFormatter.localizedString(for: lastUsedAt, relativeTo: now)))
		}

		return dates.isEmpty ? nil : dates.joined(separator: "\n")
	}

	// MARK: - Actions
	@objc private func addBarButtonItemPressed(_ sender: UIBarButtonItem) {
		Task { [weak self] in
			guard let self = self else { return }
			await self.addPasskey()
		}
	}
}

// MARK: - KTableViewDataSource
extension PasskeysSettingsViewController {
	override func registerCells(for tableView: UITableView) -> [UITableViewCell.Type] {
		return super.registerCells(for: tableView) + [SettingsCell.self, SubtitleSettingsCell.self]
	}
}

// MARK: - UITableViewDataSource
extension PasskeysSettingsViewController {
	override func numberOfSections(in tableView: UITableView) -> Int {
		return Section.allCases.count + self.headerSectionOffset
	}

	override func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int {
		guard
			let contentSection = self.contentSection(for: section),
			let section = Section(rawValue: contentSection)
		else { return 1 }

		switch section {
		case .passkeys:
			return max(self.passkeys.count, 1)
		}
	}

	override func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
		if let headerCell = self.settingsHeaderCell(for: tableView, at: indexPath) {
			return headerCell
		}

		guard
			let contentSection = self.contentSection(for: indexPath.section),
			let section = Section(rawValue: contentSection)
		else {
			return UITableViewCell()
		}

		let passkey = section == .passkeys ? self.passkeys[safe: indexPath.row] : nil
		let identifier = passkey == nil ? SettingsCell.self : SubtitleSettingsCell.self

		guard let cell = tableView.dequeueReusableCell(withIdentifier: identifier, for: indexPath) else {
			return UITableViewCell()
		}

		if let passkey {
			cell.configure(title: passkey.attributes.name, subtitle: self.subtitle(for: passkey), isEnabled: KNetworkManager.isConnected)
		} else {
			cell.configure(title: L10n.noPasskeys, isEnabled: false)
		}

		cell.chevronImageView?.isHidden = true
		return cell
	}
}

// MARK: - UITableViewDelegate
extension PasskeysSettingsViewController {
	override func tableView(_ tableView: UITableView, didSelectRowAt indexPath: IndexPath) {
		tableView.deselectRow(at: indexPath, animated: true)

		guard
			KNetworkManager.isConnected,
			let contentSection = self.contentSection(for: indexPath.section),
			let section = Section(rawValue: contentSection)
		else { return }

		switch section {
		case .passkeys:
			guard let passkey = self.passkeys[safe: indexPath.row] else { return }

			Task { [weak self] in
				guard let self = self else { return }
				await self.removePasskey(passkey)
			}
		}
	}

	override func tableView(_ tableView: UITableView, trailingSwipeActionsConfigurationForRowAt indexPath: IndexPath) -> UISwipeActionsConfiguration? {
		guard
			KNetworkManager.isConnected,
			let contentSection = self.contentSection(for: indexPath.section),
			Section(rawValue: contentSection) == .passkeys,
			let passkey = self.passkeys[safe: indexPath.row]
		else { return nil }

		let removeAction = UIContextualAction(style: .destructive, title: L10n.remove) { [weak self] _, _, completionHandler in
			guard let self = self else {
				completionHandler(false)
				return
			}

			Task {
				await self.removePasskey(passkey)
				completionHandler(true)
			}
		}

		return UISwipeActionsConfiguration(actions: [removeAction])
	}
}

// MARK: - Section
private extension PasskeysSettingsViewController {
	enum Section: Int, CaseIterable {
		/// The section that lists the passkeys.
		case passkeys = 0
	}
}
