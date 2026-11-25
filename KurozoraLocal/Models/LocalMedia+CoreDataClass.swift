//
//  LocalMedia+CoreDataClass.swift
//  Kurozora
//
//  Created by Khoren Katklian on 26/11/2026.
//  Copyright © 2026 Kurozora. All rights reserved.
//

import CoreData
import KurozoraKit

@objc(LocalMedia)
class LocalMedia: NSManagedObject {
	// MARK: - Properties
	/// The stored media as a KurozoraKit model.
	var media: Media {
		return Media(
			url: self.url,
			height: self.height?.intValue,
			width: self.width?.intValue,
			backgroundColor: self.backgroundColor,
			textColor1: self.textColor1,
			textColor2: self.textColor2,
			textColor3: self.textColor3,
			textColor4: self.textColor4,
			colorSpace: self.colorSpace.flatMap { ColorSpace(rawValue: $0.intValue) },
			focalX: self.focalX?.doubleValue,
			focalY: self.focalY?.doubleValue
		)
	}

	// MARK: - Functions
	/// Writes the given media over the existing one.
	///
	/// - Parameters:
	///    - media: The media to store.
	///    - collection: The collection the media belongs to.
	///    - existing: The media currently stored in the collection.
	///    - context: The managed object context.
	///
	/// - Returns: The stored media.
	@discardableResult
	static func upsert(_ media: Media?, in collection: MediaCollection, replacing existing: LocalMedia?, in context: NSManagedObjectContext) -> LocalMedia? {
		guard let media else {
			if let existing {
				context.delete(existing)
			}

			return nil
		}

		let localMedia = existing ?? LocalMedia(context: context)
		localMedia.collectionName = collection.rawValue
		localMedia.url = media.url
		localMedia.width = media.width.map { NSNumber(value: $0) }
		localMedia.height = media.height.map { NSNumber(value: $0) }
		localMedia.backgroundColor = media.backgroundColor
		localMedia.textColor1 = media.textColor1
		localMedia.textColor2 = media.textColor2
		localMedia.textColor3 = media.textColor3
		localMedia.textColor4 = media.textColor4
		localMedia.colorSpace = media.colorSpace.map { NSNumber(value: $0.rawValue) }
		localMedia.focalX = media.focalX.map { NSNumber(value: $0) }
		localMedia.focalY = media.focalY.map { NSNumber(value: $0) }

		return localMedia
	}

	/// Returns the media of the given collection among the given media.
	///
	/// - Parameters:
	///    - collection: The collection to look up.
	///    - media: The media to search.
	///
	/// - Returns: The media of the collection.
	static func first(in collection: MediaCollection, of media: NSSet?) -> LocalMedia? {
		return media?.lazy.compactMap { $0 as? LocalMedia }.first { $0.collectionName == collection.rawValue }
	}
}
