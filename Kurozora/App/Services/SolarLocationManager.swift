//
//  SolarLocationManager.swift
//  Kurozora
//
//  Created by Khoren Katklian on 29/11/2026.
//  Copyright © 2026 Kurozora. All rights reserved.
//

import CoreLocation

/// The manager that provides the coordinate for sunrise and sunset.
final class SolarLocationManager: NSObject {
	// MARK: - Properties
	/// The shared instance of `SolarLocationManager`.
	static let shared = SolarLocationManager()

	/// The location manager that provides the device's approximate location.
	private let locationManager = CLLocationManager()

	/// Whether the app may use the device's location.
	var isAuthorized: Bool {
		switch self.locationManager.authorizationStatus {
		case .authorizedAlways, .authorizedWhenInUse:
			return true
		default:
			return false
		}
	}

	/// The coordinate used to calculate sunrise and sunset.
	var coordinate: CLLocationCoordinate2D? {
		if self.isAuthorized, let location = self.locationManager.location {
			return location.coordinate
		}

		return TimeZone.autoupdatingCurrent.coordinate
	}

	// MARK: - Initializers
	private override init() {
		super.init()
		self.locationManager.delegate = self
		self.locationManager.desiredAccuracy = kCLLocationAccuracyReduced
	}

	// MARK: - Functions
	/// Asks for location access the first time and refreshes the location afterward.
	func requestAuthorization() {
		guard self.locationManager.authorizationStatus == .notDetermined else {
			self.refreshLocation()
			return
		}

		self.locationManager.requestWhenInUseAuthorization()
	}

	/// Refreshes the device's location when location access is allowed.
	func refreshLocation() {
		guard self.isAuthorized else { return }
		self.locationManager.requestLocation()
	}
}

// MARK: - CLLocationManagerDelegate
extension SolarLocationManager: CLLocationManagerDelegate {
	func locationManagerDidChangeAuthorization(_ manager: CLLocationManager) {
		self.refreshLocation()
		NotificationCenter.default.post(name: .KSAutomaticDarkThemeDidChange, object: nil)
	}

	func locationManager(_ manager: CLLocationManager, didUpdateLocations locations: [CLLocation]) {
		NotificationCenter.default.post(name: .KSAutomaticDarkThemeDidChange, object: nil)
	}

	func locationManager(_ manager: CLLocationManager, didFailWithError error: Error) {
		print("Unable to refresh the location for sunrise and sunset", error.localizedDescription)
	}
}
