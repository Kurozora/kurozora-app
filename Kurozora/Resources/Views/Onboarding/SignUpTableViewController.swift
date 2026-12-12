//
//  RegisterViewController.swift
//  Kurozora
//
//  Created by Khoren Katklian on 17/04/2018.
//  Copyright © 2018 Kurozora. All rights reserved.
//

import KurozoraKit
import UIKit

class SignUpTableViewController: AccountOnboardingTableViewController {
	// MARK: - Properties
	private let headerView = UIView()
	private let titleLabel = KLabel()
	private let subtitleLabel = KLabel()
	private let circularView = CircularView()
	private let profileImageView = ProfileImageView(frame: .zero)
	private let overlayButton = KButton()
	private let placeholderProfileImageEditButton = UIButton()

	var originalProfileImage: UIImage! = UIImage() {
		didSet {
			self.editedProfileImage = self.originalProfileImage
		}
	}

	var editedProfileImage: UIImage! = UIImage() {
		didSet {
			self.viewIfLoaded?.setNeedsLayout()
		}
	}

	var editedProfileImageURL: URL?
	var isSIWA = false
	var onSignUp: (() -> Void)?

	/// The number of child accounts in the family the new account joins.
	var familyChildCount: Int?

	/// Called with the child account after it's created.
	var onChildAccountCreated: ((User) -> Void)?

	/// Whether the form creates a child account.
	private var createsChildAccount: Bool {
		return self.familyChildCount != nil
	}

	/// The number of people the family can still add.
	private var familyCapacity: String {
		let familyChildCount = self.familyChildCount ?? 0
		let numberFormatter = NumberFormatter()
		numberFormatter.numberStyle = .spellOut
		numberFormatter.locale = LanguageManager.shared.locale
		let count = numberFormatter.string(from: NSNumber(value: FamilySettingsViewController.maximumChildren - familyChildCount)) ?? ""

		return familyChildCount == 0 ? L10n.familyCapacity(count) : L10n.familyCapacityRemaining(count)
	}

	// MARK: - View
	override func viewDidLoad() {
		super.viewDidLoad()

		self.configureView()

		// Configure properties
		self.originalProfileImage = self.placeholderImage()
		self.accountOnboardingType = self.isSIWA ? .siwa : .signUp
		self.updateJoinButton()
	}

	override func viewDidLayoutSubviews() {
		super.viewDidLayoutSubviews()
		self.updateTableHeaderWidth()
	}

	// MARK: - Functions
	/// Fetches the user's profile details.
	func getProfileDetails() async {
		do {
			_ = try await KService.profileDetails().response()
			self.persistSignedInAccount(authToken: KService.authenticationKey)
		} catch {
			print("-----", error.localizedDescription)
		}
	}

	func signUp(withUsername username: String, emailAddress: String, password: String, profileImage: UIImage?) async {
		if self.createsChildAccount {
			await self.createChildAccount(username: username, emailAddress: emailAddress, password: password, profileImage: profileImage)
			return
		}

		do {
			_ = try await KService.signUp(username: username, emailAddress: emailAddress, password: password, profileImage: profileImage).response()
		} catch let error as APIError {
			self.presentAlertController(title: L10n.Onboarding.signUpErrorAlertHeadline, message: error.message)
			self.disableUserInteraction(false)
			return
		} catch {
			print(error.localizedDescription)
			self.disableUserInteraction(false)
			return
		}

		// Joining finishes even if signing in fails.
		var authToken: String?

		do {
			if case .signedIn(let signInResponse) = try await KService.signIn(email: emailAddress, password: password).response() {
				authToken = signInResponse.authenticationToken
			}
		} catch {
			print(error.localizedDescription)
		}

		self.completeSignUp(authToken: authToken)

		// Re-enable user interaction.
		self.disableUserInteraction(false)
	}

