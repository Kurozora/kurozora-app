//
//  CatalogEditorRow.swift
//  Kurozora
//
//  Created by Khoren Katklian on 16/12/2026.
//  Copyright © 2026 Kurozora. All rights reserved.
//

import Foundation

/// A row of the catalog editor.
enum CatalogEditorRow: Hashable {
	// MARK: - Cases
	/// The input of a field.
	case field(_ key: String)

	/// An item of a list field.
	case listItem(_ key: String, _ index: Int)

	/// The input that adds an item to a list field.
	case addListItem(_ key: String)

	/// An entry of a relation list field.
	case relation(_ key: String, _ index: Int)

	/// The row that shows the rest of a relation list field.
	case moreRelations(_ key: String)

	/// The row that adds an entry to a relation list field.
	case addRelation(_ key: String)

	/// A row of a row list field.
	case row(_ key: String, _ index: Int)

	/// The row that loads more rows of a row list field.
	case moreRows(_ key: String)

	/// The row that adds a row to a row list field.
	case addRow(_ key: String)

	/// An image of an image list field.
	case image(_ key: String, _ uuid: String)

	/// An image uploading to an image list field.
	case imageUpload(_ key: String, _ id: UUID)

	/// The row that uploads an image to an image list field.
	case addImage(_ key: String)

	/// The row that picks the language of a card's translated fields.
	case language(_ key: String)

	/// The row that removes a language added in the editor.
	case removeLanguage(_ key: String)

	// MARK: - Properties
	/// The key of the row's field.
	var fieldKey: String {
		switch self {
		case .field(let key), .listItem(let key, _), .addListItem(let key), .relation(let key, _), .moreRelations(let key), .addRelation(let key), .row(let key, _), .moreRows(let key), .addRow(let key), .image(let key, _), .imageUpload(let key, _), .addImage(let key), .language(let key), .removeLanguage(let key):
			return key
		}
	}
}
