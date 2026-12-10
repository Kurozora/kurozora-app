//
//  FamilySettingsViewController.swift
//  Kurozora
//
//  Created by Khoren Katklian on 10/12/2026.
//  Copyright © 2026 Kurozora. All rights reserved.
//

import KurozoraKit
import UIKit

class FamilySettingsViewController: SubSettingsViewController {
	// MARK: - Properties
	/// The most child accounts a family can have.
	static let maximumChildren = 6

	/// The user's child accounts.
	private var childAccounts: [User]

	/// The email address of the account to invite.
	private var invitationEmailAddress = ""

	/// Whether an invitation is being sent.
	private var isSendingInvitation = false {
		didSet {
			self.updateSendInvitationRow()
			self.updateActivityIndicator()
		}
	}

	/// Whether a child account is being disconnected.
	private var isDisconnecting = false {
		didSet {
			self.updateActivityIndicator()
		}
	}

	/// The activity indicator shown while a request runs.
	private let activityIndicatorBarButtonItem: UIBarButtonItem = {
		let activityIndicatorView = UIActivityIndicatorView(style: .medium)
		activityIndicatorView.startAnimating()
		return UIBarButtonItem(customView: activityIndicatorView)
	}()

	/// Whether the family can add another child account.
	private var canAddChildren: Bool {
		return self.childAccounts.count < Self.maximumChildren
	}

	// MARK: - Initializers
	/// Creates the family settings with the given child accounts.
	///
	/// - Parameter children: The user's child accounts.
	init(children: [User]) {
		self.childAccounts = children
		super.init(style: .insetGrouped)
		self.headerImage = .Icons.person3Fill
		self.headerTitle = L10n.family
		self.headerDescription = L10n.familyHeaderDescription
	}

	@available(*, unavailable)
	required init?(coder: NSCoder) {
		fatalError("init(coder:) has not been implemented")
	}

	// MARK: - View
	override func viewDidLoad() {
		super.viewDidLoad()

		self.tableView.cellLayoutMarginsFollowReadableWidth = true
		self.tableView.keyboardDismissMode = .interactive
		self.tableView.estimatedSectionHeaderHeight = 0
		self.tableView.estimatedSectionFooterHeight = 0
	}

	// MARK: - Functions
	/// Disconnects the given child account from the signed-in user's family once they confirm it's them.
	///
	/// - Parameters:
	///    - child: The child account to disconnect.
	///    - viewController: The view controller that presents the confirmation.
	///    - setDisconnecting: Called with whether the request is running.
	///
	/// - Returns: Whether the child account was disconnected.
	static func disconnect(_ child: User, presentingFrom viewController: UIViewController, setDisconnecting: (Bool) -> Void) async -> Bool {
		let username = child.attributes.username

		guard let identityConfirmation = await viewController.confirmIdentity(
			title: L10n.disconnectChildAccount,
			message: L10n.disconnectChildAccountConfirmation(username),
			appleMessage: L10n.disconnectChildAccountAppleConfirmation(username),
			passkeyMessage: L10n.disconnectChildAccountPasskeyConfirmation(username),
			actionTitle: L10n.disconnect
		) else { return false }

		let userIdentity = UserIdentity(id: child.id)
		let request = switch identityConfirmation {
		case .password(let password):
			KService.disconnectChildAccount(userIdentity, password: password)
		case .appleIDToken(let token):
			KService.disconnectChildAccount(userIdentity, withAppleIDToken: token)
		case .passkey(let passkey):
			KService.disconnectChildAccount(userIdentity, withPasskey: passkey)
		}

		setDisconnecting(true)
		defer { setDisconnecting(false) }

		do {
			_ = try await request.response()
			return true
		} catch let error as APIError {
			viewController.presentAlertController(title: L10n.error, message: error.message)
		} catch {
			viewController.presentAlertController(title: L10n.error, message: error.localizedDescription)
		}

		return false
	}

