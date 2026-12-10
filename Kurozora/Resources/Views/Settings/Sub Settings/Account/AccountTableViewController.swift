//
//  AccountTableViewController.swift
//  Kurozora
//
//  Created by Khoren Katklian on 26/09/2018.
//  Copyright © 2018 Kurozora. All rights reserved.
//

import KurozoraKit
import UIKit

enum AccountSetting {
	case language
	case tvRating
	case timezone
}

class AccountTableViewController: SubSettingsViewController {
	// MARK: - Views
	private let profileImageView = ProfileImageView(frame: .zero)
	private let profileBorderView = BorderView()
	private let usernameLabel = KLabel()
	private let userEmailLabel = KSecondaryLabel()

	private let headerHeight: CGFloat = 170

	// MARK: - Initializers
	init() {
		super.init(style: .insetGrouped)
		self.sharedInit()
	}

	required init?(coder: NSCoder) {
		super.init(coder: coder)
		self.sharedInit()
	}

	// MARK: - Properties
	var languages: [String: String] = [:]
	var tvRatings: [String: String] = [:]
	var timezones: [String: String] = [:]
	var selectedLanguage: [String: String].Element = ("", "")
	var selectedTVRating: [String: String].Element = ("", "")
	var selectedTimezone: [String: String].Element = ("", "")

	var selectedAccountSetting: AccountSetting?

	/// Whether the account settings can reach the server.
	private var isConnected: Bool {
		return KNetworkManager.isConnected
	}

	/// The task that loads the passkeys shown in the passkeys settings.
	private var passkeysTask: Task<[Passkey], Error>?

	/// Whether the passkeys settings are about to open.
	private var isOpeningPasskeys = false

	/// The task that loads the child accounts shown in the family settings.
	private var familyTask: Task<[User], Error>?

	/// Whether the family settings are about to open.
	private var isOpeningFamily = false

	/// The parent who manages the user's account.
	private var familyParent: User? {
		return User.current?.relationships?.parent?.data.first
	}

	// MARK: - View
	override func viewWillReload() {
		super.viewWillReload()

		self.configureUserDetails()
	}

