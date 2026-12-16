//
//  CatalogEditorRowDescription.swift
//  Kurozora
//
//  Created by Khoren Katklian on 16/12/2026.
//  Copyright © 2026 Kurozora. All rights reserved.
//

import KurozoraKit

/// The text and picture that describe a row of a row list.
struct CatalogEditorRowDescription: Hashable {
	// MARK: - Properties
	/// The text that names the row.
	let text: String

	/// The line under the row's text.
	let detail: String?

	/// The link to the row's picture.
	let imageURL: String?

	// MARK: - Initializers
	/// Creates a description with the given text, detail and picture.
	///
	/// - Parameters:
	///    - text: The text that names the row.
	///    - detail: The line under the row's text.
	///    - imageURL: The link to the row's picture.
	init(text: String, detail: String?, imageURL: String?) {
		self.text = text
		self.detail = detail
		self.imageURL = imageURL
	}

	/// Creates a description from the one the server sent.
	///
	/// - Parameter row: The server's description of the row.
	init(_ row: EditableField.Row) {
		self.text = row.text
		self.detail = row.detail
		self.imageURL = row.imageURL
	}
}
