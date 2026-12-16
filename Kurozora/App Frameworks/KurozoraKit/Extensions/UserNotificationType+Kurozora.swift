//
//  UserNotificationType+Kurozora.swift
//  Kurozora
//
//  Created by Khoren Katklian on 04/08/2022.
//  Copyright © 2022 Kurozora. All rights reserved.
//

import KurozoraKit
import UIKit

extension UserNotificationType {
	// MARK: - Properties
	/// The string value of a user notification type.
	var stringValue: String {
		switch self {
		case .session:
			return L10n.newSession
		case .follower:
			return L10n.follower
		case .feedMessageReply, .feedMessageReShare:
			return L10n.message
		case .userMention:
			return L10n.mention
		case .newEpisode, .newEpisodes:
			return L10n.newEpisode
		case .libraryImportFinished:
			return L10n.libraryImport
		case .subscriptionStatus:
			return L10n.subscriptionUpdate
		case .userTimedOut, .userTimeoutExpired:
			return L10n.moderation
		case .newDigest:
			return L10n.digest
		case .contributionReviewed:
			return L10n.yourContributions
		case .other:
			return L10n.other
		}
	}

	/// The image value of a user notification type cell.
	var iconValue: UIImage? {
		switch self {
		case .session:
            return .Icons.clockArrowCirclepath
		case .follower:
            return .Icons.person2
		case .feedMessageReply, .feedMessageReShare, .userMention:
            return .Icons.message
		case .newEpisode, .newEpisodes:
            return .Icons.tvSparkles
		case .libraryImportFinished:
            return .Icons.library
		case .subscriptionStatus:
            return .Icons.lockOpen
		case .userTimedOut, .userTimeoutExpired:
            return .Icons.shieldCheckered
		case .newDigest:
            return .Icons.libraryChartBarXaxisAscendingBadgeClock
		case .contributionReviewed:
			return .Icons.checkmarkSeal
		case .other:
            return .Icons.appBadge
		}
	}
}