	/// Sends a family invitation to the entered email address.
	private func sendInvitation() async {
		let emailAddress = self.invitationEmailAddress.trimmingCharacters(in: .whitespacesAndNewlines)
		guard emailAddress.isValidEmail, !self.isSendingInvitation, KNetworkManager.isConnected else { return }

		self.view.endEditing(true)
		self.isSendingInvitation = true
		defer { self.isSendingInvitation = false }

		do {
			_ = try await KService.inviteToFamily(emailAddress: emailAddress).response()
			self.invitationEmailAddress = ""
			self.emailTextField?.text = ""
			self.presentAlertController(title: L10n.invitationSent, message: L10n.invitationSentMessage)
		} catch let error as APIError {
			self.presentAlertController(title: L10n.error, message: error.message)
		} catch {
			self.presentAlertController(title: L10n.error, message: error.localizedDescription)
		}
	}

	/// Opens the form that creates a child account.
	private func showCreateChildAccount() {
		let signUpTableViewController = SignUpTableViewController()
		signUpTableViewController.familyChildCount = self.childAccounts.count
		signUpTableViewController.onChildAccountCreated = { [weak self] child in
			guard let self = self else { return }
			self.updateChildren(self.childAccounts + [child])
		}
		self.show(signUpTableViewController, sender: nil)
	}

	/// Opens the settings of the given child account.
	///
	/// - Parameter child: The child account whose settings are opened.
	private func showSettings(of child: User) {
		let childAccountSettingsViewController = ChildAccountSettingsViewController(child: child)
		childAccountSettingsViewController.onUpdate = { [weak self] child in
			guard let self = self, let index = self.childAccounts.firstIndex(of: child) else { return }
			self.childAccounts[index] = child

			if let section = self.tableSection(for: .children) {
				self.tableView.reconfigureRows(at: [IndexPath(row: index, section: section)])
			}
		}
		childAccountSettingsViewController.onDisconnect = { [weak self] child in
			guard let self = self else { return }
			self.updateChildren(self.childAccounts.filter { $0 != child })
		}
		self.show(childAccountSettingsViewController, sender: nil)
	}

	/// Disconnects the given child account and removes it from the list.
	///
	/// - Parameter child: The child account to disconnect.
	///
	/// - Returns: Whether the child account was disconnected.
	private func disconnect(_ child: User) async -> Bool {
		guard await Self.disconnect(child, presentingFrom: self, setDisconnecting: { self.isDisconnecting = $0 }) else { return false }

		self.updateChildren(self.childAccounts.filter { $0 != child })
		return true
	}

	/// Shows the given child accounts.
	///
	/// - Parameter children: The user's child accounts.
	private func updateChildren(_ children: [User]) {
		let previousChildren = self.childAccounts
		let couldAddChildren = self.canAddChildren
		self.childAccounts = children

		guard let childrenSection = self.tableSection(for: .children) else { return }

		let removedRows = previousChildren.indices
			.filter { !children.contains(previousChildren[$0]) }
			.map { IndexPath(row: $0, section: childrenSection) }
		let insertedRows = children.indices
			.filter { !previousChildren.contains(children[$0]) }
			.map { IndexPath(row: $0, section: childrenSection) }
		let changedSections = couldAddChildren == self.canAddChildren ? IndexSet() : IndexSet([Section.invite, Section.create].compactMap { self.tableSection(for: $0) })

		self.tableView.performBatchUpdates {
			self.tableView.deleteRows(at: removedRows, with: .fade)
			self.tableView.insertRows(at: insertedRows, with: .fade)
			self.tableView.reloadSections(changedSections, with: .fade)
		}
	}

	/// Shows the activity indicator while a request runs.
	private func updateActivityIndicator() {
		let isWorking = self.isSendingInvitation || self.isDisconnecting

		self.navigationItem.rightBarButtonItem = isWorking ? self.activityIndicatorBarButtonItem : nil
		self.navigationItem.hidesBackButton = isWorking
		self.tableView.isUserInteractionEnabled = !isWorking
	}

	/// Updates whether the send invitation row can be pressed.
	private func updateSendInvitationRow() {
		guard
			let section = self.tableSection(for: .invite),
			let cell = self.tableView.cellForRow(at: IndexPath(row: InviteRow.send.rawValue, section: section)) as? SettingsCell
		else { return }

		self.configureSendInvitationCell(cell)
	}

