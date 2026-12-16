//
//  ContributionActionRequest+Kurozora.swift
//  Kurozora
//
//  Created by Khoren Katklian on 16/12/2026.
//  Copyright © 2026 Kurozora. All rights reserved.
//

import KurozoraKit

extension ContributionActionRequest {
	/// The request confirmed with the given identity.
	///
	/// - Parameter identityConfirmation: The credential the user confirmed with.
	///
	/// - Returns: The confirmed request.
	func confirming(_ identityConfirmation: IdentityConfirmation) -> ContributionActionRequest {
		switch identityConfirmation {
		case .password(let password):
			return self.confirmingIdentity(password: password)
		case .appleIDToken(let appleIDToken):
			return self.confirmingIdentity(appleIDToken: appleIDToken)
		case .passkey(let passkey):
			return self.confirmingIdentity(passkey: passkey)
		}
	}
}