	override func viewDidLoad() {
		super.viewDidLoad()

		self.title = L10n.kurozoraAccount

		self.configureTableHeaderView()

		self.languages = Self.loadOptions(from: "App Languages")
		self.tvRatings = Self.loadOptions(from: "App TV Ratings")
		// If the user doesn't have `R18+` already enabled, then hide it along with the `All` option,
		// just to make sure underaged users, who are more likely to be using the app than the website,
		// don't have access to those options. Adults will figure out how to change it on the website...
		// probably...
		if (User.current?.attributes.preferredTVRating != 5 && User.current?.attributes.preferredTVRating != -1)
			|| User.current == nil {
			self.tvRatings.removeValue(forKey: "-1") // All
			self.tvRatings.removeValue(forKey: "5") // R18+
		}
		self.timezones = Self.loadOptions(from: "App Timezones")

		self.configureUserDetails()

		NotificationCenter.default.addObserver(self, selector: #selector(self.handleReachabilityDidChange), name: .reachabilityChanged, object: nil)
	}

	override func viewDidLayoutSubviews() {
		super.viewDidLayoutSubviews()
		self.updateTableHeaderWidth()
		self.profileBorderView.cornerRadius = self.profileImageView.bounds.height / 2.0
	}

	override func viewWillAppear(_ animated: Bool) {
		super.viewWillAppear(animated)

		self.configureUserDetails()
		self.loadPasskeys()
		self.loadFamily()
	}

	// MARK: - Functions
	/// Starts loading the passkeys shown in the passkeys settings.
	private func loadPasskeys() {
		guard #available(iOS 16.0, macCatalyst 16.0, *), User.current != nil else { return }

		self.passkeysTask = Task {
			try await KService.passkeys().response().data
		}
	}

	/// Opens the passkeys settings once the passkeys have loaded.
	private func openPasskeys() async {
		guard !self.isOpeningPasskeys else { return }
		self.isOpeningPasskeys = true
		defer { self.isOpeningPasskeys = false }

		if self.passkeysTask == nil {
			self.loadPasskeys()
		}

		do {
			let passkeys = try await self.passkeysTask?.value ?? []
			self.show(PasskeysSettingsViewController(passkeys: passkeys), sender: nil)
		} catch let error as APIError {
			self.passkeysTask = nil
			self.presentAlertController(title: L10n.error, message: error.message)
		} catch {
			self.passkeysTask = nil
			self.presentAlertController(title: L10n.error, message: error.localizedDescription)
		}
	}

	/// Starts loading the child accounts shown in the family settings.
	private func loadFamily() {
		guard User.current != nil, self.familyParent == nil else { return }

		self.familyTask = Task {
			try await KService.family().response().data
		}
	}

	/// Opens the family settings once the child accounts have loaded.
	private func openFamily() async {
		guard !self.isOpeningFamily else { return }
		self.isOpeningFamily = true
		defer { self.isOpeningFamily = false }

		if self.familyTask == nil {
			self.loadFamily()
		}

		do {
			let children = try await self.familyTask?.value ?? []
			self.show(FamilySettingsViewController(children: children), sender: nil)
		} catch let error as APIError {
			self.familyTask = nil
			self.presentAlertController(title: L10n.error, message: error.message)
		} catch {
			self.familyTask = nil
			self.presentAlertController(title: L10n.error, message: error.localizedDescription)
		}
	}

	/// Configures the view with the user's details.
	func configureUserDetails() {
		guard let user = User.current else { return }

		// Configure username
		self.usernameLabel.text = user.attributes.username

		// Configure email address
		self.userEmailLabel.text = user.attributes.email

		// Configure profile image
		user.attributes.profileImage(imageView: self.profileImageView)

		// Configure preferences
		self.selectedLanguage = self.languages.first(where: { $0.key == user.attributes.preferredLanguage }) ?? self.selectedLanguage
		self.selectedTVRating = self.tvRatings.first(where: {
			guard let preferredTVRating = user.attributes.preferredTVRating else { return false }
			return $0.key == String(preferredTVRating)
		}) ?? self.selectedTVRating
		self.selectedTimezone = self.timezones.first(where: { $0.key == user.attributes.preferredTimezone }) ?? self.selectedTimezone

		if self.isViewLoaded {
			self.tableView.reloadData()
		}
	}

	/// Returns the options listed in the given property list.
	///
	/// - Parameter file: The name of the property list.
	///
	/// - Returns: The options' names by value.
	static func loadOptions(from file: String) -> [String: String] {
		if let path = Bundle.main.path(forResource: file, ofType: "plist"),
		   let plist = FileManager.default.contents(atPath: path) {
			return (try? PropertyListSerialization.propertyList(from: plist, format: nil) as? [String: String]) ?? [:]
		} else {
			return [:]
		}
	}

	func updateInformation() async {
		let selectedLanguage = self.selectedLanguage.key
		let selectedTVRating = Int(self.selectedTVRating.key)
		let selectedTimezone = self.selectedTimezone.key

		do {
			let profileUpdateRequest = ProfileUpdateRequest(
				username: nil,
				nickname: nil,
				biography: nil,
				profileImageRequest: nil,
				bannerImageRequest: nil,
				preferredLanguage: selectedLanguage,
				preferredTVRating: selectedTVRating,
				preferredTimezone: selectedTimezone
			)

			// Perform update request.
			let userUpdateResponse = try await KService.updateProfile(profileUpdateRequest).response()
			User.current?.attributes.update(using: userUpdateResponse.data)
			NotificationCenter.default.post(name: .KUserIsSignedInDidChange, object: nil)
		} catch {
			print(error.localizedDescription)
		}
	}

	/// The shared settings used to initialize the table view.
	private func sharedInit() {
		self.tableView.cellLayoutMarginsFollowReadableWidth = true
		self.tableView.sectionHeaderHeight = 18
	}

	private func configureTableHeaderView() {
		let headerView = UIView(frame: CGRect(x: 0, y: 0, width: self.tableView.bounds.width, height: self.headerHeight))
		headerView.preservesSuperviewLayoutMargins = true
		headerView.backgroundColor = .clear
		headerView.layoutMargins = UIEdgeInsets(top: 20, left: self.tableView.layoutMargins.left, bottom: 10, right: self.tableView.layoutMargins.right)

		let stackView = UIStackView(arrangedSubviews: [self.profileImageView, self.usernameLabel, self.userEmailLabel])
		stackView.axis = .vertical
		stackView.alignment = .center
		stackView.translatesAutoresizingMaskIntoConstraints = false

		self.profileImageView.translatesAutoresizingMaskIntoConstraints = false
		self.profileImageView.contentMode = .scaleAspectFill
		self.profileImageView.layer.borderWidth = 0
		self.usernameLabel.textAlignment = .center
		self.userEmailLabel.textAlignment = .center
		self.userEmailLabel.numberOfLines = 2
		self.usernameLabel.font = UIFont.preferredFont(forTextStyle: .headline)
		self.userEmailLabel.font = UIFont.preferredFont(forTextStyle: .caption1)

		headerView.addSubview(stackView)

		self.profileBorderView.isUserInteractionEnabled = false
		self.profileBorderView.translatesAutoresizingMaskIntoConstraints = false
		headerView.addSubview(self.profileBorderView)

		NSLayoutConstraint.activate([
			self.profileImageView.heightAnchor.constraint(equalToConstant: 80),
			self.profileImageView.widthAnchor.constraint(equalToConstant: 80),

			stackView.topAnchor.constraint(equalTo: headerView.layoutMarginsGuide.topAnchor),
			stackView.bottomAnchor.constraint(equalTo: headerView.layoutMarginsGuide.bottomAnchor),
			stackView.centerXAnchor.constraint(equalTo: headerView.layoutMarginsGuide.centerXAnchor),
			stackView.leadingAnchor.constraint(greaterThanOrEqualTo: headerView.layoutMarginsGuide.leadingAnchor),
			stackView.trailingAnchor.constraint(lessThanOrEqualTo: headerView.layoutMarginsGuide.trailingAnchor),

			self.profileBorderView.topAnchor.constraint(equalTo: self.profileImageView.topAnchor),
			self.profileBorderView.leadingAnchor.constraint(equalTo: self.profileImageView.leadingAnchor),
			self.profileBorderView.trailingAnchor.constraint(equalTo: self.profileImageView.trailingAnchor),
			self.profileBorderView.bottomAnchor.constraint(equalTo: self.profileImageView.bottomAnchor)
		])

		stackView.setCustomSpacing(8, after: self.profileImageView)

		self.tableView.tableHeaderView = headerView
	}

	private func updateTableHeaderWidth() {
		guard let headerView = self.tableView.tableHeaderView else { return }
		let width = self.tableView.bounds.width
		guard width > 0 else { return }

		if headerView.frame.width != width {
			headerView.frame.size.width = width
			self.tableView.tableHeaderView = headerView
		}
	}

	private func rows(for section: Section) -> [Rows] {
		switch section {
		case .personalInformation:
			return [.personalInformation]
		case .family:
			return self.familyParent == nil ? [.family] : []
		case .account:
			return [.language, .tvRating, .timezone, .ratingStyle]
		case .security:
			var securityRows: [Rows] = [.password]
			if #available(iOS 16.0, macCatalyst 16.0, *) {
				securityRows.append(.passkeys)
			}
			securityRows.append(.twoFactorAuthentication)
			if !(User.current?.attributes.siwaIsEnabled ?? false) {
				securityRows.append(.signInWithApple)
			}
			return securityRows
		case .session:
			return [.activeSessions]
		case .danger:
			return [.signOut, .deleteAccount]
		}
	}