	/// Configures the given cell as the send invitation row.
	///
	/// - Parameter cell: The cell to configure.
	private func configureSendInvitationCell(_ cell: SettingsCell) {
		let isEnabled = KNetworkManager.isConnected && !self.isSendingInvitation && self.invitationEmailAddress.trimmingCharacters(in: .whitespacesAndNewlines).isValidEmail

		cell.configure(title: L10n.sendInvitation, isEnabled: isEnabled)
		cell.isTitleTinted = true
		cell.chevronImageView?.isHidden = true
	}

	/// The text field of the invited email address, when its row is visible.
	private var emailTextField: UITextField? {
		guard let section = self.tableSection(for: .invite) else { return nil }
		let cell = self.tableView.cellForRow(at: IndexPath(row: InviteRow.emailAddress.rawValue, section: section)) as? TextFieldSettingsCell
		return cell?.textField
	}

	/// Returns the table section of the given content section.
	///
	/// - Parameter section: The content section.
	///
	/// - Returns: The table section.
	private func tableSection(for section: Section) -> Int? {
		(0 ..< self.tableView.numberOfSections).first { self.contentSection(for: $0) == section.rawValue }
	}

	/// Returns the content section of the given table section.
	///
	/// - Parameter section: The table section.
	///
	/// - Returns: The content section.
	private func section(at section: Int) -> Section? {
		guard let contentSection = self.contentSection(for: section) else { return nil }
		return Section(rawValue: contentSection)
	}
}

// MARK: - KTableViewDataSource
extension FamilySettingsViewController {
	override func registerCells(for tableView: UITableView) -> [UITableViewCell.Type] {
		return super.registerCells(for: tableView) + [
			AccountSettingsCell.self,
			SettingsCell.self,
			TextFieldSettingsCell.self
		]
	}
}

// MARK: - UITableViewDataSource
extension FamilySettingsViewController {
	override func numberOfSections(in tableView: UITableView) -> Int {
		return Section.allCases.count + self.headerSectionOffset
	}

	override func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int {
		guard let section = self.section(at: section) else { return 1 }

		switch section {
		case .invite:
			return self.canAddChildren ? InviteRow.allCases.count : 0
		case .create:
			return self.canAddChildren ? 1 : 0
		case .children:
			return self.childAccounts.count
		}
	}

	override func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
		if let headerCell = self.settingsHeaderCell(for: tableView, at: indexPath) {
			return headerCell
		}

		guard let section = self.section(at: indexPath.section) else { return UITableViewCell() }

		switch section {
		case .invite:
			switch InviteRow(rawValue: indexPath.row) {
			case .emailAddress:
				guard let cell = tableView.dequeueReusableCell(withIdentifier: TextFieldSettingsCell.self, for: indexPath) else { return UITableViewCell() }

				cell.configure(placeholder: L10n.emailAddress, text: self.invitationEmailAddress)
				cell.textField.keyboardType = .emailAddress
				cell.textField.textContentType = .emailAddress
				cell.textField.autocapitalizationType = .none
				cell.textField.autocorrectionType = .no
				cell.textField.returnKeyType = .send
				cell.textField.delegate = self
				cell.textField.removeTarget(self, action: #selector(self.editingChanged(_:)), for: .editingChanged)
				cell.textField.addTarget(self, action: #selector(self.editingChanged(_:)), for: .editingChanged)
				return cell
			case .send, .none:
				guard let cell = tableView.dequeueReusableCell(withIdentifier: SettingsCell.self, for: indexPath) else { return UITableViewCell() }

				self.configureSendInvitationCell(cell)
				return cell
			}
		case .create:
			guard let cell = tableView.dequeueReusableCell(withIdentifier: SettingsCell.self, for: indexPath) else { return UITableViewCell() }

			cell.configure(title: L10n.createChildAccount, isEnabled: KNetworkManager.isConnected)
			cell.isTitleTinted = true
			cell.chevronImageView?.isHidden = true
			return cell
		case .children:
			guard
				let child = self.childAccounts[safe: indexPath.row],
				let cell = tableView.dequeueReusableCell(withIdentifier: AccountSettingsCell.self, for: indexPath)
			else { return UITableViewCell() }

			let subtitle = child.attributes.emailIsVerified == false ? L10n.pendingVerification : "@\(child.attributes.slug)"
			cell.configure(title: child.attributes.username, subtitle: subtitle, isEnabled: KNetworkManager.isConnected)
			cell.chevronImageView?.isHidden = false

			if let iconImageView = cell.iconImageView {
				child.attributes.profileImage(imageView: iconImageView)
			}
			return cell
		}
	}

	override func tableView(_ tableView: UITableView, titleForHeaderInSection section: Int) -> String? {
		guard self.section(at: section) == .invite, self.canAddChildren else { return nil }
		return L10n.inviteChild
	}

	override func tableView(_ tableView: UITableView, titleForFooterInSection section: Int) -> String? {
		guard self.section(at: section) == .create, self.canAddChildren else { return nil }
		return L10n.familyFooter
	}
}

// MARK: - UITableViewDelegate
extension FamilySettingsViewController {
	override func tableView(_ tableView: UITableView, heightForHeaderInSection section: Int) -> CGFloat {
		guard self.contentSection(for: section) != nil else { return .leastNormalMagnitude }

		if self.tableView(tableView, numberOfRowsInSection: section) == 0 {
			return .leastNormalMagnitude
		}

		return super.tableView(tableView, heightForHeaderInSection: section)
	}

