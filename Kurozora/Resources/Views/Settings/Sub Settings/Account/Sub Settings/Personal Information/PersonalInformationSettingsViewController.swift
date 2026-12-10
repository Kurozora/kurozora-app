//
//  PersonalInformationSettingsViewController.swift
//  Kurozora
//
//  Created by Khoren Katklian on 10/12/2026.
//  Copyright © 2026 Kurozora. All rights reserved.
//

import KurozoraKit
import UIKit

class PersonalInformationSettingsViewController: SubSettingsViewController {
	// MARK: - Properties
	/// The username in the username field.
	private var username = User.current?.attributes.slug ?? ""

	/// The email address in the email field.
	private var email = User.current?.attributes.email ?? ""

	/// Whether the changes are being saved.
	private var isSaving = false {
		didSet {
			self.navigationItem.rightBarButtonItem = self.isSaving ? self.activityIndicatorBarButtonItem : self.saveBarButtonItem
			self.updateSaveButtonState()
		}
	}

	/// Whether the user can change their username.
	private var canChangeUsername: Bool {
		guard let attributes = User.current?.attributes else { return false }
		return attributes.canChangeUsername ?? (attributes.isPro || attributes.isSubscribed)
	}

	/// The new username to save.
	private var changedUsername: String? {
		guard self.canChangeUsername, !self.username.isEmpty, self.username != User.current?.attributes.slug else { return nil }
		return self.username
	}

	/// The new email address to save.
	private var changedEmail: String? {
		guard self.email.isValidEmail, self.email != User.current?.attributes.email else { return nil }
		return self.email
	}

	// MARK: - Views
	/// The button that saves the changes.
	private var saveBarButtonItem: UIBarButtonItem!

	/// The activity indicator shown while the changes are being saved.
	private var activityIndicatorBarButtonItem: UIBarButtonItem!

	// MARK: - Initializers
	init() {
		super.init(style: .insetGrouped)
		self.headerImage = .Icons.personTextRectangleFill
		self.headerTitle = L10n.personalInformation
		self.headerDescription = L10n.personalInformationHeaderDescription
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
		self.saveBarButtonItem = UIBarButtonItem(systemItem: .save, primaryAction: UIAction { [weak self] _ in
			guard let self = self else { return }
			Task {
				await self.save()
			}
		})
		self.navigationItem.rightBarButtonItem = self.saveBarButtonItem

		let activityIndicatorView = UIActivityIndicatorView(style: .medium)
		activityIndicatorView.startAnimating()
		self.activityIndicatorBarButtonItem = UIBarButtonItem(customView: activityIndicatorView)

		self.updateSaveButtonState()
	}

	/// Updates the save button's enabled state.
	private func updateSaveButtonState() {
		let isValid = !self.username.isEmpty && self.email.isValidEmail
		self.saveBarButtonItem.isEnabled = isValid && (self.changedUsername != nil || self.changedEmail != nil) && !self.isSaving
	}

	/// Saves the new username and starts changing the email address.
	private func save() async {
		guard self.saveBarButtonItem.isEnabled else { return }
		self.view.endEditing(true)

		let oldSlug = User.current?.attributes.slug ?? UserSettings.selectedAccount
		let username = self.changedUsername
		let email = self.changedEmail

		self.isSaving = true
		defer { self.isSaving = false }

		do {
			let profileUpdateRequest = ProfileUpdateRequest(
				username: username,
				email: email,
				nickname: nil,
				biography: nil,
				profileImageRequest: nil,
				bannerImageRequest: nil,
				preferredLanguage: nil,
				preferredTVRating: nil,
				preferredTimezone: nil
			)
			let userUpdate = try await KService.updateProfile(profileUpdateRequest).response().data
			User.current?.attributes.slug = userUpdate.username
			User.current?.attributes.pendingEmail = userUpdate.pendingEmail

			if userUpdate.username != oldSlug {
				self.moveStoredAccount(from: oldSlug, to: userUpdate.username)
				NotificationCenter.default.post(name: .KUserProfileDidUpdate, object: nil)
			}

			self.username = userUpdate.username
			self.email = User.current?.attributes.email ?? ""
			self.tableView.reloadData()

			if email != nil, let pendingEmail = userUpdate.pendingEmail {
				self.presentAlertController(title: L10n.checkYourEmail, message: L10n.emailChangePending(pendingEmail))
			}
		} catch let error as APIError {
			self.presentAlertController(title: L10n.error, message: error.message)
		} catch {
			self.presentAlertController(title: L10n.error, message: error.localizedDescription)
		}
	}

	/// Moves the stored account to the user's new username.
	///
	/// - Parameters:
	///    - oldSlug: The previous username.
	///    - newSlug: The new username.
	private func moveStoredAccount(from oldSlug: String, to newSlug: String) {
		guard let oldAccount = AccountManager.shared.account(forSlug: oldSlug) else { return }

		let newAccount = StoredAccount(
			slug: newSlug,
			username: User.current?.attributes.username,
			profileImageURL: User.current?.attributes.profile?.url,
			authenticationToken: oldAccount.authenticationToken
		)
		AccountManager.shared.save(newAccount)
		AccountManager.shared.remove(slug: oldSlug)
		UserProfileCache.remove(forSlug: oldSlug)
		UserSettings.set(newSlug, forKey: .selectedAccount)
		WatchSessionManager.shared.sendAuthState(slug: newSlug, token: oldAccount.authenticationToken)
	}