	private func configureSettingsCell(_ cell: SettingsCell, for row: Rows) {
		switch row {
		case .personalInformation:
			self.configureSettingsCell(
				cell,
				title: L10n.personalInformation,
				icon: .Icons.personTextRectangleFill
			)
		case .family:
			self.configureSettingsCell(
				cell,
				title: L10n.family,
				icon: .Icons.person3Fill
			)
		case .language:
			self.configureSettingsCell(
				cell,
				title: L10n.language,
				detail: self.selectedLanguage.value,
				icon: .Icons.characterBubble2
			)
		case .tvRating:
			self.configureSettingsCell(
				cell,
				title: L10n.tvRating,
				detail: self.selectedTVRating.value.replacingOccurrences(of: " - .*", with: "", options: .regularExpression),
				icon: .Icons.tvPg,
				isEnabled: self.familyParent == nil
			)
		case .timezone:
			self.configureSettingsCell(
				cell,
				title: L10n.timezone,
				detail: self.selectedTimezone.value.replacingOccurrences(of: ".*\\/|\\s*\\(.*\\)", with: "", options: .regularExpression),
				icon: .Icons.globe
			)
		case .ratingStyle:
			self.configureSettingsCell(
				cell,
				title: L10n.ratingStyle,
				detail: UserSettings.ratingStyle.localizedName,
				icon: .Icons.star
			)
		case .password:
			self.configureSettingsCell(
				cell,
				title: L10n.password,
				icon: .Icons.keyShield
			)
		case .passkeys:
			self.configureSettingsCell(
				cell,
				title: L10n.passkeys,
				icon: .Icons.personBadgeKeyFill
			)
		case .twoFactorAuthentication:
			self.configureSettingsCell(
				cell,
				title: L10n.twoFactorAuthentication,
				detail: User.current?.attributes.twoFactorIsEnabled ?? false ? L10n.on : L10n.off,
				icon: .Icons.lock
			)
		case .signInWithApple:
			self.configureSettingsCell(
				cell,
				title: L10n.signInWithAppleHeadline,
				icon: .Icons.Brands.apple
			)
		case .activeSessions:
			self.configureSettingsCell(
				cell,
				title: L10n.manageActiveSessions,
				icon: .Icons.clockArrowCirclepath
			)
		case .signOut, .deleteAccount:
			break
		}
	}