	/// Creates a child account in the signed-in user's family.
	///
	/// - Parameters:
	///    - username: The username of the child account.
	///    - emailAddress: The email address of the child account.
	///    - password: The password of the child account.
	///    - profileImage: The profile image of the child account.
	private func createChildAccount(username: String, emailAddress: String, password: String, profileImage: UIImage?) async {
		do {
			let child = try await KService.createChildAccount(username: username, emailAddress: emailAddress, password: password, profileImage: profileImage).response().data.first

			self.presentAlertController(title: L10n.createChildAccount, message: L10n.childAccountCreatedMessage, defaultActionButtonTitle: L10n.done) { [weak self] _ in
				guard let self = self else { return }

				if let child {
					self.onChildAccountCreated?(child)
				}
				self.navigationController?.popViewController(animated: true)
			}
		} catch let error as APIError {
			self.presentAlertController(title: L10n.Onboarding.signUpErrorAlertHeadline, message: error.message)
		} catch {
			self.presentAlertController(title: L10n.Onboarding.signUpErrorAlertHeadline, message: error.localizedDescription)
		}

		self.disableUserInteraction(false)
	}

	/// Creates an account with a new passkey.
	///
	/// - Parameters:
	///    - username: The username of the new account.
	///    - emailAddress: The email address of the new account.
	///    - profileImage: The profile image of the new account.
	func signUpWithPasskey(username: String, emailAddress: String, profileImage: UIImage?) async {
		do {
			let options = try await KService.passkeySignUpOptions(username: username, emailAddress: emailAddress).response().data.first?.attributes

			if let registration = try await PasskeyRegistrationRequester().registration(with: options, presentingFrom: self) {
				let signInResponse = try await KService.signUp(withPasskey: registration, named: L10n.passkeyName, profileImage: profileImage).response()
				self.completeSignUp(authToken: signInResponse.authenticationToken)
			}
		} catch let error as APIError {
			self.presentAlertController(title: L10n.Onboarding.signUpErrorAlertHeadline, message: error.message)
		} catch {
			self.presentAlertController(title: L10n.Onboarding.signUpErrorAlertHeadline, message: error.localizedDescription)
		}

		self.disableUserInteraction(false)
	}

	/// Finishes joining and signs in to the new account.
	///
	/// - Parameter authToken: The token of the new account's session.
	private func completeSignUp(authToken: String?) {
		if let authToken {
			self.persistSignedInAccount(authToken: authToken)
		}

		self.presentAlertController(title: L10n.Onboarding.signUpAlertHeadline, message: L10n.Onboarding.signUpAlertSubheadline, defaultActionButtonTitle: L10n.done) { [weak self] _ in
			guard let self = self else { return }
			self.dismiss(animated: true) {
				if authToken != nil {
					WorkflowController.shared.registerForPushNotifications()
				}
				self.onSignUp?()
			}
		}
	}

	/// Whether joining without a password creates a passkey.
	private var joinsWithPasskey: Bool {
		guard !self.createsChildAccount, self.accountOnboardingType == .signUp, #available(iOS 16.0, macCatalyst 16.0, *) else { return false }
		return self.text(in: .newPassword).isEmpty && self.text(in: .confirmNewPassword).isEmpty
	}

	/// Whether the typed username, email address and password can create an account.
	private var formIsValid: Bool {
		let username = self.text(in: .username).trimmingCharacters(in: .whitespacesAndNewlines)
		let emailAddress = self.text(in: .email).trimmingCharacters(in: .whitespacesAndNewlines)
		let password = self.text(in: .newPassword)
		let passwordIsValid = password.isValidPassword && password == self.text(in: .confirmNewPassword)

		return !username.isEmpty && emailAddress.isValidEmail && (self.joinsWithPasskey || passwordIsValid)
	}

	/// The text typed into the field of the given type.
	///
	/// - Parameter field: The type of the field to read.
	///
	/// - Returns: The field's text, or an empty string when the form has no such field.
	private func text(in field: AccountOnboarding.TextField) -> String {
		guard let index = self.accountOnboardingType.textFieldTypes.firstIndex(of: field) else { return "" }
		return self.textFieldArray[safe: index]??.text ?? ""
	}