	/// Returns the text field of the given section.
	///
	/// - Parameter section: The section whose text field is returned.
	///
	/// - Returns: The text field, when its row is visible.
	private func textField(for section: Section) -> UITextField? {
		guard let tableSection = (0 ..< self.tableView.numberOfSections).first(where: { self.contentSection(for: $0) == section.rawValue }) else { return nil }
		let cell = self.tableView.cellForRow(at: IndexPath(row: 0, section: tableSection)) as? TextFieldSettingsCell
		return cell?.textField
	}
}

// MARK: - KTableViewDataSource
extension PersonalInformationSettingsViewController {
	override func registerCells(for tableView: UITableView) -> [UITableViewCell.Type] {
		return super.registerCells(for: tableView) + [TextFieldSettingsCell.self]
	}
}

// MARK: - UITableViewDataSource
extension PersonalInformationSettingsViewController {
	override func numberOfSections(in tableView: UITableView) -> Int {
		return Section.allCases.count + self.headerSectionOffset
	}

	override func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int {
		return 1
	}

	override func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
		if let headerCell = self.settingsHeaderCell(for: tableView, at: indexPath) {
			return headerCell
		}

		guard
			let contentSection = self.contentSection(for: indexPath.section),
			let section = Section(rawValue: contentSection),
			let cell = tableView.dequeueReusableCell(withIdentifier: TextFieldSettingsCell.self, for: indexPath)
		else {
			return UITableViewCell()
		}

		cell.textField.tag = section.rawValue
		cell.textField.autocapitalizationType = .none
		cell.textField.autocorrectionType = .no
		cell.textField.spellCheckingType = .no
		cell.textField.delegate = self
		cell.textField.removeTarget(self, action: #selector(self.editingChanged(_:)), for: .editingChanged)
		cell.textField.addTarget(self, action: #selector(self.editingChanged(_:)), for: .editingChanged)

		switch section {
		case .username:
			cell.configure(placeholder: L10n.username, text: self.username)
			cell.textField.textContentType = .username
			cell.textField.keyboardType = .asciiCapable
			cell.textField.returnKeyType = .next
			cell.textField.isEnabled = self.canChangeUsername
			cell.textField.alpha = self.canChangeUsername ? 1.0 : 0.5
		case .email:
			cell.configure(placeholder: L10n.email, text: self.email)
			cell.textField.textContentType = .emailAddress
			cell.textField.keyboardType = .emailAddress
			cell.textField.returnKeyType = .done
			cell.textField.isEnabled = true
			cell.textField.alpha = 1.0
		}

		return cell
	}

	override func tableView(_ tableView: UITableView, titleForHeaderInSection section: Int) -> String? {
		guard
			let contentSection = self.contentSection(for: section),
			let section = Section(rawValue: contentSection)
		else { return nil }

		switch section {
		case .username:
			return L10n.username
		case .email:
			return L10n.email
		}
	}

	override func tableView(_ tableView: UITableView, titleForFooterInSection section: Int) -> String? {
		guard
			let contentSection = self.contentSection(for: section),
			Section(rawValue: contentSection) == .email,
			let attributes = User.current?.attributes
		else { return nil }

		if let pendingEmail = attributes.pendingEmail {
			return L10n.emailChangePending(pendingEmail)
		}

		return attributes.emailIsVerified == false ? L10n.confirmEmailAddressHeaderDescription : nil
	}
}

// MARK: - UITableViewDelegate
extension PersonalInformationSettingsViewController {
	override func tableView(_ tableView: UITableView, didSelectRowAt indexPath: IndexPath) {
		tableView.deselectRow(at: indexPath, animated: true)

		guard
			let contentSection = self.contentSection(for: indexPath.section),
			let section = Section(rawValue: contentSection)
		else { return }

		self.textField(for: section)?.becomeFirstResponder()
	}
}

// MARK: - UITextFieldDelegate
extension PersonalInformationSettingsViewController: UITextFieldDelegate {
	@objc func editingChanged(_ textField: UITextField) {
		switch Section(rawValue: textField.tag) {
		case .username:
			self.username = textField.text ?? ""
		case .email:
			self.email = textField.text ?? ""
		case .none:
			break
		}

		self.updateSaveButtonState()
	}

	func textFieldShouldReturn(_ textField: UITextField) -> Bool {
		switch Section(rawValue: textField.tag) {
		case .username:
			self.textField(for: .email)?.becomeFirstResponder()
		default:
			Task { [weak self] in
				guard let self = self else { return }
				await self.save()
			}
		}

		return true
	}
}

// MARK: - Section
private extension PersonalInformationSettingsViewController {
	enum Section: Int, CaseIterable {
		/// The section with the username field.
		case username = 0

		/// The section with the email address field.
		case email
	}
}
