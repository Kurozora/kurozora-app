//
//  EditableField+Copy.swift
//  Kurozora
//
//  Created by Khoren Katklian on 16/12/2026.
//  Copyright © 2026 Kurozora. All rights reserved.
//

import Foundation
import KurozoraKit

extension EditableField {
	/// Returns an empty copy of the field under another key and name.
	///
	/// - Parameters:
	///    - key: The key of the copy.
	///    - name: The name of the copy.
	///
	/// - Returns: The copy of the field.
	///
	/// - Throws: An error when the field can't be encoded.
	func emptyCopy(key: String, name: String) throws -> EditableField {
		let encodedField = try JSONEncoder().encode(self)

		guard var fieldObject = try JSONSerialization.jsonObject(with: encodedField) as? [String: Any] else {
			throw DecodingError.dataCorrupted(DecodingError.Context(codingPath: [], debugDescription: "The field isn't an object."))
		}

		fieldObject["field"] = key
		fieldObject["name"] = name
		fieldObject["value"] = NSNull()

		let copiedField = try JSONSerialization.data(withJSONObject: fieldObject)
		return try JSONDecoder().decode(EditableField.self, from: copiedField)
	}
}
