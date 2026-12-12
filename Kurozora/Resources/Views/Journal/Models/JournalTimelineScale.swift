//
//  JournalTimelineScale.swift
//  Kurozora
//
//  Created by Khoren Katklian on 23/11/2026.
//  Copyright © 2026 Kurozora. All rights reserved.
//

import UIKit

/// The days of the Journal timeline mapped to horizontal positions.
struct JournalTimelineScale: Equatable {
	// MARK: - Properties
	/// The first day of the timeline.
	let rangeStart: Date

	/// The last day of the timeline.
	let rangeEnd: Date

	/// The width of the whole timeline.
	let width: CGFloat

	/// The calendar that defines days.
	private static let calendar = Calendar.current

	/// The number of days the timeline spans.
	var dayCount: Int {
		Self.dayCount(from: self.rangeStart, to: self.rangeEnd)
	}

	/// The width of a day.
	var dayWidth: CGFloat {
		self.width / CGFloat(self.dayCount)
	}

	// MARK: - Functions
	/// Returns the number of days between the given dates.
	///
	/// - Parameters:
	///    - rangeStart: The first day.
	///    - rangeEnd: The last day.
	///
	/// - Returns: The number of days, at least one.
	static func dayCount(from rangeStart: Date, to rangeEnd: Date) -> Int {
		max(self.calendar.dateComponents([.day], from: rangeStart, to: rangeEnd).day ?? 1, 1)
	}

	/// Returns the horizontal position of the middle of the given day.
	///
	/// - Parameter date: The day to place.
	///
	/// - Returns: The horizontal position of the day.
	func xPosition(for date: Date) -> CGFloat {
		let middleOfDay = Self.calendar.startOfDay(for: date).addingTimeInterval(12 * 60 * 60)
		return self.offset(for: middleOfDay)
	}

	/// Returns the horizontal position of the given moment.
	///
	/// - Parameter date: The moment to place.
	///
	/// - Returns: The horizontal position of the moment.
	func offset(for date: Date) -> CGFloat {
		let totalSeconds = max(self.rangeEnd.timeIntervalSince(self.rangeStart), 1)
		return CGFloat(date.timeIntervalSince(self.rangeStart) / totalSeconds) * self.width
	}

	/// Returns the moment at the given horizontal position.
	///
	/// - Parameter x: The horizontal position.
	///
	/// - Returns: The moment at the position.
	func date(atX x: CGFloat) -> Date {
		guard self.width > 0 else { return self.rangeStart }

		let totalSeconds = self.rangeEnd.timeIntervalSince(self.rangeStart)
		return self.rangeStart.addingTimeInterval(totalSeconds * Double(x / self.width))
	}
}