	private func configureSettingsCell(_ cell: SettingsCell, title: String, subtitle: String? = nil, detail: String? = nil, icon: UIImage?, isEnabled: Bool = true) {
		let hasDetail = !(detail?.isEmpty ?? true)

		cell.configure(title: title, subtitle: subtitle, detail: detail, icon: icon, isEnabled: self.isConnected && isEnabled)
		cell.detailLabel?.isHidden = !hasDetail
		cell.chevronImageView?.isHidden = !isEnabled
	}

	@objc private func handleReachabilityDidChange() {
		Task { @MainActor [weak self] in
			self?.tableView.reloadData()
		}
	}
}

// MARK: - UITableViewDataSource
extension AccountTableViewController {
	override func numberOfSections(in tableView: UITableView) -> Int {
		return Section.allCases.count
	}

	override func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int {
		guard let section = Section(rawValue: section) else { return 0 }
		return self.rows(for: section).count
	}

	override func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
		guard let section = Section(rawValue: indexPath.section) else {
			return UITableViewCell(style: .default, reuseIdentifier: nil)
		}

		let row = self.rows(for: section)[indexPath.row]
		switch row {
		case .signOut, .deleteAccount:
			guard let destructiveSettingsCell = tableView.dequeueReusableCell(withIdentifier: DestructiveSettingsCell.self, for: indexPath) else {
				fatalError("Cannot dequeue reusable cell with identifier \(DestructiveSettingsCell.reuseID)")
			}
			let title = row == .signOut ? L10n.signOut : L10n.deleteAccount
			destructiveSettingsCell.configure(title: title, isEnabled: self.isConnected)
			return destructiveSettingsCell
		default:
			guard let settingsCell = tableView.dequeueReusableCell(withIdentifier: SettingsCell.self, for: indexPath) else {
				fatalError("Cannot dequeue reusable cell with identifier \(SettingsCell.reuseID)")
			}
			self.configureSettingsCell(settingsCell, for: row)
			return settingsCell
		}
	}

	override func tableView(_ tableView: UITableView, titleForFooterInSection section: Int) -> String? {
		switch Section(rawValue: section) {
		case .account:
			guard let parent = self.familyParent else { return nil }
			return L10n.tvRatingSetBy(parent.attributes.username)
		case .danger:
			guard !self.isConnected else { return nil }
			return L10n.accountActionsOfflineFooter(UIDevice.productName)
		default:
			return nil
		}
	}

	override func tableView(_ tableView: UITableView, didSelectRowAt indexPath: IndexPath) {
		tableView.deselectRow(at: indexPath as IndexPath, animated: true)

		guard let section = Section(rawValue: indexPath.section) else { return }
		let row = self.rows(for: section)[indexPath.row]

		switch row {
		case .personalInformation:
			self.show(PersonalInformationSettingsViewController(), sender: nil)
		case .family:
			Task { [weak self] in
				guard let self = self else { return }
				await self.openFamily()
			}
		case .language:
			self.selectedAccountSetting = .language

			let viewController = SettingsPickerTableViewController(
				items: self.languages,
				selectedKey: self.selectedLanguage.key,
				descriptionText: L10n.languagePickerDescription
			)
			viewController.title = L10n.language
			viewController.delegate = self
			self.show(viewController, sender: nil)
		case .tvRating:
			guard self.familyParent == nil else { return }
			self.selectedAccountSetting = .tvRating

			let viewController = SettingsPickerTableViewController(
				items: self.tvRatings,
				selectedKey: self.selectedTVRating.key,
				descriptionText: L10n.tvRatingPickerDescription
			)
			viewController.title = L10n.tvRating
			viewController.delegate = self
			self.show(viewController, sender: nil)
		case .timezone:
			self.selectedAccountSetting = .timezone

			let viewController = SettingsPickerTableViewController(
				items: self.timezones,
				selectedKey: self.selectedTimezone.key,
				descriptionText: L10n.timezonePickerDescription
			)
			viewController.title = L10n.timeZone
			viewController.delegate = self
			self.show(viewController, sender: nil)
		case .ratingStyle:
			let viewController = RatingStyleTableViewController()
			self.show(viewController, sender: nil)
		case .password:
			let viewController = PasswordSettingsViewController()
			self.show(viewController, sender: nil)
		case .passkeys:
			Task { [weak self] in
				guard let self = self else { return }
				await self.openPasskeys()
			}
		case .twoFactorAuthentication:
			let viewController = TwoFactorSettingsViewController()
			self.show(viewController, sender: nil)
		case .signInWithApple:
			let viewController = SignInWithAppleTableViewController()
			self.show(viewController, sender: nil)
		case .activeSessions:
			let viewController = ManageActiveSessionsController()
			self.show(viewController, sender: nil)
		case .signOut:
			let alertController = self.presentAlertController(title: L10n.signOut, message: L10n.signOutConfirmMessage, defaultActionButtonTitle: L10n.signOutCancel)
			alertController.addAction(UIAlertAction(title: L10n.signOutConfirm, style: .destructive) { [weak self] _ in
				guard let self = self else { return }

				Task {
					await WorkflowController.shared.signOut()
					self.dismiss(animated: true, completion: nil)
				}
			})
		case .deleteAccount:
			Task { [weak self] in
				guard let self = self else { return }
				guard let identityConfirmation = await self.confirmIdentity(
					title: L10n.deleteAccount,
					message: L10n.deleteAccountConfirmation,
					appleMessage: L10n.deleteAccountAppleConfirmation,
					passkeyMessage: L10n.deleteAccountPasskeyConfirmation,
					actionTitle: L10n.deletePermanently
				) else { return }

				if await WorkflowController.shared.deleteUser(identityConfirmation: identityConfirmation) {
					self.dismiss(animated: true, completion: nil)
				}
			}
		}
	}
}

