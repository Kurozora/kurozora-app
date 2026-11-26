//
//  SignInWithAppleTableViewController.swift
//  Kurozora
//
//  Created by Khoren Katklian on 28/02/2020.
//  Copyright © 2020 Kurozora. All rights reserved.
//

import AuthenticationServices
import KurozoraKit
import UIKit

class SignInWithAppleTableViewController: ServiceTableViewController {
	// MARK: - Properties
	/// A Boolean value indicating whether a Sign in with Apple request is in progress.
	private var isSigningInWithApple = false

	// MARK: - Initializers
	init() {
		super.init(style: .grouped)
	}

	required init?(coder: NSCoder) {
		super.init(coder: coder)
	}

	// MARK: - View
	override func viewDidLoad() {
		super.viewDidLoad()

		self.title = L10n.signInWithApple

		// Configure properties
		self.previewImage = .Promotional.signinApple
		self.serviceType = .signInWithApple
	}

	// MARK: - Functions
	/// Links Sign in with Apple to the signed-in account.
	///
	/// - Parameters:
	///    - identityToken: The identity token returned by Sign in with Apple.
	///    - usesAppleEmail: Whether the account's email address is replaced with the Apple Account's email address.
	private func linkSignInWithApple(identityToken: String, usesAppleEmail: Bool) async {
		defer { self.isSigningInWithApple = false }

		do {
			_ = try await KService.linkSignInWithApple(withAppleIDToken: identityToken, usesAppleEmail: usesAppleEmail).response()
		} catch let error as APIError {
			self.presentAlertController(title: L10n.Onboarding.signInErrorTitle, message: error.message)
			return
		} catch {
			self.presentAlertController(title: L10n.Onboarding.signInErrorTitle, message: L10n.Onboarding.genericSignInErrorMessage)
			return
		}

		do {
			_ = try await KService.profileDetails().response()
		} catch {
			print("-----", error.localizedDescription)
		}

		self.dismiss(animated: true, completion: nil)
	}

	/// Returns the email address in the given Sign in with Apple identity token.
	///
	/// - Parameter identityToken: The identity token returned by Sign in with Apple.
	///
	/// - Returns: The email address in the token's claims.
	private func email(fromIdentityToken identityToken: String) -> String? {
		let segments = identityToken.split(separator: ".")
		guard segments.count == 3 else { return nil }

		var payload = segments[1]
			.replacingOccurrences(of: "-", with: "+")
			.replacingOccurrences(of: "_", with: "/")
		payload += String(repeating: "=", count: (4 - payload.count % 4) % 4)

		guard
			let payloadData = Data(base64Encoded: payload),
			let claims = try? JSONDecoder().decode(IdentityTokenClaims.self, from: payloadData)
		else { return nil }

		return claims.email
	}
}

// MARK: - IdentityTokenClaims
/// The claims read from a Sign in with Apple identity token.
private struct IdentityTokenClaims: Decodable {
	/// The email address the Apple Account shares.
	let email: String?
}

// MARK: - UITableViewDataSource
extension SignInWithAppleTableViewController {
	override func registerCells(for tableView: UITableView) -> [UITableViewCell.Type] {
		return [
			ServicePreviewTableViewCell.self,
			ServiceHeaderTableViewCell.self,
			ServiceFooterTableViewCell.self,
			SIWAButtonTableViewCell.self
		]
	}

	override func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
		switch Section(rawValue: indexPath.section) {
		case .body:
			guard let siwaButtonTableViewCell = tableView.dequeueReusableCell(withIdentifier: SIWAButtonTableViewCell.self, for: indexPath) else {
				fatalError("Cannot dequeue reusable cell with identifier \(SIWAButtonTableViewCell.reuseID)")
			}
			siwaButtonTableViewCell.onboardingFooterTableViewCellDelegate = self
			return siwaButtonTableViewCell
		default:
			return super.tableView(tableView, cellForRowAt: indexPath)
		}
	}
}

// MARK: - OnboardingOptionsTableViewCellDelegate
extension SignInWithAppleTableViewController: OnboardingOptionsTableViewCellDelegate {
	func handleAuthorizationAppleIDButtonPress() {
		let appleIDProvider = ASAuthorizationAppleIDProvider()
		let request = appleIDProvider.createRequest()
		request.requestedScopes = [.email]

		let authorizationController = ASAuthorizationController(authorizationRequests: [request])
		authorizationController.delegate = self
		authorizationController.presentationContextProvider = self
		authorizationController.performRequests()
	}

	func handleForgotPasswordButtonPress() {}
	func handleRegisterButtonPress() {}
}

// MARK: - ASAuthorizationControllerDelegate
extension SignInWithAppleTableViewController: ASAuthorizationControllerDelegate {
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

			guard
				let appleEmail = appleIDCredential.email ?? self.email(fromIdentityToken: identityTokenString),
				let currentEmail = User.current?.attributes.email,
				appleEmail.caseInsensitiveCompare(currentEmail) != .orderedSame
			else {
				Task {
					await self.linkSignInWithApple(identityToken: identityTokenString, usesAppleEmail: false)
				}
				return
			}

			let keepAppleEmailAction = UIAlertAction(title: appleEmail, style: .default) { [weak self] _ in
				guard let self = self else { return }
				Task {
					await self.linkSignInWithApple(identityToken: identityTokenString, usesAppleEmail: true)
				}
			}
			let keepCurrentEmailAction = UIAlertAction(title: currentEmail, style: .default) { [weak self] _ in
				guard let self = self else { return }
				Task {
					await self.linkSignInWithApple(identityToken: identityTokenString, usesAppleEmail: false)
				}
			}

			self.presentAlertController(
				title: L10n.Onboarding.siwaEmailChoiceTitle,
				message: L10n.Onboarding.siwaEmailChoiceMessage,
				defaultActionButtonTitle: L10n.cancel,
				handler: { [weak self] _ in
					self?.isSigningInWithApple = false
				},
				actions: [keepAppleEmailAction, keepCurrentEmailAction]
			)

			print("----------- Ended authorizationController() -----------")
		default: break
		}
	}

	func authorizationController(controller: ASAuthorizationController, didCompleteWithError error: Error) {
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
extension SignInWithAppleTableViewController: ASAuthorizationControllerPresentationContextProviding {
	func presentationAnchor(for controller: ASAuthorizationController) -> ASPresentationAnchor {
		return view.window ?? UIWindow()
	}
}
