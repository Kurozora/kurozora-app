//
//  LocalLibraryEntry+Rendering.swift
//  Kurozora
//
//  Created by Khoren Katklian on 13/06/2026.
//  Copyright © 2026 Kurozora. All rights reserved.
//

import Foundation

extension LocalLibraryEntry {
	// MARK: - Properties
	/// The entry's duration in hours and minutes.
	var durationString: String {
		guard let durationCount = self.trackable?.durationCount?.intValue, durationCount > 0 else { return "-" }

		return Self.durationFormatter.string(from: TimeInterval(durationCount)) ?? "-"
	}

	/// The weekday and time the entry airs or publishes.
	var broadcastString: String {
		guard let airingDate = self.nextAiringDate else { return "-" }

		return airingDate.formatted(.dateTime.weekday(.wide).hour().minute())
	}

	/// The time until the entry next airs or publishes.
	var relativeBroadcastString: String? {
		guard let airingDate = self.nextAiringDate else { return nil }

		return airingDate.formatted(.relative(presentation: .named, unitsStyle: .abbreviated))
	}

	/// The formatter that renders a duration in hours and minutes.
	private static let durationFormatter: DateComponentsFormatter = {
		let formatter = DateComponentsFormatter()
		formatter.allowedUnits = [.hour, .minute]
		formatter.unitsStyle = .abbreviated
		return formatter
	}()
}
