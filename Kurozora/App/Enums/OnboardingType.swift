//
//  OnboardingType.swift
//  Kurozora
//
//  Created by Khoren Katklian on 23/09/2019.
//  Copyright © 2019 Kurozora. All rights reserved.
//

import UIKit

extension AccountOnboarding {
	/// Set of available onboarding text field types.
	enum TextField: Int, CaseIterable {
		// MARK: - Cases
		/// Username cell type.
		case username = 0

		/// Email cell type.
		case email = 1

		/// Password cell type.
		case password = 2

		/// New password cell type.
		case newPassword = 3

		/// One Time Code cell type.
		case oneTimeCode = 4

		/// Confirm new password cell type.
		case confirmNewPassword = 5

		// MARK: - Properties
		/// An array containing all Sign in with Apple cell types.
		static let siwaCases: [TextField] = [.username]

		/// An array containing only sign up cell types.
		static let signUpCases: [TextField] = [.username, .email, .newPassword, .confirmNewPassword]

		/// An array containing only sign in cell types.
		static let signInCases: [TextField] = [.email, .password]

		/// An array containing only reset password cell types.
		static let resetCases: [TextField] = [.email]

		/// An array containing only two-factor cell types.
		static let twoFactorCases: [TextField] = [.oneTimeCode]

		/// The text type of a text field type.
		var textType: UITextField.TextType {
			switch self {
			case .username:
				return .username
			case .email:
				return .emailAddress
			case .password, .newPassword, .confirmNewPassword:
				return .password
			case .oneTimeCode:
				return .oneTimeCode
			}
		}

		/// The text type of a text field type.
		var textContentType: UITextContentType {
			switch self {
			case .username, .email:
				return .username
			case .password:
				return .password
			case .newPassword, .confirmNewPassword:
				return .newPassword
			case .oneTimeCode:
				return .oneTimeCode
			}
		}

		/// The rules a suggested strong password follows.
		var passwordRules: UITextInputPasswordRules? {
			switch self {
			case .newPassword, .confirmNewPassword:
				return UITextInputPasswordRules(descriptor: "minlength: 5; maxlength: 255; required: lower; required: upper; required: digit; required: special;")
			default:
				return nil
			}
		}
	}
}