	/// Updates the title and state of the join button.
	private func updateJoinButton() {
		guard self.accountOnboardingType == .signUp else { return }

		if #available(iOS 16.0, macCatalyst 16.0, *) {
			self.rightNavigationBarButton.title = self.joinsWithPasskey ? L10n.joinWithPasskey : self.accountOnboardingType.navigationBarButtonTitleValue
		}

		self.rightNavigationBarButton.isEnabled = self.formIsValid
	}

	// MARK: - Actions
	override func editingChanged(_ textField: UITextField) {
		super.editingChanged(textField)
		self.updateJoinButton()
	}

	override func rightNavigationBarButtonPressed(sender: AnyObject) {
		super.rightNavigationBarButtonPressed(sender: sender)

		switch self.accountOnboardingType {
		case .signUp:
			let username = self.text(in: .username).trimmingCharacters(in: .whitespacesAndNewlines)
			let emailAddress = self.text(in: .email).trimmingCharacters(in: .whitespacesAndNewlines)
			let password = self.text(in: .newPassword)
			let profileImage = !self.originalProfileImage.isEqual(to: self.editedProfileImage) ? self.editedProfileImage : nil

			guard self.formIsValid else {
				self.disableUserInteraction(false)
				return
			}

			if self.joinsWithPasskey {
				self.disableUserInteraction(true)

				Task { [weak self] in
					guard let self = self else { return }
					await self.signUpWithPasskey(username: username, emailAddress: emailAddress, profileImage: profileImage)
				}
				return
			}

			// Disable user interaction.
			self.disableUserInteraction(true)

			// Perform sign up request.
			Task { [weak self] in
				guard let self = self else { return }
				await self.signUp(withUsername: username, emailAddress: emailAddress, password: password, profileImage: profileImage)
			}
		case .siwa:
			let username = textFieldArray.first??.text?.trimmingCharacters(in: .whitespacesAndNewlines)

			// If `originalProfileImage` is equal to `editedProfileImage`, then no change has happened: return `nil`
			// If `originalProfileImage` is not equal to `editedProfileImage`, then something changed: return `editedProfileImage`
			var profileImageURL: URL?
			if !self.originalProfileImage.isEqual(to: self.editedProfileImage) {
				profileImageURL = self.editedProfileImageURL?.saveImageToTemporaryFile(maxWidth: 400, maxHeight: 400, compressionQuality: 0.8)
			}
			let profileImageRequest: ProfileUpdateImageRequest? = profileImageURL == nil ? nil : .update(url: profileImageURL)

			// Disable user interaction.
			self.disableUserInteraction(true)

			Task { [weak self] in
				guard let self = self else { return }

				do {
					let profileUpdateRequest = ProfileUpdateRequest(username: nil, nickname: username, biography: nil, profileImageRequest: profileImageRequest, bannerImageRequest: nil, preferredLanguage: nil, preferredTVRating: nil, preferredTimezone: nil)

					// Perform information update request.
					let userUpdateResponse = try await KService.updateProfile(profileUpdateRequest).response()
					User.current?.attributes.update(using: userUpdateResponse.data)

					// Get user details after completing account setup.
					await self.getProfileDetails()

					// Present welcome message.
					self.presentAlertController(title: L10n.Onboarding.signUpAlertHeadline, message: L10n.Onboarding.signUpWelcomeMessage, defaultActionButtonTitle: L10n.done) { [weak self] _ in
						guard let self = self else { return }
						self.dismiss(animated: true) {
							self.onSignUp?()
						}
					}
				} catch {
					print(error.localizedDescription)
				}

				// Re-enable user interaction.
				self.disableUserInteraction(false)
			}
		default: break
		}
	}

	@objc func chooseImageButtonPressed(_ sender: UIButton) {
		self.presentProfileImageSelection()
	}

	private func presentProfileImageSelection() {
		let profileImageSelectionVC = ProfileImageSelectionViewController(
			currentImage: self.editedProfileImage,
			placeholderImage: self.placeholderImage()
		)
		profileImageSelectionVC.delegate = self

		let navController = KNavigationController(rootViewController: profileImageSelectionVC)
		navController.modalPresentationStyle = .pageSheet

		if let sheet = navController.sheetPresentationController {
			sheet.detents = [.large()]
			sheet.prefersGrabberVisible = true
			sheet.prefersEdgeAttachedInCompactHeight = true
		}

		self.present(navController, animated: true)
	}
}

