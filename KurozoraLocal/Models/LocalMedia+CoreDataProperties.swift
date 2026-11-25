//
//  LocalMedia+CoreDataProperties.swift
//  Kurozora
//
//  Created by Khoren Katklian on 26/11/2026.
//  Copyright © 2026 Kurozora. All rights reserved.
//

import CoreData

nonisolated extension LocalMedia {
	@nonobjc class func fetchRequest() -> NSFetchRequest<LocalMedia> {
		return NSFetchRequest<LocalMedia>(entityName: "LocalMedia")
	}

	/// Raw value of the media's `MediaCollection`.
	@NSManaged var collectionName: String

	/// The url of the media.
	@NSManaged var url: String

	/// The width of the media.
	@NSManaged var width: NSNumber?

	/// The height of the media.
	@NSManaged var height: NSNumber?

	/// The background color of the media.
	@NSManaged var backgroundColor: String?

	/// The primary text color of the media.
	@NSManaged var textColor1: String?

	/// The secondary text color of the media.
	@NSManaged var textColor2: String?

	/// The tertiary text color of the media.
	@NSManaged var textColor3: String?

	/// The quaternary text color of the media.
	@NSManaged var textColor4: String?

	/// Raw value of the `ColorSpace` of the media's colors.
	@NSManaged var colorSpace: NSNumber?

	/// The horizontal focal point of the media.
	@NSManaged var focalX: NSNumber?

	/// The vertical focal point of the media.
	@NSManaged var focalY: NSNumber?

	/// The trackable the media belongs to.
	@NSManaged var trackable: LocalTrackable?

	/// The episode the media belongs to.
	@NSManaged var episode: LocalEpisodeSnapshot?
}
