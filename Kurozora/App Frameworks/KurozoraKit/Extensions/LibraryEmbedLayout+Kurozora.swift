//
//  LibraryEmbedLayout+Kurozora.swift
//  Kurozora
//
//  Created by Khoren Katklian on 09/12/2026.
//  Copyright © 2026 Kurozora. All rights reserved.
//

import KurozoraKit

extension LibraryEmbedLayout {
	/// The string value of a library embed layout.
	var stringValue: String {
		switch self {
		case .row:
			return L10n.row
		case .vertical:
			return L10n.vertical
		case .grid:
			return L10n.grid
		}
	}
}
