//
//  DynamicThemeSchedule.swift
//  Kurozora
//
//  Created by Khoren Katklian on 30/11/2026.
//  Copyright © 2026 Kurozora. All rights reserved.
//

import CoreLocation

/// The theme stages of one day.
struct DynamicThemeSchedule {
	// MARK: - Properties
	/// The start of the day the schedule covers.
	let day: Date

	/// The place the schedule is calculated for.
	let coordinate: CLLocationCoordinate2D

	/// The time each stage starts on the day.
	let stageStarts: [ThemeStage: Date]

	/// The sun's highest altitude on the day.
	private let peakAltitude: Double

	/// The moment the sun is highest on the day.
	private let solarNoon: Date

	/// The schedule calculated last.
	private static var cachedSchedule: DynamicThemeSchedule?

	// MARK: - Initializers
	/// Creates the schedule of the day that contains the given date.
	///
	/// - Parameters:
	///    - date: A moment in the day to schedule.
	///    - coordinate: The place to schedule the day for.
	init(date: Date, coordinate: CLLocationCoordinate2D) {
		let day = Calendar.current.startOfDay(for: date)
		let sampleInterval: TimeInterval = 120
		let samples = (0...720).map { index in
			let moment = day.addingTimeInterval(TimeInterval(index) * sampleInterval)
			return (moment: moment, altitude: SolarPosition.altitude(at: moment, coordinate: coordinate))
		}
		let peak = samples.max { $0.altitude < $1.altitude } ?? (moment: day, altitude: 0)

		self.day = day
		self.coordinate = coordinate
		self.peakAltitude = peak.altitude
		self.solarNoon = peak.moment

		var stageStarts: [ThemeStage: Date] = [:]
		var previousStage = Self.stage(altitude: samples[0].altitude, isRising: samples[0].moment < peak.moment, peakAltitude: peak.altitude)
		for sample in samples.dropFirst() {
			let stage = Self.stage(altitude: sample.altitude, isRising: sample.moment < peak.moment, peakAltitude: peak.altitude)
			if stage != previousStage, stageStarts[stage] == nil {
				stageStarts[stage] = sample.moment
			}
			previousStage = stage
		}
		self.stageStarts = stageStarts
	}

	// MARK: - Functions
	/// Returns the schedule of the day that contains the given date.
	///
	/// - Parameters:
	///    - date: A moment in the day to schedule.
	///    - coordinate: The place to schedule the day for.
	///
	/// - Returns: the schedule of the day.
	static func schedule(for date: Date, coordinate: CLLocationCoordinate2D) -> DynamicThemeSchedule {
		let day = Calendar.current.startOfDay(for: date)
		if let cachedSchedule = self.cachedSchedule,
		   cachedSchedule.day == day,
		   abs(cachedSchedule.coordinate.latitude - coordinate.latitude) < 0.1,
		   abs(cachedSchedule.coordinate.longitude - coordinate.longitude) < 0.1 {
			return cachedSchedule
		}

		let schedule = DynamicThemeSchedule(date: date, coordinate: coordinate)
		self.cachedSchedule = schedule
		return schedule
	}

	/// Returns the stage at the given moment of the day.
	///
	/// - Parameter date: The moment to find the stage for.
	///
	/// - Returns: the stage the sun is in at that moment.
	func stage(at date: Date) -> ThemeStage {
		let altitude = SolarPosition.altitude(at: date, coordinate: self.coordinate)
		return Self.stage(altitude: altitude, isRising: date < self.solarNoon, peakAltitude: self.peakAltitude)
	}

	/// Returns the stage of the given sun position.
	///
	/// - Parameters:
	///    - altitude: The sun's altitude in degrees.
	///    - isRising: Whether the sun is before its highest point.
	///    - peakAltitude: The sun's highest altitude on the day.
	///
	/// - Returns: the stage of the sun position.
	private static func stage(altitude: Double, isRising: Bool, peakAltitude: Double) -> ThemeStage {
		if altitude < -6 {
			return .night
		} else if altitude < 0 {
			return isRising ? .dawn : .dusk
		} else if altitude >= peakAltitude / 2 {
			return .midday
		} else if isRising {
			return .morning
		}

		return altitude < min(6, peakAltitude / 4) ? .goldenHour : .afternoon
	}
}
