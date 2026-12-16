//
//  CatalogEditorChange.swift
//  Kurozora
//
//  Created by Khoren Katklian on 16/12/2026.
//  Copyright © 2026 Kurozora. All rights reserved.
//

/// A change the catalog editor lists before submitting it.
struct CatalogEditorChange: Hashable {
	// MARK: - Properties
	/// The title of the change.
	let title: String

	/// The line that describes the change.
	let summary: String

	/// Whether the change waits for review.
	let waitsForReview: Bool
}
