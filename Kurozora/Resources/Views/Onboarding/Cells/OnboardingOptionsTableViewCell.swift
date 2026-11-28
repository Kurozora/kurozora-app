//
//  OnboardingOptionsTableViewCell.swift
//  Kurozora
//
//  Created by Khoren Katklian on 22/09/2019.
//  Copyright © 2019 Kurozora. All rights reserved.
//

import AuthenticationServices
import UIKit

@objc protocol OnboardingOptionsTableViewCellDelegate: AnyObject {
	@MainActor
	func handleAuthorizationAppleIDButtonPress()
	@MainActor
	func handleForgotPasswordButtonPress()
	@MainActor
	func handleRegisterButtonPress()
	@MainActor
	@objc optional func handlePasskeyButtonPress()
}

class OnboardingOptionsTableViewCell: OnboardingBaseTableViewCell {
	// MARK: - IBOutlets
	@IBOutlet weak var forgotPasswordButton: KButton!
	@IBOutlet weak var orLabel: KSecondaryLabel!
	@IBOutlet weak var registerPasswordButton: KButton!
	@IBOutlet weak var optionsStackView: UIStackView?
	@IBOutlet weak var promotionalImageView: UIImageView?
	@IBOutlet weak var descriptionLabel: KLabel?

	// MARK: - Properties
	weak var delegate: OnboardingOptionsTableViewCellDelegate?

	// MARK: - View
	nonisolated override func awakeFromNib() {
		super.awakeFromNib()

		MainActor.assumeIsolated {
			self.forgotPasswordButton.addTarget(self, action: #selector(self.forgotPasswordButtonPressed), for: .touchUpInside)
			self.registerPasswordButton.addTarget(self, action: #selector(self.registerButtonPressed), for: .touchUpInside)
			self.setupProviderSignInView()
		}
	}

	// MARK: - Functions
	/// Configure the cell with the given details.
	override func configureCell() {
		self.forgotPasswordButton.setTitle(L10n.Onboarding.forgotPasswordOptionsButton, for: .normal)
		self.orLabel.text = L10n.Onboarding.onboardingOrSeparator
		self.registerPasswordButton.setTitle(L10n.Onboarding.registerOptionsButton, for: .normal)
		self.descriptionLabel?.text = L10n.Onboarding.onboardingDescription
	}

	/// Places the Sign in with Apple and passkey buttons above the join button.
	func setupProviderSignInView() {
		let style: ASAuthorizationAppleIDButton.Style = KThemeStyle.isNightTheme() ? .white : .black
		let authorizationButton = ASAuthorizationAppleIDButton(type: .default, style: style)
		authorizationButton.addConstraint(authorizationButton.heightAnchor.constraint(equalToConstant: 40))
		authorizationButton.addConstraint(authorizationButton.widthAnchor.constraint(equalToConstant: 220))
		authorizationButton.addTarget(self, action: #selector(self.handleAuthorizationAppleIDButtonPress), for: .touchUpInside)

		var providerViews: [UIView] = [authorizationButton]

		if #available(iOS 16.0, macCatalyst 16.0, *) {
			providerViews.append(self.makePasskeyButton(cornerRadius: authorizationButton.cornerRadius))
		}

		let orLabel = KSecondaryLabel()
		orLabel.text = L10n.Onboarding.onboardingOrSeparator
		orLabel.font = .preferredFont(forTextStyle: .subheadline)
		providerViews.append(orLabel)

		guard
			let optionsStackView = self.optionsStackView,
			let registerIndex = optionsStackView.arrangedSubviews.firstIndex(of: self.registerPasswordButton)
		else { return }

		for (offset, providerView) in providerViews.enumerated() {
			optionsStackView.insertArrangedSubview(providerView, at: registerIndex + offset)
		}
	}

	/// Returns the button that signs in with a passkey.
	///
	/// - Parameter cornerRadius: The corner radius of the Sign in with Apple button.
	///
	/// - Returns: The passkey button.
	private func makePasskeyButton(cornerRadius: CGFloat) -> UIButton {
		var configuration = UIButton.Configuration.filled()
		configuration.title = L10n.signInWithPasskey
		configuration.image = UIImage(systemName: "person.badge.key.fill")
		configuration.imagePadding = 6
		configuration.preferredSymbolConfigurationForImage = UIImage.SymbolConfiguration(pointSize: 10, weight: .medium)
		configuration.baseBackgroundColor = KThemePicker.tintColor.colorValue
		configuration.baseForegroundColor = KThemePicker.tintedButtonTextColor.colorValue
		configuration.cornerStyle = .fixed
		configuration.background.cornerRadius = cornerRadius
		configuration.titleTextAttributesTransformer = UIConfigurationTextAttributesTransformer { incoming in
			var outgoing = incoming
			outgoing.font = .systemFont(ofSize: 15.2, weight: .medium)
			return outgoing
		}

		let passkeyButton = UIButton(configuration: configuration)
		passkeyButton.translatesAutoresizingMaskIntoConstraints = false
		passkeyButton.addTarget(self, action: #selector(self.handlePasskeyButtonPress), for: .touchUpInside)

		NSLayoutConstraint.activate([
			passkeyButton.heightAnchor.constraint(equalToConstant: 40),
			passkeyButton.widthAnchor.constraint(equalToConstant: 220)
		])

		return passkeyButton
	}

	/// Handles the passkey button press.
	@objc func handlePasskeyButtonPress() {
		self.delegate?.handlePasskeyButtonPress?()
	}

	/// Handles the Apple ID button press.
	@objc func handleAuthorizationAppleIDButtonPress() {
		self.delegate?.handleAuthorizationAppleIDButtonPress()
	}

	/// Handles the forgot password button press.
	@objc func forgotPasswordButtonPressed() {
		self.delegate?.handleForgotPasswordButtonPress()
	}

	/// Handles the register button press.
	@objc func registerButtonPressed() {
		self.delegate?.handleRegisterButtonPress()
	}
}
