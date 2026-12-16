//
//  CatalogEditorTranslationKey.swift
//  Kurozora
//
//  Created by Khoren Katklian on 16/12/2026.
//  Copyright © 2026 Kurozora. All rights reserved.
//

/// The key of a field written in one language.
struct CatalogEditorTranslationKey: Hashable {
	// MARK: - Properties
	/// The code of the language.
	let locale: String

	/// The name of the translated attribute.
	let attribute: String

	/// The key of the field.
	var key: String {
		return "translations." + self.locale + "." + self.attribute
	}

	// MARK: - Initializers
	/// Creates the translation key of a field.
	///
	/// - Parameters:
	///    - locale: The code of the language.
	///    - attribute: The name of the translated attribute.
	init(locale: String, attribute: String) {
		self.locale = locale
		self.attribute = attribute
	}

	/// Reads the language and attribute of a field key.
	///
	/// - Parameter key: The key of the field.
	init?(key: String) {
		let parts = key.split(separator: ".", maxSplits: 2).map(String.init)

		guard parts.count == 3, parts[0] == "translations", !parts[1].isEmpty, !parts[2].isEmpty else { return nil }

		self.locale = parts[1]
		self.attribute = parts[2]
	}
}
