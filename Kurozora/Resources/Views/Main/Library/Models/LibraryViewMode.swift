//
//  LibraryViewMode.swift
//  Kurozora
//
//  Created by Khoren Katklian on 19/12/2026.
//  Copyright © 2026 Kurozora. All rights reserved.
//

import KurozoraKit
import UIKit

/// The ways the library can present the entries of a kind.
enum LibraryViewMode: Int, CaseIterable {
	/// One page per library status.
	case pages = 0

	/// Every status in one list.
	case list = 1

	// MARK: - Properties
	/// The name of the view mode.
	var title: String {
		switch self {
		case .pages: return L10n.libraryViewModePages
		case .list: return L10n.libraryViewModeList
		}
	}

	/// The symbol of the view mode.
	var image: UIImage? {
		switch self {
		case .pages: return UIImage(systemName: "square.split.2x1")
		case .list: return UIImage(systemName: "list.bullet.indent")
		}
	}
}

// MARK: - UserSettings
extension UserSettings {
	/// The stored map of the library's list preferences.
	private static var libraryListPreferences: [String: Int] {
		guard let preferences = self.shared.dictionary(forKey: UserSettingsKey.libraryListPreferences.rawValue) as? [String: Int] else { return [:] }
		return preferences
	}

	/// Returns the view mode of the given library kind.
	///
	/// - Parameter libraryKind: The library kind whose view mode to look up.
	///
	/// - Returns: The stored view mode.
	static func libraryViewMode(for libraryKind: LibraryKind) -> LibraryViewMode {
		let rawValue = self.libraryListPreferences[self.libraryListPreferenceKey("viewMode", for: libraryKind)] ?? 0
		return LibraryViewMode(rawValue: rawValue) ?? .pages
	}

	/// Persists the view mode of the given library kind.
	///
	/// - Parameters:
	///    - viewMode: The view mode to persist.
	///    - libraryKind: The library kind the view mode applies to.
	static func setLibraryViewMode(_ viewMode: LibraryViewMode, for libraryKind: LibraryKind) {
		self.setLibraryListPreference(viewMode.rawValue, named: "viewMode", for: libraryKind)
	}

	/// Returns the cell style of the given library kind's list.
	///
	/// - Parameter libraryKind: The library kind whose list cell style to look up.
	///
	/// - Returns: The stored cell style.
	static func libraryListCellStyle(for libraryKind: LibraryKind) -> LibraryCellStyle {
		let rawValue = self.libraryListPreferences[self.libraryListPreferenceKey("cellStyle", for: libraryKind)] ?? 0
		return LibraryCellStyle(rawValue: rawValue) ?? .detailed
	}

	/// Persists the cell style of the given library kind's list.
	///
	/// - Parameters:
	///    - cellStyle: The cell style to persist.
	///    - libraryKind: The library kind the cell style applies to.
	static func setLibraryListCellStyle(_ cellStyle: LibraryCellStyle, for libraryKind: LibraryKind) {
		self.setLibraryListPreference(cellStyle.rawValue, named: "cellStyle", for: libraryKind)
	}

	/// Returns the compact-layout title visibility of the given library kind's list.
	///
	/// - Parameter libraryKind: The library kind whose list title visibility to look up.
	///
	/// - Returns: The stored title visibility.
	static func libraryListCompactTitleVisibility(for libraryKind: LibraryKind) -> LibraryCompactTitleVisibility {
		let rawValue = self.libraryListPreferences[self.libraryListPreferenceKey("compactTitleVisibility", for: libraryKind)] ?? 0
		return LibraryCompactTitleVisibility(rawValue: rawValue) ?? .always
	}

	/// Persists the compact-layout title visibility of the given library kind's list.
	///
	/// - Parameters:
	///    - visibility: The title visibility to persist.
	///    - libraryKind: The library kind the title visibility applies to.
	static func setLibraryListCompactTitleVisibility(_ visibility: LibraryCompactTitleVisibility, for libraryKind: LibraryKind) {
		self.setLibraryListPreference(visibility.rawValue, named: "compactTitleVisibility", for: libraryKind)
	}

	/// Returns the sort of the given library kind's list.
	///
	/// - Parameter libraryKind: The library kind whose list sort to look up.
	///
	/// - Returns: The stored sort type and option.
	static func libraryListSort(for libraryKind: LibraryKind) -> (sortType: LibrarySortType, sortOption: LibrarySortOption) {
		let preferences = self.libraryListPreferences

		guard
			let sortType = preferences[self.libraryListPreferenceKey("sortType", for: libraryKind)].flatMap(LibrarySortType.init(rawValue:)),
			let sortOption = preferences[self.libraryListPreferenceKey("sortOption", for: libraryKind)].flatMap(LibrarySortOption.init(rawValue:))
		else {
			return (.none, .none)
		}

		return (sortType, sortOption)
	}

	/// Persists the sort of the given library kind's list.
	///
	/// - Parameters:
	///    - sortType: The sort type to persist.
	///    - sortOption: The sort option to persist.
	///    - libraryKind: The library kind the sort applies to.
	static func setLibraryListSort(_ sortType: LibrarySortType, option sortOption: LibrarySortOption, for libraryKind: LibraryKind) {
		self.setLibraryListPreference(sortType.rawValue, named: "sortType", for: libraryKind)
		self.setLibraryListPreference(sortOption.rawValue, named: "sortOption", for: libraryKind)
	}

	/// Persists one list preference of the given library kind.
	///
	/// - Parameters:
	///    - value: The raw value to persist.
	///    - name: The name of the preference.
	///    - libraryKind: The library kind the preference applies to.
	private static func setLibraryListPreference(_ value: Int, named name: String, for libraryKind: LibraryKind) {
		var preferences = self.libraryListPreferences
		preferences[self.libraryListPreferenceKey(name, for: libraryKind)] = value
		self.set(preferences, forKey: .libraryListPreferences)
	}

	/// Returns the storage key of a list preference.
	///
	/// - Parameters:
	///    - name: The name of the preference.
	///    - libraryKind: The library kind the preference applies to.
	///
	/// - Returns: A string of the form `"{libraryKind.urlPathName}.{name}"`.
	private static func libraryListPreferenceKey(_ name: String, for libraryKind: LibraryKind) -> String {
		return "\(libraryKind.urlPathName).\(name)"
	}
}
