//
//  SignInTableViewController.swift
//  Kurozora
//
//  Created by Khoren Katklian on 17/04/2018.
//  Copyright © 2018 Kurozora. All rights reserved.
//

import AuthenticationServices
import KurozoraKit
import UIKit

class SignInTableViewController: AccountOnboardingTableViewController {
	// MARK: - Properties
	var onSignIn: (() -> Void)?
	var onDismiss: (() -> Void)?

	/// A Boolean value indicating whether a Sign in with Apple request is in progress.
	private var isSigningInWithApple = false

	/// The controller offering the credentials saved on the device.
	private var existingAccountAuthorizationController: ASAuthorizationController?

	// MARK: - View
	override func viewDidLoad() {
		super.viewDidLoad()

		// Add cancel button
		self.navigationItem.leftBarButtonItem = UIBarButtonItem(barButtonSystemItem: .cancel, target: self, action: #selector(cancelButtonPressed(sender:)))

		// Configure properties
		self.accountOnboardingType = .signIn
	}

	override func viewDidAppear(_ animated: Bool) {
		super.viewDidAppear(animated)
		self.performExistingAccountSetupFlows()
	}

	// MARK: - Functions
	/// Prompts the user if an existing Keychain credential or Apple ID credential is found.
	func performExistingAccountSetupFlows() {
		let requests: [ASAuthorizationRequest] = [
			ASAuthorizationAppleIDProvider().createRequest(),
			ASAuthorizationPasswordProvider().createRequest()
		]

		guard #available(iOS 16.0, macCatalyst 16.0, *) else {
			let authorizationController = ASAuthorizationController(authorizationRequests: requests)
			authorizationController.delegate = self
			authorizationController.presentationContextProvider = self
			self.existingAccountAuthorizationController = authorizationController
			authorizationController.performRequests()
			return
		}

		Task { [weak self] in
			guard let self = self else { return }

			let passkeyRequests: [ASAuthorizationRequest] = await self.passkeySignInRequest().map { [$0] } ?? []
			let authorizationController = ASAuthorizationController(authorizationRequests: requests + passkeyRequests)
			authorizationController.delegate = self
			authorizationController.presentationContextProvider = self
			self.existingAccountAuthorizationController = authorizationController
			authorizationController.performRequests(options: .preferImmediatelyAvailableCredentials)
		}
	}

	/// Returns the request that signs in with a passkey saved on the device.
	///
	/// - Returns: The passkey request, or `nil` when the options can't be fetched.
	private func passkeySignInRequest() async -> ASAuthorizationPlatformPublicKeyCredentialAssertionRequest? {
		guard
			let options = try? await KService.passkeySignInOptions().response().data.first?.attributes,
			let challenge = Data(base64URLEncoded: options.challenge)
		else { return nil }

		let provider = ASAuthorizationPlatformPublicKeyCredentialProvider(relyingPartyIdentifier: options.relyingPartyID)
		return provider.createCredentialAssertionRequest(challenge: challenge)
	}

	/// Signs in a user using their email address and password.
	///
	/// - Parameters:
	///    - email: The email address of the user.
	///    - password: The password of the user.
	func signInWithKurozora(email: String? = nil, password: String? = nil) async {
		guard let email = email ?? self.textFieldArray.first??.text?.trimmingCharacters(in: .whitespacesAndNewlines) else { return }
		guard let password = password ?? self.textFieldArray.last??.text else { return }

		do {
			let result = try await KService.signIn(email: email, password: password).response()

			switch result {
			case .signedIn(let signInResponse):
				self.completeSignIn(authToken: signInResponse.authenticationToken)
			case .requiresTwoFactor(let challengeToken):
				self.showTwoFactorChallenge(challengeToken: challengeToken)
			}
		} catch let error as APIError {
			// Re-enable user interaction.
			self.disableUserInteraction(false)
			self.presentAlertController(title: L10n.Onboarding.signInErrorTitle, message: error.message)
		} catch {
			// Re-enable user interaction.
			self.disableUserInteraction(false)
			self.presentAlertController(title: L10n.Onboarding.signInErrorTitle, message: L10n.Onboarding.genericSignInErrorMessage)
		}
	}

