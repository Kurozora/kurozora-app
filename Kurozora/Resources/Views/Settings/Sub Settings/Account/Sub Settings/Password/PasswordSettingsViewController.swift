//
//  PasswordSettingsViewController.swift
//  Kurozora
//
//  Created by Khoren Katklian on 28/11/2026.
//  Copyright © 2026 Kurozora. All rights reserved.
//

import KurozoraKit
import UIKit

class PasswordSettingsViewController: SubSettingsViewController {
	// MARK: - Properties
	/// The new password.
	private var newPassword = ""

	/// The confirmation of the new password.
	private var passwordConfirmation = ""

	/// Whether the password is being changed.
	private var isChanging = false {
		didSet {
			self.navigationItem.rightBarButtonItem = self.isChanging ? self.activityIndicatorBarButtonItem : self.changeBarButtonItem
			self.updateChangeButtonState()
		}
	}

	// MARK: - Views
	/// The button that changes the password.
	private var changeBarButtonItem: UIBarButtonItem!

	/// The activity indicator shown while the password is being changed.
	private var activityIndicatorBarButtonItem: UIBarButtonItem!

	// MARK: - Initializers
	init() {
		super.init(style: .insetGrouped)
		self.headerImage = .Icons.keyShield
		self.headerTitle = L10n.password
		self.headerDescription = L10n.passwordHeaderDescription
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

		self.configureNavigationItems()
	}

	// MARK: - Functions
	/// Configures the navigation items.
	private func configureNavigationItems() {
		let changeBarButtonItem = UIBarButtonItem(
			title: L10n.changeButton,
			style: .plain,
			target: self,
			action: #selector(self.changeBarButtonItemPressed(_:))
		)
		self.changeBarButtonItem = changeBarButtonItem
		self.navigationItem.rightBarButtonItem = changeBarButtonItem

		let activityIndicatorView = UIActivityIndicatorView(style: .medium)
		activityIndicatorView.startAnimating()
		self.activityIndicatorBarButtonItem = UIBarButtonItem(customView: activityIndicatorView)

		self.updateChangeButtonState()
	}

	/// Updates the change button's enabled state.
	private func updateChangeButtonState() {
		self.changeBarButtonItem.isEnabled = !self.newPassword.isEmpty && !self.passwordConfirmation.isEmpty && !self.isChanging
	}

	/// Changes the user's password once they confirm it's them.
	private func changePassword() async {
		guard self.changeBarButtonItem.isEnabled else { return }
		self.view.endEditing(true)

		guard let identityConfirmation = await self.confirmIdentity(title: L10n.changePassword, actionTitle: L10n.changePassword) else { return }

		self.isChanging = true
		defer { self.isChanging = false }

		let request = switch identityConfirmation {
		case .password(let password):
			KService.updatePassword(to: self.newPassword, confirmation: self.passwordConfirmation, password: password)
		case .appleIDToken(let token):
			KService.updatePassword(to: self.newPassword, confirmation: self.passwordConfirmation, withAppleIDToken: token)
		case .passkey(let passkey):
			KService.updatePassword(to: self.newPassword, confirmation: self.passwordConfirmation, withPasskey: passkey)
		}

		do {
			_ = try await request.response()
			self.newPassword = ""
			self.passwordConfirmation = ""
			self.tableView.reloadData()
			self.updateChangeButtonState()
			self.presentAlertController(title: L10n.passwordChangedTitle, message: L10n.passwordChangedMessage)
		} catch let error as APIError {
			self.presentAlertController(title: L10n.error, message: error.message)
		} catch {
			self.presentAlertController(title: L10n.error, message: error.localizedDescription)
		}
	}

	/// Returns the text field of the given field.
	///
	/// - Parameter field: The field whose text field is returned.
	///
	/// - Returns: The text field, when its row is visible.
	private func textField(for field: Field) -> UITextField? {
		guard let section = self.tableSection(for: .fields) else { return nil }
		let cell = self.tableView.cellForRow(at: IndexPath(row: field.rawValue, section: section)) as? TextFieldSettingsCell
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

	// MARK: - Actions
	@objc private func changeBarButtonItemPressed(_ sender: UIBarButtonItem) {
		Task { [weak self] in
			guard let self = self else { return }
			await self.changePassword()
		}
	}
}

// MARK: - KTableViewDataSource
extension PasswordSettingsViewController {
	override func registerCells(for tableView: UITableView) -> [UITableViewCell.Type] {
		return super.registerCells(for: tableView) + [TextFieldSettingsCell.self]
	}
}

// MARK: - UITableViewDataSource
extension PasswordSettingsViewController {
	override func numberOfSections(in tableView: UITableView) -> Int {
		return Section.allCases.count + self.headerSectionOffset
	}

	override func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int {
		guard
			let contentSection = self.contentSection(for: section),
			let section = Section(rawValue: contentSection)
		else { return 1 }

		switch section {
		case .fields:
			return Field.allCases.count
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

		switch section {
		case .fields:
			guard
				let field = Field(rawValue: indexPath.row),
				let cell = tableView.dequeueReusableCell(withIdentifier: TextFieldSettingsCell.self, for: indexPath)
			else {
				return UITableViewCell()
			}

			cell.configure(placeholder: field.placeholder, text: field == .newPassword ? self.newPassword : self.passwordConfirmation)
			cell.textField.tag = field.rawValue
			cell.textField.isSecureTextEntry = true
			cell.textField.textContentType = .newPassword
			cell.textField.returnKeyType = field == .newPassword ? .next : .done
			cell.textField.delegate = self
			cell.textField.removeTarget(self, action: #selector(self.editingChanged(_:)), for: .editingChanged)
			cell.textField.addTarget(self, action: #selector(self.editingChanged(_:)), for: .editingChanged)
			return cell
		}
	}
}

// MARK: - UITableViewDelegate
extension PasswordSettingsViewController {
	override func tableView(_ tableView: UITableView, didSelectRowAt indexPath: IndexPath) {
		tableView.deselectRow(at: indexPath, animated: true)

		guard
			let contentSection = self.contentSection(for: indexPath.section),
			let section = Section(rawValue: contentSection)
		else { return }

		switch section {
		case .fields:
			guard let field = Field(rawValue: indexPath.row) else { return }
			self.textField(for: field)?.becomeFirstResponder()
		}
	}
}

// MARK: - UITextFieldDelegate
extension PasswordSettingsViewController: UITextFieldDelegate {
	@objc func editingChanged(_ textField: UITextField) {
		switch Field(rawValue: textField.tag) {
		case .newPassword:
			self.newPassword = textField.text ?? ""
		case .confirmation:
			self.passwordConfirmation = textField.text ?? ""
		case .none:
			break
		}

		self.updateChangeButtonState()
	}

	func textFieldShouldReturn(_ textField: UITextField) -> Bool {
		switch Field(rawValue: textField.tag) {
		case .newPassword:
			self.textField(for: .confirmation)?.becomeFirstResponder()
		default:
			Task { [weak self] in
				guard let self = self else { return }
				await self.changePassword()
			}
		}

		return true
	}
}

// MARK: - Section
private extension PasswordSettingsViewController {
	enum Section: Int, CaseIterable {
		/// The section with the new password fields.
		case fields = 0
	}

	enum Field: Int, CaseIterable {
		/// The field of the new password.
		case newPassword = 0

		/// The field of the confirmation of the new password.
		case confirmation

		/// The placeholder of the field.
		var placeholder: String {
			switch self {
			case .newPassword:
				return L10n.newPassword
			case .confirmation:
				return L10n.confirmNewPassword
			}
		}
	}
}
