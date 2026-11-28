//
//  IdentityConfirmation.swift
//  Kurozora
//
//  Created by Khoren Katklian on 26/11/2026.
//  Copyright © 2026 Kurozora. All rights reserved.
//

import AuthenticationServices
import KurozoraKit
import UIKit

/// The credential that confirms it's the signed-in user.
enum IdentityConfirmation {
	/// The user's password.
	case password(String)

	/// An identity token returned by Sign in with Apple.
	case appleIDToken(String)

	/// A passkey assertion encoded as WebAuthn JSON.
	case passkey(String)
}

// MARK: - IdentityConfirmationMethod
/// A way the signed-in user can confirm it's them.
enum IdentityConfirmationMethod: String {
	/// One of the user's passkeys.
	case passkey

	/// The user's linked Apple Account.
	case apple

	/// The user's password.
	case password

	// MARK: - Properties
	/// The methods the signed-in user can confirm with.
	static var available: [IdentityConfirmationMethod] {
		var methods: [IdentityConfirmationMethod] = []

		if User.current?.attributes.passkeyIsEnabled ?? false {
			methods.append(.passkey)
		}

		if User.current?.attributes.siwaIsEnabled ?? false {
			methods.append(.apple)
		}

		methods.append(.password)
		return methods
	}

	/// The title of the action that switches to the method.
	var switchTitle: String {
		switch self {
		case .passkey:
			return L10n.usePasskey
		case .apple:
			return L10n.signInWithApple
		case .password:
			return L10n.usePassword
		}
	}
}

// MARK: - IdentityConfirmationChoice
/// The choice the user makes in the identity confirmation alert.
private enum IdentityConfirmationChoice {
	/// The user confirmed with the shown method.
	case confirm(password: String)

	/// The user switched to another method.
	case switchMethod(IdentityConfirmationMethod)

	/// The user canceled.
	case cancel
}

// MARK: - AppleIDTokenRequester
/// Requests a fresh identity token from Sign in with Apple.
final class AppleIDTokenRequester: NSObject {
	// MARK: - Properties
	/// The controller running the authorization request.
	private var authorizationController: ASAuthorizationController?

	/// The continuation that receives the identity token.
	private var continuation: CheckedContinuation<String?, Error>?

	/// The window that presents the authorization sheet.
	private weak var presentationWindow: UIWindow?

	// MARK: - Functions
	/// Returns a fresh identity token for the Apple Account on the device.
	///
	/// - Parameter viewController: The view controller presenting the authorization sheet.
	///
	/// - Returns: The identity token, or `nil` when the user cancels.
	func identityToken(presentingFrom viewController: UIViewController) async throws -> String? {
		self.presentationWindow = viewController.view.window

		let authorizationController = ASAuthorizationController(authorizationRequests: [ASAuthorizationAppleIDProvider().createRequest()])
		authorizationController.delegate = self
		authorizationController.presentationContextProvider = self
		self.authorizationController = authorizationController

		return try await withCheckedThrowingContinuation { continuation in
			self.continuation = continuation
			authorizationController.performRequests()
		}
	}

	/// Resumes the caller with the given result.
	///
	/// - Parameter result: The identity token or the error that ended the request.
	private func finish(with result: Result<String?, Error>) {
		self.continuation?.resume(with: result)
		self.continuation = nil
		self.authorizationController = nil
	}
}

// MARK: - ASAuthorizationControllerDelegate
extension AppleIDTokenRequester: ASAuthorizationControllerDelegate {
	func authorizationController(controller: ASAuthorizationController, didCompleteWithAuthorization authorization: ASAuthorization) {
		guard
			let appleIDCredential = authorization.credential as? ASAuthorizationAppleIDCredential,
			let identityTokenData = appleIDCredential.identityToken
		else {
			self.finish(with: .success(nil))
			return
		}

		self.finish(with: .success(String(data: identityTokenData, encoding: .utf8)))
	}

	func authorizationController(controller: ASAuthorizationController, didCompleteWithError error: any Error) {
		if (error as? ASAuthorizationError)?.code == .canceled {
			self.finish(with: .success(nil))
		} else {
			self.finish(with: .failure(error))
		}
	}
}