	/// Signs in with the given passkey assertion.
	///
	/// - Parameter assertion: The passkey assertion encoded as WebAuthn JSON.
	func signIn(withPasskeyAssertion assertion: String) async {
		self.disableUserInteraction(true)

		do {
			switch try await KService.signIn(withPasskey: assertion).response() {
			case .signedIn(let signInResponse):
				self.completeSignIn(authToken: signInResponse.authenticationToken)
			case .requiresTwoFactor(let challengeToken):
				self.showTwoFactorChallenge(challengeToken: challengeToken)
			}
		} catch let error as APIError {
			self.disableUserInteraction(false)
			self.presentAlertController(title: L10n.Onboarding.signInErrorTitle, message: error.message)
		} catch {
			self.disableUserInteraction(false)
			self.presentAlertController(title: L10n.Onboarding.signInErrorTitle, message: error.localizedDescription)
		}
	}

	/// Shows the two-factor authentication challenge.
	///
	/// - Parameter challengeToken: The token of the challenge to resolve.
	private func showTwoFactorChallenge(challengeToken: String) {
		self.disableUserInteraction(false)
		let twoFactorViewController = TwoFactorChallengeViewController(challengeToken: challengeToken, delegate: self)
		self.show(twoFactorViewController, sender: nil)
	}

	/// Finishes a successful sign-in.
	///
	/// - Parameter authToken: The Sanctum token from the successful sign-in.
	func completeSignIn(authToken: String) {
		self.persistSignedInAccount(authToken: authToken)

		self.dismiss(animated: true) {
			UserSettings.shared.removeObject(forKey: UserSettingsKey.lastNotificationRegistrationRequest.rawValue)
			WorkflowController.shared.registerForPushNotifications()
			self.onSignIn?()
		}
	}

	// MARK: - Actions
	override func cancelButtonPressed(sender: UIBarButtonItem) {
		self.dismiss(animated: true) {
			self.onDismiss?()
		}
	}

	override func rightNavigationBarButtonPressed(sender: AnyObject) {
		super.rightNavigationBarButtonPressed(sender: sender)

		Task {
			await self.signInWithKurozora()
		}
	}
}

// MARK: - KTableViewControllerDataSource
extension SignInTableViewController {
	override func registerCells(for tableView: UITableView) -> [UITableViewCell.Type] {
		return [
			OnboardingHeaderTableViewCell.self,
			OnboardingTextFieldTableViewCell.self,
			OnboardingOptionsTableViewCell.self,
			OnboardingFooterTableViewCell.self,
		]
	}
}

// MARK: - OnboardingOptionsTableViewCellDelegate
extension SignInTableViewController: OnboardingOptionsTableViewCellDelegate {
	func handleAuthorizationAppleIDButtonPress() {
		let appleIDProvider = ASAuthorizationAppleIDProvider()
		let request = appleIDProvider.createRequest()
		request.requestedScopes = [.email]

		let authorizationController = ASAuthorizationController(authorizationRequests: [request])
		authorizationController.delegate = self
		authorizationController.presentationContextProvider = self
		authorizationController.performRequests()
	}

	func handleForgotPasswordButtonPress() {
		let resetPasswordTableViewController = ResetPasswordTableViewController()
		self.show(resetPasswordTableViewController, sender: nil)
	}

	func handleRegisterButtonPress() {
		let signUpTableViewController = SignUpTableViewController()
		signUpTableViewController.onSignUp = self.onSignIn
		self.show(signUpTableViewController, sender: nil)
	}

	func handlePasskeyButtonPress() {
		Task { [weak self] in
			guard let self = self else { return }

			do {
				let options = try await KService.passkeySignInOptions().response().data.first?.attributes
				guard let assertion = try await PasskeyAssertionRequester().assertion(with: options, presentingFrom: self) else { return }
				await self.signIn(withPasskeyAssertion: assertion)
			} catch let error as APIError {
				self.presentAlertController(title: L10n.Onboarding.signInErrorTitle, message: error.message)
			} catch {
				self.presentAlertController(title: L10n.Onboarding.signInErrorTitle, message: error.localizedDescription)
			}
		}
	}
}

