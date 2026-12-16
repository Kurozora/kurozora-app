//
//  StaffContributionList.swift
//  Kurozora
//
//  Created by Khoren Katklian on 16/12/2026.
//  Copyright © 2026 Kurozora. All rights reserved.
//

import KurozoraKit

/// A list of contributions staff work through.
enum StaffContributionList {
	// MARK: - Cases
	/// The history of an entry.
	case history(_ kind: ContributionEntryKind, _ entryID: String)

	/// The contributions waiting for staff review.
	case reviewQueue

	/// The deleted entries.
	case deletedEntries

	// MARK: - Properties
	/// The title of the list.
	var title: String {
		switch self {
		case .history:
			return L10n.entryHistory
		case .reviewQueue:
			return L10n.reviewQueue
		case .deletedEntries:
			return L10n.deletedEntries
		}
	}

	// MARK: - Functions
	/// The request that fetches the list.
	///
	/// - Returns: The request.
	func request() -> ContributionListRequest {
		switch self {
		case .history(let kind, let entryID):
			return KService.entryHistory(of: kind, entryID: entryID)
		case .reviewQueue:
			return KService.staffReview()
		case .deletedEntries:
			return KService.deletedEntries()
		}
	}
}
