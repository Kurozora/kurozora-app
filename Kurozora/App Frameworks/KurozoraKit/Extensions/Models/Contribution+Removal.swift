//
//  Contribution+Removal.swift
//  Kurozora
//
//  Created by Khoren Katklian on 16/12/2026.
//  Copyright © 2026 Kurozora. All rights reserved.
//

import KurozoraKit

extension Contribution {
	/// Whether the merge or delete is a merge.
	var isMerge: Bool {
		return self.attributes.kind == .merge
	}

	/// Whether the signed in user asked for the contribution.
	var isAskedByCurrentUser: Bool {
		guard let currentUserID = User.current?.id else { return false }
		return self.relationships?.users?.data.first?.id == currentUserID
	}

	/// The line that says when a waiting delete or merge happens.
	var removalStatusText: String? {
		guard self.attributes.status == .pending else { return nil }

		guard let takesEffectAt = self.attributes.takesEffectAt else {
			return L10n.waitsForOwner
		}

		let date = takesEffectAt.formatted(date: .abbreviated, time: .shortened)
		return self.isMerge ? L10n.mergingOn(date) : L10n.deletingOn(date)
	}

	/// The lines that describe a delete or merge.
	var removalSummary: String? {
		let author = self.relationships?.users?.data.first?.attributes.username
		let lines = [self.removalStatusText, author.map { L10n.askedBy($0) }, self.attributes.note].compactMap { $0 }
		return lines.isEmpty ? nil : lines.joined(separator: "\n")
	}
}
