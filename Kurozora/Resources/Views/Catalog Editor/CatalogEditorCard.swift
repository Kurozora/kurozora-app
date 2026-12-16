//
//  CatalogEditorCard.swift
//  Kurozora
//
//  Created by Khoren Katklian on 16/12/2026.
//  Copyright © 2026 Kurozora. All rights reserved.
//

import KurozoraKit

/// A group of fields the catalog editor shows together.
struct CatalogEditorCard {
	// MARK: - Properties
	/// The key of the section the card sits in.
	let sectionKey: String

	/// The name of the section the card sits in.
	let sectionName: String?

	/// The name shown above the card.
	let name: String?

	/// The keys of the card's fields.
	var fieldKeys: [String]

	/// Whether the card holds the fields written in each language.
	var isTranslationCard: Bool {
		return !self.fieldKeys.isEmpty && self.fieldKeys.allSatisfy { CatalogEditorTranslationKey(key: $0) != nil }
	}

	// MARK: - Functions
	/// Groups the fields into cards in page order.
	///
	/// - Parameter fields: The fields of the entry.
	///
	/// - Returns: The cards of the form.
	static func cards(from fields: [EditableField]) -> [CatalogEditorCard] {
		var cards: [CatalogEditorCard] = []
		var lastCardID: String?

		for field in fields {
			guard let sectionKey = field.section, let kind = field.kind, kind != .unknown else {
				continue
			}

			let isList = [.list, .relations, .rows].contains(kind)
			let cardID = isList ? sectionKey + "." + field.field : sectionKey + "." + (field.card ?? "")

			if !isList, cardID == lastCardID, let lastIndex = cards.indices.last {
				cards[lastIndex].fieldKeys.append(field.field)
				continue
			}

			let isFirstInSection = cards.last?.sectionKey != sectionKey
			let name = isList ? field.name : field.cardName ?? (isFirstInSection ? field.sectionName : nil)
			cards.append(CatalogEditorCard(sectionKey: sectionKey, sectionName: field.sectionName, name: name, fieldKeys: [field.field]))
			lastCardID = cardID
		}

		return cards
	}
}
