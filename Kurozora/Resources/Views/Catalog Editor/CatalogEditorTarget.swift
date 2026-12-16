//
//  CatalogEditorTarget.swift
//  Kurozora
//
//  Created by Khoren Katklian on 16/12/2026.
//  Copyright © 2026 Kurozora. All rights reserved.
//

import KurozoraKit

/// What the catalog editor suggests changes to.
enum CatalogEditorTarget {
	// MARK: - Cases
	/// An entry of the catalog.
	case entry(_ kind: ContributionEntryKind, _ entryID: String)

	/// A new entry of the catalog.
	case newEntry(_ kind: ContributionEntryKind)

	/// A new season of a show.
	case newSeason(showID: String)

	/// A new episode of a season.
	case newEpisode(seasonID: String)

	// MARK: - Properties
	/// The kind of the entry.
	var kind: ContributionEntryKind {
		switch self {
		case .entry(let kind, _), .newEntry(let kind):
			return kind
		case .newSeason:
			return .season
		case .newEpisode:
			return .episode
		}
	}

	/// The identifier of the entry when it exists.
	var entryID: String? {
		switch self {
		case .entry(_, let entryID):
			return entryID
		default:
			return nil
		}
	}

	// MARK: - Functions
	/// The request that fetches the fields of the entry.
	///
	/// - Returns: The request.
	func fieldsRequest() -> EditableFieldsRequest {
		switch self {
		case .entry(let kind, let entryID):
			return KService.editableFields(of: kind, entryID: entryID)
		case .newEntry(let kind):
			return KService.newEntryFields(of: kind)
		case .newSeason(let showID):
			return KService.newSeasonFields(showID: showID)
		case .newEpisode(let seasonID):
			return KService.newEpisodeFields(seasonID: seasonID)
		}
	}

	/// The request that submits the changes.
	///
	/// - Parameters:
	///    - values: The new value of each changed field.
	///    - seenValues: The value of each changed field when the editor opened.
	///
	/// - Returns: The request.
	func submitRequest(values: [String: ContributionValue], seenValues: [String: ContributionValue]) -> SubmitEditRequest {
		switch self {
		case .entry(let kind, let entryID):
			return KService.submitEdit(of: kind, entryID: entryID, values: values, seenValues: seenValues)
		case .newEntry(let kind):
			return KService.submitNewEntry(of: kind, values: values)
		case .newSeason(let showID):
			return KService.submitNewSeason(showID: showID, values: values)
		case .newEpisode(let seasonID):
			return KService.submitNewEpisode(seasonID: seasonID, values: values)
		}
	}
}