// MARK: - ASAuthorizationControllerDelegate
extension SignInTableViewController: ASAuthorizationControllerDelegate {
	func authorizationController(controller: ASAuthorizationController, didCompleteWithAuthorization authorization: ASAuthorization) {
		switch authorization.credential {
		case let appleIDCredential as ASAuthorizationAppleIDCredential:
			guard !self.isSigningInWithApple else { return }

			print("----------- Started authorizationController() -----------")
			print("User ID - \(appleIDCredential.user)")
			print("User Name - \(appleIDCredential.fullName?.description ?? "N/A")")
			print("User Email - \(appleIDCredential.email ?? "N/A")")
			print("Real User Status - \(appleIDCredential.realUserStatus.rawValue)")

			let authorizationCode = appleIDCredential.authorizationCode ?? Data()
			if let authorizationCodeString = String(data: authorizationCode, encoding: .utf8) {
				print("Refresh Token \(authorizationCodeString)")
			}

			let identityTokenData = appleIDCredential.identityToken ?? Data()
			guard let identityTokenString = String(data: identityTokenData, encoding: .utf8) else { return }
			print("Identity Token \(identityTokenString)")

			self.isSigningInWithApple = true

			Task {
				defer { self.isSigningInWithApple = false }

				do {
					let oAuthResponse: OAuthResponse

					switch try await KService.signIn(withAppleIDToken: identityTokenString).response() {
					case .signedIn(let response):
						oAuthResponse = response
					case .requiresTwoFactor(let challengeToken):
						self.showTwoFactorChallenge(challengeToken: challengeToken)
						return
					}

					switch oAuthResponse.action {
					case .signIn:
						self.completeSignIn(authToken: oAuthResponse.authenticationToken)
					case .setupAccount:
						let signUpTableViewController = SignUpTableViewController()
						signUpTableViewController.isSIWA = true
						signUpTableViewController.onSignUp = self.onSignIn
						self.show(signUpTableViewController, sender: nil)
					default:
						DispatchQueue.main.async {
							// Re-enable user interaction.
							self.disableUserInteraction(false)
						}
					}
				} catch let error as APIError {
					// Re-enable user interaction.
					self.disableUserInteraction(false)
					self.presentAlertController(title: L10n.Onboarding.signInErrorTitle, message: error.message)
				} catch {
					// Re-enable user interaction.
					self.disableUserInteraction(false)
					self.presentAlertController(title: L10n.Onboarding.signInErrorTitle, message: L10n.Onboarding.genericSignInErrorMessage)
				}
			}
		case let passwordCredential as ASPasswordCredential:
			// Sign in using an existing iCloud Keychain credential.
			let email = passwordCredential.user
			let password = passwordCredential.password

			Task {
				await self.signInWithKurozora(email: email, password: password)
			}
		case let passkeyAssertion as ASAuthorizationPlatformPublicKeyCredentialAssertion:
			Task {
				do {
					guard let assertion = try PasskeyAssertionRequester.encode(passkeyAssertion) else { return }
					await self.signIn(withPasskeyAssertion: assertion)
				} catch {
					self.presentAlertController(title: L10n.Onboarding.signInErrorTitle, message: error.localizedDescription)
				}
			}
		default: break
		}
	}

	func authorizationController(controller: ASAuthorizationController, didCompleteWithError error: Error) {
		guard controller !== self.existingAccountAuthorizationController else { return }

		var message = ""
		if let error = error as? ASAuthorizationError {
			switch error.code {
			case .canceled: break
			case .failed:
				message = L10n.Onboarding.appleAuthenticationFailedMessage
			case .invalidResponse:
				message = L10n.Onboarding.appleInvalidResponseMessage
			case .notHandled:
				message = L10n.Onboarding.appleAuthenticationNotHandledMessage
			default: break
			}
		}

		if !message.isEmpty {
			self.presentAlertController(title: L10n.error, message: message)
		}
	}
}

// MARK: - ASAuthorizationControllerPresentationContextProviding
extension SignInTableViewController: ASAuthorizationControllerPresentationContextProviding {
	func presentationAnchor(for controller: ASAuthorizationController) -> ASPresentationAnchor {
		return view.window ?? UIWindow()
	}
}

// MARK: - UIAdaptivePresentationControllerDelegate
extension SignInTableViewController: UIAdaptivePresentationControllerDelegate {
	func presentationControllerDidDismiss(_ presentationController: UIPresentationController) {
		self.onDismiss?()
	}
}

// MARK: - TwoFactorChallengeDelegate
extension SignInTableViewController: TwoFactorChallengeDelegate {
	func twoFactorChallengeDidSucceed(authToken: String) {
		self.completeSignIn(authToken: authToken)
	}

	func twoFactorChallengeDidExpire() {
		self.navigationController?.popViewController(animated: true)
		self.presentAlertController(
			title: L10n.Onboarding.twoFactorExpiredTitle,
			message: L10n.Onboarding.twoFactorExpiredMessage
		)
	}
}
