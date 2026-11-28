//
//  PasskeyRegistrationRequester.swift
//  Kurozora
//
//  Created by Khoren Katklian on 28/11/2026.
//  Copyright © 2026 Kurozora. All rights reserved.
//

import AuthenticationServices
import KurozoraKit
import UIKit

// MARK: - PasskeyRegistrationRequester
/// Requests a new passkey from the device.
final class PasskeyRegistrationRequester: NSObject {
	// MARK: - Properties
	/// The controller running the authorization request.
	private var authorizationController: ASAuthorizationController?

	/// The continuation that receives the encoded registration.
	private var continuation: CheckedContinuation<String?, Error>?

	/// The window that presents the passkey sheet.
	private weak var presentationWindow: UIWindow?

	// MARK: - Functions
	/// Returns a new passkey for the given options encoded as WebAuthn JSON.
	///
	/// - Parameters:
	///    - options: The options the new passkey answers.
	///    - viewController: The view controller presenting the passkey sheet.
	///
	/// - Returns: The encoded registration, or `nil` when the user cancels.
	func registration(with options: PasskeyCreationOptions.Attributes?, presentingFrom viewController: UIViewController) async throws -> String? {
		guard
			let options,
			let challenge = Data(base64URLEncoded: options.challenge),
			let userID = Data(base64URLEncoded: options.user.id)
		else {
			throw PasskeyAssertionError.unusableOptions
		}

		let provider = ASAuthorizationPlatformPublicKeyCredentialProvider(relyingPartyIdentifier: options.relyingParty.id)
		let request = provider.createCredentialRegistrationRequest(challenge: challenge, name: options.user.name, userID: userID)

		if #available(iOS 17.4, macCatalyst 17.4, *) {
			request.excludedCredentials = options.excludeCredentials.compactMap { credential in
				Data(base64URLEncoded: credential.id).map { ASAuthorizationPlatformPublicKeyCredentialDescriptor(credentialID: $0) }
			}
		}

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

	/// Resumes the caller with the given result.
	///
	/// - Parameter result: The encoded registration or the error that ended the request.
	private func finish(with result: Result<String?, Error>) {
		self.continuation?.resume(with: result)
		self.continuation = nil
		self.authorizationController = nil
	}
}

// MARK: - ASAuthorizationControllerDelegate
extension PasskeyRegistrationRequester: ASAuthorizationControllerDelegate {
	func authorizationController(controller: ASAuthorizationController, didCompleteWithAuthorization authorization: ASAuthorization) {
		guard
			let registration = authorization.credential as? ASAuthorizationPlatformPublicKeyCredentialRegistration,
			let attestationObject = registration.rawAttestationObject
		else {
			self.finish(with: .failure(PasskeyAssertionError.unusableOptions))
			return
		}

		let credentialID = registration.credentialID.base64URLEncodedString()
		let publicKeyCredential = PublicKeyCredentialRegistration(
			id: credentialID,
			rawId: credentialID,
			type: "public-key",
			response: PublicKeyCredentialRegistration.Response(
				clientDataJSON: registration.rawClientDataJSON.base64URLEncodedString(),
				attestationObject: attestationObject.base64URLEncodedString(),
				transports: ["internal", "hybrid"]
			),
			authenticatorAttachment: "platform",
			clientExtensionResults: [:]
		)

		do {
			let encodedCredential = try JSONEncoder().encode(publicKeyCredential)
			self.finish(with: .success(String(data: encodedCredential, encoding: .utf8)))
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
extension PasskeyRegistrationRequester: ASAuthorizationControllerPresentationContextProviding {
	func presentationAnchor(for controller: ASAuthorizationController) -> ASPresentationAnchor {
		return self.presentationWindow ?? UIWindow()
	}
}

// MARK: - PublicKeyCredentialRegistration
/// A new passkey in the WebAuthn JSON format the server verifies.
private struct PublicKeyCredentialRegistration: Encodable {
	/// The Base64URL-encoded credential ID.
	let id: String

	/// The Base64URL-encoded credential ID.
	let rawId: String

	/// The type of the credential.
	let type: String

	/// The attested response of the authenticator.
	let response: Response

	/// How the authenticator is attached to the device.
	let authenticatorAttachment: String

	/// The results of the client extensions.
	let clientExtensionResults: [String: String]

	/// The attested response of an authenticator.
	struct Response: Encodable {
		/// The Base64URL-encoded client data.
		let clientDataJSON: String

		/// The Base64URL-encoded attestation object.
		let attestationObject: String

		/// The ways the passkey can reach the server.
		let transports: [String]
	}
}
