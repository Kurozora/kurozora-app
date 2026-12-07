//
//  LibraryEmbedAppearance+Kurozora.swift
//  Kurozora
//
//  Created by Khoren Katklian on 09/12/2026.
//  Copyright © 2026 Kurozora. All rights reserved.
//

import KurozoraKit

extension LibraryEmbedAppearance {
	/// The string value of a library embed appearance.
	var stringValue: String {
		switch self {
		case .default:
			return L10n.default
		case .automatic:
			return L10n.automatic
		case .light:
			return L10n.light
		case .dark:
			return L10n.dark
		}
	}
}
