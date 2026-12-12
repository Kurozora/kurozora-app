//
//  JournalTimelineRow.swift
//  Kurozora
//
//  Created by Khoren Katklian on 23/11/2026.
//  Copyright © 2026 Kurozora. All rights reserved.
//

import Foundation

/// A row of the Journal timeline.
struct JournalTimelineRow {
	/// The anime of the row.
	let series: JournalSeries

	/// The dated viewings of the anime, oldest first.
	let viewings: [JournalViewing]

	/// The days the anime was watched for the first time.
	let watchDates: [Date]

	/// The days the anime was rewatched after it was finished.
	let rewatchDates: [Date]

	/// The identifier of the row among expandable Journal rows.
	var id: String {
		"timeline-\(self.series.showID)"
	}
}