// MARK: - ASAuthorizationControllerPresentationContextProviding
extension AppleIDTokenRequester: ASAuthorizationControllerPresentationContextProviding {
	func presentationAnchor(for controller: ASAuthorizationController) -> ASPresentationAnchor {
		return self.presentationWindow ?? UIWindow()
	}
}

// MARK: - PasskeyAssertionError
/// An error that stops a passkey from confirming it's the user.
enum PasskeyAssertionError: LocalizedError {
	/// The server's passkey options can't be used.
	case unusableOptions

	var errorDescription: String? {
		return L10n.passkeyUnavailable
	}
}

// MARK: - PasskeyAssertionRequester
/// Requests a passkey assertion that confirms it's the signed-in user.
final class PasskeyAssertionRequester: NSObject {
	// MARK: - Properties
	/// The controller running the authorization request.
	private var authorizationController: ASAuthorizationController?

	/// The continuation that receives the encoded assertion.
	private var continuation: CheckedContinuation<String?, Error>?

	/// The window that presents the passkey sheet.
	private weak var presentationWindow: UIWindow?

	// MARK: - Functions
	/// Returns a passkey assertion encoded as WebAuthn JSON.
	///
	/// - Parameter viewController: The view controller presenting the passkey sheet.
	///
	/// - Returns: The encoded assertion, or `nil` when the user cancels.
	func assertion(presentingFrom viewController: UIViewController) async throws -> String? {
		let options = try await KService.passkeyConfirmationOptions().response().data.first?.attributes
		return try await self.assertion(with: options, presentingFrom: viewController)
	}

	/// Returns a passkey assertion for the given options encoded as WebAuthn JSON.
	///
	/// - Parameters:
	///    - options: The options the passkey answers.
	///    - viewController: The view controller presenting the passkey sheet.
	///
	/// - Returns: The encoded assertion, or `nil` when the user cancels.
	func assertion(with options: PasskeyOptions.Attributes?, presentingFrom viewController: UIViewController) async throws -> String? {
		guard
			let options,
			let challenge = Data(base64URLEncoded: options.challenge)
		else {
			throw PasskeyAssertionError.unusableOptions
		}

		let provider = ASAuthorizationPlatformPublicKeyCredentialProvider(relyingPartyIdentifier: options.relyingPartyID)
		let request = provider.createCredentialAssertionRequest(challenge: challenge)
		request.allowedCredentials = options.allowCredentials.compactMap { credential in
			Data(base64URLEncoded: credential.id).map { ASAuthorizationPlatformPublicKeyCredentialDescriptor(credentialID: $0) }
		}
		request.userVerificationPreference = ASAuthorizationPublicKeyCredentialUserVerificationPreference(rawValue: options.userVerification ?? "required")

		self.presentationWindow = viewController.view.window

		let authorizationController = ASAuthorizationController(authorizationRequests: [request])
		authorizationController.delegate = self
		authorizationController.presentationContextProvider = self
		self.authorizationController = authorizationController

		return try await withCheckedThrowingContinuation { continuation in
			self.continuation = continuation
			authorizationController.performRequests()
		}
	}

	/// Returns the given passkey assertion encoded as WebAuthn JSON.
	///
	/// - Parameter assertion: The assertion the passkey signed.
	///
	/// - Returns: The encoded assertion.
	static func encode(_ assertion: ASAuthorizationPlatformPublicKeyCredentialAssertion) throws -> String? {
		let credentialID = assertion.credentialID.base64URLEncodedString()
		let publicKeyCredential = PublicKeyCredentialAssertion(
			id: credentialID,
			rawId: credentialID,
			type: "public-key",
			response: PublicKeyCredentialAssertion.Response(
				clientDataJSON: assertion.rawClientDataJSON.base64URLEncodedString(),
				authenticatorData: assertion.rawAuthenticatorData.base64URLEncodedString(),
				signature: assertion.signature.base64URLEncodedString(),
				userHandle: assertion.userID.base64URLEncodedString()
			),
			clientExtensionResults: [:]
		)

		let encodedCredential = try JSONEncoder().encode(publicKeyCredential)
		return String(data: encodedCredential, encoding: .utf8)
	}

