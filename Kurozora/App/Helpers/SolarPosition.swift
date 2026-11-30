//
//  SolarPosition.swift
//  Kurozora
//
//  Created by Khoren Katklian on 30/11/2026.
//  Copyright © 2026 Kurozora. All rights reserved.
//

import CoreLocation

/// The position of the sun in the sky.
enum SolarPosition {
	// MARK: - Functions
	/// Returns the sun's altitude above the horizon in degrees.
	///
	/// - Parameters:
	///    - date: The moment to calculate the altitude for.
	///    - coordinate: The place to calculate the altitude for.
	///
	/// - Returns: the altitude in degrees, negative below the horizon.
	static func altitude(at date: Date, coordinate: CLLocationCoordinate2D) -> Double {
		let radians = Double.pi / 180
		let daysSinceEpoch = date.timeIntervalSince1970 / 86_400 + 2_440_587.5 - 2_451_545.0

		let meanLongitude = (280.460 + 0.985_647_4 * daysSinceEpoch).truncatingRemainder(dividingBy: 360)
		let meanAnomaly = (357.528 + 0.985_600_3 * daysSinceEpoch).truncatingRemainder(dividingBy: 360) * radians
		let eclipticLongitude = (meanLongitude + 1.915 * sin(meanAnomaly) + 0.020 * sin(2 * meanAnomaly)) * radians
		let obliquity = (23.439 - 0.000_000_4 * daysSinceEpoch) * radians

		let rightAscension = atan2(cos(obliquity) * sin(eclipticLongitude), cos(eclipticLongitude))
		let declination = asin(sin(obliquity) * sin(eclipticLongitude))

		let siderealHours = (18.697_374_558 + 24.065_709_824_419_08 * daysSinceEpoch).truncatingRemainder(dividingBy: 24)
		let hourAngle = (siderealHours * 15 + coordinate.longitude) * radians - rightAscension
		let latitude = coordinate.latitude * radians

		return asin(sin(latitude) * sin(declination) + cos(latitude) * cos(declination) * cos(hourAngle)) / radians
	}
}