	override func tableView(_ tableView: UITableView, heightForFooterInSection section: Int) -> CGFloat {
		if self.contentSection(for: section) != nil, self.tableView(tableView, numberOfRowsInSection: section) == 0 {
			return .leastNormalMagnitude
		}

		return UITableView.automaticDimension
	}

	override func tableView(_ tableView: UITableView, didSelectRowAt indexPath: IndexPath) {
		tableView.deselectRow(at: indexPath, animated: true)

		guard KNetworkManager.isConnected, let section = self.section(at: indexPath.section) else { return }

		switch section {
		case .invite:
			switch InviteRow(rawValue: indexPath.row) {
			case .emailAddress:
				self.emailTextField?.becomeFirstResponder()
			case .send:
				Task { [weak self] in
					guard let self = self else { return }
					await self.sendInvitation()
				}
			case .none:
				break
			}
		case .create:
			self.showCreateChildAccount()
		case .children:
			guard let child = self.childAccounts[safe: indexPath.row] else { return }
			self.showSettings(of: child)
		}
	}

	override func tableView(_ tableView: UITableView, trailingSwipeActionsConfigurationForRowAt indexPath: IndexPath) -> UISwipeActionsConfiguration? {
		guard
			KNetworkManager.isConnected,
			self.section(at: indexPath.section) == .children,
			let child = self.childAccounts[safe: indexPath.row]
		else { return nil }

		let disconnectAction = UIContextualAction(style: .destructive, title: L10n.disconnect) { [weak self] _, _, completionHandler in
			guard let self = self else {
				completionHandler(false)
				return
			}

			Task {
				completionHandler(await self.disconnect(child))
			}
		}

		return UISwipeActionsConfiguration(actions: [disconnectAction])
	}
}

// MARK: - UITextFieldDelegate
extension FamilySettingsViewController: UITextFieldDelegate {
	@objc func editingChanged(_ textField: UITextField) {
		self.invitationEmailAddress = textField.text ?? ""
		self.updateSendInvitationRow()
	}

	func textFieldShouldReturn(_ textField: UITextField) -> Bool {
		Task { [weak self] in
			guard let self = self else { return }
			await self.sendInvitation()
		}

		return true
	}
}

// MARK: - Section
private extension FamilySettingsViewController {
	enum Section: Int, CaseIterable {
		/// The section that invites an account by email.
		case invite = 0

		/// The section that creates a child account.
		case create

		/// The section that lists the child accounts.
		case children
	}

	enum InviteRow: Int, CaseIterable {
		/// The row of the invited email address.
		case emailAddress = 0

		/// The row that sends the invitation.
		case send
	}
}
