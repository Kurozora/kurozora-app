//
//  PersonAttributes+Birthday.swift
//  Kurozora
//
//  Created by Khoren Katklian on 17/12/2026.
//  Copyright © 2026 Kurozora. All rights reserved.
//

import Foundation
import KurozoraKit

extension Person.Attributes {
	// MARK: - Properties
	/// The person's birthday written out in the current locale.
	var birthdayString: String? {
		Self.dateString(year: self.birthYear, month: self.birthMonth, day: self.birthDay)
			?? self.birthdate?.formatted(date: .long, time: .omitted)
	}

	// MARK: - Functions
	/// Returns the date made of the known parts written out in the current locale.
	///
	/// - Parameters:
	///    - year: The year of the date.
	///    - month: The month of the date.
	///    - day: The day of the month of the date.
	///
	/// - Returns: the date made of the known parts written out in the current locale.
	private static func dateString(year: Int?, month: Int?, day: Int?) -> String? {
		let gregorian = Calendar(identifier: .gregorian)

		guard year != nil || month != nil,
			let date = gregorian.date(from: DateComponents(year: year ?? 2000, month: month ?? 1, day: day ?? 1))
		else { return nil }

		if year != nil, month != nil, day != nil {
			return date.formatted(date: .long, time: .omitted)
		}

		let style = Date.FormatStyle(calendar: gregorian)

		switch (year, month, day) {
		case (.some, .some, _):
			return date.formatted(style.year().month(.wide))
		case (.some, nil, _):
			return date.formatted(style.year())
		case (nil, .some, .some):
			return date.formatted(style.month(.wide).day())
		default:
			return date.formatted(style.month(.wide))
		}
	}
}