	/// Resumes the caller with the given result.
	///
	/// - Parameter result: The encoded assertion or the error that ended the request.
	private func finish(with result: Result<String?, Error>) {
		self.continuation?.resume(with: result)
		self.continuation = nil
		self.authorizationController = nil
	}
}

// MARK: - ASAuthorizationControllerDelegate
extension PasskeyAssertionRequester: ASAuthorizationControllerDelegate {
	func authorizationController(controller: ASAuthorizationController, didCompleteWithAuthorization authorization: ASAuthorization) {
		guard let assertion = authorization.credential as? ASAuthorizationPlatformPublicKeyCredentialAssertion else {
			self.finish(with: .success(nil))
			return
		}

		do {
			self.finish(with: .success(try Self.encode(assertion)))
		} catch {
			self.finish(with: .failure(error))
		}
	}

	func authorizationController(controller: ASAuthorizationController, didCompleteWithError error: any Error) {
		if (error as? ASAuthorizationError)?.code == .canceled {
			self.finish(with: .success(nil))
		} else {
			self.finish(with: .failure(error))
		}
	}
}

// MARK: - ASAuthorizationControllerPresentationContextProviding
extension PasskeyAssertionRequester: ASAuthorizationControllerPresentationContextProviding {
	func presentationAnchor(for controller: ASAuthorizationController) -> ASPresentationAnchor {
		return self.presentationWindow ?? UIWindow()
	}
}

// MARK: - PublicKeyCredentialAssertion
/// A passkey assertion in the WebAuthn JSON format the server verifies.
private struct PublicKeyCredentialAssertion: Encodable {
	/// The Base64URL-encoded credential ID.
	let id: String

	/// The Base64URL-encoded credential ID.
	let rawId: String

	/// The type of the credential.
	let type: String

	/// The signed response of the authenticator.
	let response: Response

	/// The results of the client extensions.
	let clientExtensionResults: [String: String]

	/// The signed response of an authenticator.
	struct Response: Encodable {
		/// The Base64URL-encoded client data.
		let clientDataJSON: String

		/// The Base64URL-encoded authenticator data.
		let authenticatorData: String

		/// The Base64URL-encoded signature.
		let signature: String

		/// The Base64URL-encoded user handle.
		let userHandle: String
	}
}

// MARK: - Data
extension Data {
	/// Creates data from the given Base64URL-encoded string.
	///
	/// - Parameter base64URLEncoded: The Base64URL-encoded string.
	init?(base64URLEncoded: String) {
		var base64 = base64URLEncoded
			.replacingOccurrences(of: "-", with: "+")
			.replacingOccurrences(of: "_", with: "/")
		base64.append(String(repeating: "=", count: (4 - base64.count % 4) % 4))
		self.init(base64Encoded: base64)
	}

	/// Returns the Base64URL-encoded string of the data.
	func base64URLEncodedString() -> String {
		return self.base64EncodedString()
			.replacingOccurrences(of: "+", with: "-")
			.replacingOccurrences(of: "/", with: "_")
			.replacingOccurrences(of: "=", with: "")
	}
}

// MARK: - UIViewController
extension UIViewController {
	/// Asks the signed-in user to confirm it's them before changing how they sign in.
	///
	/// - Parameters:
	///    - title: The alert's title.
	///    - actionTitle: The title of the action that confirms.
	///    - actionStyle: The style of the action that confirms.
	///
	/// - Returns: The credential the user confirmed with, or `nil` when they cancel.
	func confirmIdentity(title: String, actionTitle: String, actionStyle: UIAlertAction.Style = .default) async -> IdentityConfirmation? {
		return await self.confirmIdentity(
			title: title,
			message: L10n.confirmItsYouPasswordMessage,
			appleMessage: L10n.confirmItsYouAppleMessage,
			passkeyMessage: L10n.confirmItsYouPasskeyMessage,
			actionTitle: actionTitle,
			actionStyle: actionStyle
		)
	}