// MARK: - Configure Views
private extension SignUpTableViewController {
	func configureView() {
		self.configureViews()
		self.configureViewHierarchy()
		self.configureViewConstraints()
		self.tableView.tableHeaderView = self.headerView
	}

	func configureViews() {
		self.configureTableHeaderView()
		self.configureTitleLabel()
		self.configureSubtitleLabel()
		self.configureCircularView()
		self.configureProfileImageView()
		self.configureOverlayButton()
		self.configurePlaceholderViews()
	}

	func configureTableHeaderView() {
		self.headerView.frame = CGRect(x: 0, y: 0, width: 0, height: 200)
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

	func configureTitleLabel() {
		self.titleLabel.translatesAutoresizingMaskIntoConstraints = false
		self.titleLabel.text = self.createsChildAccount ? L10n.inviteFamily : L10n.Onboarding.signUpHeadline
		self.titleLabel.font = .preferredFont(forTextStyle: .title1)
		self.titleLabel.textAlignment = .center
	}

	func configureSubtitleLabel() {
		self.subtitleLabel.translatesAutoresizingMaskIntoConstraints = false
		self.subtitleLabel.text = self.createsChildAccount ? self.familyCapacity : L10n.Onboarding.signUpSubheadline
		self.subtitleLabel.font = .preferredFont(forTextStyle: .subheadline)
		self.subtitleLabel.textAlignment = .center
		self.subtitleLabel.numberOfLines = 0
	}

	func configureCircularView() {
		self.circularView.translatesAutoresizingMaskIntoConstraints = false
	}

	func configureProfileImageView() {
		self.profileImageView.translatesAutoresizingMaskIntoConstraints = false
	}

	func configureOverlayButton() {
		self.overlayButton.translatesAutoresizingMaskIntoConstraints = false
		self.overlayButton.clipsToBounds = true
		self.overlayButton.titleLabel?.font = .systemFont(ofSize: 18, weight: .semibold)
		self.overlayButton.setTitleColor(UIColor(red: 1, green: 0.576, blue: 0, alpha: 1), for: .normal)
		self.overlayButton.addTarget(self, action: #selector(self.chooseImageButtonPressed(_:)), for: .touchUpInside)
	}

	func configurePlaceholderViews() {
		self.placeholderProfileImageEditButton.translatesAutoresizingMaskIntoConstraints = false
		self.placeholderProfileImageEditButton.layerCornerRadius = 12
		self.placeholderProfileImageEditButton.backgroundColor = UIColor(white: 0.333, alpha: 1.0)
		self.placeholderProfileImageEditButton.tintColor = UIColor(white: 0.5, alpha: 1.0)
		self.placeholderProfileImageEditButton.setImage(UIImage(systemName: "pencil")?.withConfiguration(UIImage.SymbolConfiguration(scale: .small)), for: .normal)
		self.placeholderProfileImageEditButton.isUserInteractionEnabled = false
	}

	func configureViewHierarchy() {
		self.headerView.addSubview(self.titleLabel)
		self.headerView.addSubview(self.subtitleLabel)
		self.headerView.addSubview(self.circularView)

		self.circularView.addSubview(self.profileImageView)
		self.circularView.addSubview(self.overlayButton)

		self.headerView.addSubview(self.placeholderProfileImageEditButton)
	}

	func configureViewConstraints() {
		NSLayoutConstraint.activate([
			// Title label
			self.titleLabel.topAnchor.constraint(equalTo: self.headerView.topAnchor, constant: 20),
			self.titleLabel.centerXAnchor.constraint(equalTo: self.headerView.centerXAnchor),
			self.titleLabel.leadingAnchor.constraint(greaterThanOrEqualTo: self.headerView.layoutMarginsGuide.leadingAnchor),
			self.headerView.layoutMarginsGuide.trailingAnchor.constraint(greaterThanOrEqualTo: self.titleLabel.trailingAnchor),

			// Subtitle label
			self.subtitleLabel.topAnchor.constraint(equalTo: self.titleLabel.bottomAnchor, constant: 8),
			self.subtitleLabel.centerXAnchor.constraint(equalTo: self.titleLabel.centerXAnchor),
			self.subtitleLabel.leadingAnchor.constraint(greaterThanOrEqualTo: self.headerView.layoutMarginsGuide.leadingAnchor),
			self.headerView.layoutMarginsGuide.trailingAnchor.constraint(greaterThanOrEqualTo: self.subtitleLabel.trailingAnchor),

			// Circular view
			self.circularView.topAnchor.constraint(equalTo: self.subtitleLabel.bottomAnchor, constant: 30),
			self.circularView.centerXAnchor.constraint(equalTo: self.subtitleLabel.centerXAnchor),
			self.circularView.widthAnchor.constraint(equalToConstant: 80),
			self.circularView.heightAnchor.constraint(equalToConstant: 80),
			self.headerView.bottomAnchor.constraint(equalTo: self.circularView.bottomAnchor, constant: 10),

			// Profile image view
			self.profileImageView.topAnchor.constraint(equalTo: self.circularView.topAnchor),
			self.profileImageView.leadingAnchor.constraint(equalTo: self.circularView.leadingAnchor),
			self.profileImageView.trailingAnchor.constraint(equalTo: self.circularView.trailingAnchor),
			self.profileImageView.bottomAnchor.constraint(equalTo: self.circularView.bottomAnchor),

			// Overlay button
			self.overlayButton.topAnchor.constraint(equalTo: self.circularView.topAnchor),
			self.overlayButton.leadingAnchor.constraint(equalTo: self.circularView.leadingAnchor),
			self.overlayButton.trailingAnchor.constraint(equalTo: self.circularView.trailingAnchor),
			self.overlayButton.bottomAnchor.constraint(equalTo: self.circularView.bottomAnchor),

			// Pencil button
			self.placeholderProfileImageEditButton.topAnchor.constraint(equalTo: self.circularView.topAnchor),
			self.placeholderProfileImageEditButton.trailingAnchor.constraint(equalTo: self.circularView.trailingAnchor),
			self.placeholderProfileImageEditButton.widthAnchor.constraint(equalToConstant: 24),
			self.placeholderProfileImageEditButton.heightAnchor.constraint(equalToConstant: 24),
		])
	}
}

// MARK: - KTableViewControllerDataSource
extension SignUpTableViewController {
	override func registerCells(for tableView: UITableView) -> [UITableViewCell.Type] {
		return [
			OnboardingTextFieldTableViewCell.self,
			OnboardingServicesTableViewCell.self,
			OnboardingFooterTableViewCell.self
		]
	}
}

// MARK: - UITableViewDataSource
extension SignUpTableViewController {
	override func tableView(_ tableView: UITableView, titleForFooterInSection section: Int) -> String? {
		guard self.accountOnboardingType == .signUp, self.accountOnboardingType.sections[section] == .textFields else { return nil }
		return L10n.passwordRequirements
	}
}

// MARK: - UITableViewDelegate
extension SignUpTableViewController {
	override func tableView(_ tableView: UITableView, willDisplayFooterView view: UIView, forSection section: Int) {
		guard let footerView = view as? UITableViewHeaderFooterView else { return }
		footerView.textLabel?.theme_textColor = KThemePicker.subTextColor.rawValue
	}
}

// MARK: - ProfileImageSelectionViewControllerDelegate
extension SignUpTableViewController: ProfileImageSelectionViewControllerDelegate {
	func profileImageSelectionViewController(_ viewController: ProfileImageSelectionViewController, didSelectImage image: UIImage, imageURL: URL?) {
		self.editedProfileImage = image
		self.editedProfileImageURL = imageURL
		self.profileImageView.image = image
	}

	func profileImageSelectionViewControllerDidCancel(_ viewController: ProfileImageSelectionViewController) {}
}

// MARK: - Helpers
private extension SignUpTableViewController {
	func placeholderImage() -> UIImage {
		.Placeholders.userProfile
	}
}
