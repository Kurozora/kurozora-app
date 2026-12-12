//
//  JournalViewMode.swift
//  Kurozora
//
//  Created by Khoren Katklian on 22/11/2026.
//  Copyright © 2026 Kurozora. All rights reserved.
//

import UIKit

/// The ways the Journal can present the user's viewings.
enum JournalViewMode: Int, CaseIterable {
	/// The viewings grouped by day.
	case list = 0

	/// The viewings with a lane per anime.
	case graph = 1

	/// Every anime as a bar along a time axis.
	case timeline = 2

	/// The viewings of a month at a glance.
	case calendar = 3

	// MARK: - Properties
	/// The name of the view mode.
	var title: String {
		switch self {
		case .list: return L10n.list
		case .graph: return L10n.journalGraph
		case .timeline: return L10n.journalTimeline
		case .calendar: return L10n.calendar
		}
	}

	/// The symbol of the view mode.
	var image: UIImage? {
		switch self {
		case .list: return UIImage(systemName: "list.bullet")
		case .graph: return UIImage(systemName: "arrow.triangle.branch")
		case .timeline: return UIImage(systemName: "chart.bar.doc.horizontal")
		case .calendar: return UIImage(systemName: "calendar")
		}
	}
}

// MARK: - UserSettings
extension UserSettings {
	/// Returns the view mode the Journal presents the user's viewings in.
	static var journalViewMode: JournalViewMode {
		return JournalViewMode(rawValue: self.shared.integer(forKey: UserSettingsKey.journalViewMode.rawValue)) ?? .list
	}
}