// MARK: - UITableViewDelegate
extension AccountTableViewController {
	override func tableView(_ tableView: UITableView, shouldHighlightRowAt indexPath: IndexPath) -> Bool {
		return self.isConnected
	}

	override func tableView(_ tableView: UITableView, heightForHeaderInSection section: Int) -> CGFloat {
		guard let section = Section(rawValue: section) else {
			return super.tableView(tableView, heightForHeaderInSection: section)
		}

		if self.rows(for: section).isEmpty {
			return .leastNormalMagnitude
		}

		return super.tableView(tableView, heightForHeaderInSection: section.rawValue)
	}

	override func tableView(_ tableView: UITableView, heightForFooterInSection section: Int) -> CGFloat {
		guard let section = Section(rawValue: section) else {
			return super.tableView(tableView, heightForFooterInSection: section)
		}

		if self.rows(for: section).isEmpty {
			return .leastNormalMagnitude
		}
		if self.tableView(tableView, titleForFooterInSection: section.rawValue) != nil {
			return UITableView.automaticDimension
		}

		return super.tableView(tableView, heightForFooterInSection: section.rawValue)
	}
}

extension AccountTableViewController {
	/// List of account table section layout kind.
	enum Section: Int, CaseIterable {
		/// The section for the personal information settings.
		case personalInformation