	/// Asks the signed-in user to confirm it's them before a destructive action.
	///
	/// - Parameters:
	///    - title: The alert's title.
	///    - message: The alert's message when confirming with a password.
	///    - appleMessage: The alert's message when confirming with Apple.
	///    - passkeyMessage: The alert's message when confirming with a passkey.
	///    - actionTitle: The title of the action that confirms.
	///    - actionStyle: The style of the action that confirms.
	///
	/// - Returns: The credential the user confirmed with, or `nil` when they cancel.
	func confirmIdentity(title: String, message: String, appleMessage: String, passkeyMessage: String, actionTitle: String, actionStyle: UIAlertAction.Style = .destructive) async -> IdentityConfirmation? {
		let methods = IdentityConfirmationMethod.available
		let lastMethod = UserSettings.identityConfirmationMethod.flatMap { IdentityConfirmationMethod(rawValue: $0) }
		var method = lastMethod.flatMap { methods.contains($0) ? $0 : nil } ?? methods[0]

		while true {
			let methodMessage = switch method {
			case .passkey: passkeyMessage
			case .apple: appleMessage
			case .password: message
			}
			let choice = await self.presentIdentityConfirmationAlert(
				title: title,
				message: methodMessage,
				method: method,
				otherMethods: methods.filter { $0 != method },
				actionTitle: actionTitle,
				actionStyle: actionStyle
			)

			switch choice {
			case .cancel:
				return nil
			case .switchMethod(let otherMethod):
				method = otherMethod
			case .confirm(let password):
				do {
					guard let identityConfirmation = try await self.identityConfirmation(with: method, password: password) else { continue }
					UserSettings.set(method.rawValue, forKey: .identityConfirmationMethod)
					return identityConfirmation
				} catch let error as APIError {
					self.presentAlertController(title: L10n.error, message: error.message)
					return nil
				} catch {
					self.presentAlertController(title: L10n.error, message: error.localizedDescription)
					return nil
				}
			}
		}
	}

	/// Returns the credential of the given method.
	///
	/// - Parameters:
	///    - method: The method the user confirms with.
	///    - password: The password the user entered.
	///
	/// - Returns: The credential, or `nil` when the user cancels.
	private func identityConfirmation(with method: IdentityConfirmationMethod, password: String) async throws -> IdentityConfirmation? {
		switch method {
		case .password:
			return .password(password)
		case .apple:
			return try await AppleIDTokenRequester().identityToken(presentingFrom: self).map { .appleIDToken($0) }
		case .passkey:
			return try await PasskeyAssertionRequester().assertion(presentingFrom: self).map { .passkey($0) }
		}
	}

	/// Shows the alert that confirms it's the user with the given method.
	///
	/// - Parameters:
	///    - title: The alert's title.
	///    - message: The alert's message.
	///    - method: The method the alert confirms with.
	///    - otherMethods: The methods the user can switch to.
	///    - actionTitle: The title of the action that confirms.
	///    - actionStyle: The style of the action that confirms.
	///
	/// - Returns: The choice the user made.
	private func presentIdentityConfirmationAlert(title: String, message: String, method: IdentityConfirmationMethod, otherMethods: [IdentityConfirmationMethod], actionTitle: String, actionStyle: UIAlertAction.Style) async -> IdentityConfirmationChoice {
		await withCheckedContinuation { continuation in
			let alertController = UIAlertController(title: title, message: message, preferredStyle: .alert)

			if method == .password {
				alertController.addTextField { textField in
					textField.placeholder = L10n.password
					textField.isSecureTextEntry = true
					textField.textContentType = .password
				}
			}

			alertController.addAction(UIAlertAction(title: actionTitle, style: actionStyle) { [weak alertController] _ in
				continuation.resume(returning: .confirm(password: alertController?.textFields?.first?.text ?? ""))
			})

			for otherMethod in otherMethods {
				alertController.addAction(UIAlertAction(title: otherMethod.switchTitle, style: .default) { _ in
					continuation.resume(returning: .switchMethod(otherMethod))
				})
			}

			alertController.addAction(UIAlertAction(title: L10n.cancel, style: .cancel) { _ in
				continuation.resume(returning: .cancel)
			})

			self.present(alertController, animated: true)
		}
	}
}
