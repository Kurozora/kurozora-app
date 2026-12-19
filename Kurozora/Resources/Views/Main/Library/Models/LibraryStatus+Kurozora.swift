//
//  LibraryStatus+Kurozora.swift
//  Kurozora
//
//  Created by Khoren Katklian on 07/04/2020.
//  Copyright © 2020 Kurozora. All rights reserved.
//

import KurozoraKit
import UIKit

extension LibraryStatus {
	/// The string value of a library status type for shows.
	var showStringValue: String {
		switch self {
		case .inProgress:
			return L10n.watching
		default:
			return self.stringValue
		}
	}

	/// The string value of a library status type for literatures.
	var literatureStringValue: String {
		switch self {
		case .inProgress:
			return L10n.reading
		default:
			return self.stringValue
		}
	}

	/// The string value of a library status type for games.
	var gameStringValue: String {
		switch self {
		case .inProgress:
			return L10n.playing
		default:
			return self.stringValue
		}
	}

	/// Returns the string value of the status in the given library.
	///
	/// - Parameter libraryKind: The type of library.
	///
	/// - Returns: The string value of the status in the given library.
	func stringValue(for libraryKind: LibraryKind) -> String {
		switch libraryKind {
		case .shows:
			return self.showStringValue
		case .literatures:
			return self.literatureStringValue
		case .games:
			return self.gameStringValue
		}
	}

	/// Returns the symbol of the status in the given library.
	///
	/// - Parameter libraryKind: The type of library.
	///
	/// - Returns: The symbol of the status.
	func image(for libraryKind: LibraryKind) -> UIImage? {
		switch self {
		case .inProgress:
			switch libraryKind {
			case .shows: return UIImage(systemName: "play.fill")
			case .literatures: return UIImage(systemName: "book.fill")
			case .games: return UIImage(systemName: "gamecontroller.fill")
			}
		case .planning: return UIImage(systemName: "clock")
		case .completed: return UIImage(systemName: "checkmark")
		case .onHold: return UIImage(systemName: "pause.fill")
		case .dropped: return UIImage(systemName: "xmark")
		case .interested: return UIImage(systemName: "star.fill")
		case .ignored: return UIImage(systemName: "nosign")
		case .none: return nil
		}
	}

	/// An array containing all `LibraryStatus` key and value pairs.
	///
	/// - Parameters:
	///    - libraryKind: The type of library.
	static func alertControllerItems(for libraryKind: LibraryKind) -> [(String, LibraryStatus)] {
		var items = [(String, LibraryStatus)]()
		for section in LibraryStatus.all {
			switch libraryKind {
			case .shows:
				items.append((section.showStringValue, section))
			case .literatures:
				items.append((section.literatureStringValue, section))
			case .games:
				items.append((section.gameStringValue, section))
			}
		}
		return items
	}
}