		/// The section for the family settings.
		case family

		/// The section for account settings.
		case account

		/// The section for sign-in and security settings.
		case security

		/// The section for the session view.
		case session

		/// The section for dangerous actions.
		case danger
	}

	enum Rows: Int, CaseIterable {
		/// The row for the personal information settings.
		case personalInformation
		/// The row for the family settings.
		case family
		/// The row for the language settings.
		case language
		/// The row for the tv rating settings.
		case tvRating
		/// The row for the timezone settings.
		case timezone
		/// The row for the rating style settings.
		case ratingStyle
		/// The row for the password settings.
		case password
		/// The row for the passkeys settings.
		case passkeys
		/// The row for the two-factor authentication settings.
		case twoFactorAuthentication
		/// The row for the Sign in with Apple settings.
		case signInWithApple
		/// The row for the active sessions settings.
		case activeSessions
		/// The row for the sign out settings.
		case signOut
		/// The row for the delete account settings.
		case deleteAccount
	}
}

// MARK: - KTableViewDataSource
extension AccountTableViewController {
	override func registerCells(for tableView: UITableView) -> [UITableViewCell.Type] {
		return [
			DestructiveSettingsCell.self,
			SettingsCell.self
		]
	}
}

extension AccountTableViewController: SettingsPickerTableViewControllerDelegate {
	func settingsPickerTableViewController(_ controller: SettingsPickerTableViewController, didSelectKey key: String) async {
		switch self.selectedAccountSetting {
		case .language:
			self.selectedLanguage = self.selectedLanguage.key == key ? self.selectedLanguage : (key, self.languages[key] ?? "")
			LanguageManager.shared.setLanguage(key)
			await self.updateInformation()
		case .tvRating:
			self.selectedTVRating = self.selectedTVRating.key == key ? self.selectedTVRating : (key, self.tvRatings[key] ?? "")
			await self.updateInformation()
		case .timezone:
			self.selectedTimezone = self.selectedTimezone.key == key ? self.selectedTimezone : (key, self.timezones[key] ?? "")
			await self.updateInformation()
		default: break
		}

		self.configureUserDetails()
	}
}
