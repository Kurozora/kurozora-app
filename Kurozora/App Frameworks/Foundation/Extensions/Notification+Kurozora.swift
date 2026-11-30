//
//  Notification+Kurozora.swift
//  Kurozora
//
//  Created by Khoren Katklian on 24/08/2019.
//  Copyright © 2019 Kurozora. All rights reserved.
//

import Foundation

// MARK: - User State
extension Notification.Name {
	/// A notification posted when another device or the website changes the user's state.
	static var KUserStateDidChangeRemotely: NSNotification.Name {
		return Notification.Name(#function)
	}
}

// MARK: - User Profile
extension Notification.Name {
	/// A notification posted when the current user's profile metadata (slug, display name, or profile image) changes.
	static var KUserProfileDidUpdate: NSNotification.Name {
		return Notification.Name(#function)
	}

	/// A notification posted when the auth user's block status for another user changes.
	static var KUserBlockStatusDidChange: NSNotification.Name {
		return Notification.Name(#function)
	}
}

// MARK: - Trailers
extension Notification.Name {
	/// A notification posted when a trailer enters or leaves Picture in Picture.
	static var KTrailerFloatingWindowDidChange: NSNotification.Name {
		return Notification.Name(#function)
	}

	/// A notification posted when the renderer for trailers changes.
	static var KTrailerPlaybackModeDidChange: NSNotification.Name {
		return Notification.Name(#function)
	}
}

// MARK: - Subscription
extension Notification.Name {
	/// A notification posted when the user's subscription status changes.
	static var KSubscriptionStatusDidUpdate: NSNotification.Name {
		return Notification.Name(#function)
	}
}

// MARK: - Episodes
extension Notification.Name {
	/// A notification posted when the watch status of an episode changes.
	static var KEpisodeWatchStatusDidUpdate: NSNotification.Name {
		return Notification.Name(#function)
	}

	/// A notification posted once an episode's watch status reaches the server.
	static var KEpisodeWatchStatusDidSync: NSNotification.Name {
		return Notification.Name(#function)
	}

	/// A notification posted when the Up Next queue changes on the paired Watch.
	static var KUpNextDidChangeRemotely: NSNotification.Name {
		return Notification.Name(#function)
	}
}

// MARK: - Library
extension Notification.Name {
	/// A notification posted when the library store finishes hydrating its overlay cache.
	static var KLibraryStoreDidHydrate: NSNotification.Name {
		return Notification.Name(#function)
	}

	/// A notification posted when the library sync progress changes.
	static var KLibrarySyncProgressDidChange: NSNotification.Name {
		return Notification.Name(#function)
	}
}

// MARK: - Seasons
extension Notification.Name {
	/// A notification posted when the watch status of an season changes.
	static var KSeasonWatchStatusDidUpdate: NSNotification.Name {
		return Notification.Name(#function)
	}
}

// MARK: - Shows
extension Notification.Name {
	/// A notification posted when the favorites list changes.
	static var KFavoriteModelsListDidChange: NSNotification.Name {
		return Notification.Name(#function)
	}

	/// A notification posted when the reminders list changes.
	static var KReminderModelsListDidChange: NSNotification.Name {
		return Notification.Name(#function)
	}
}

// MARK: - Feed
extension Notification.Name {
	/// A notification posted when the feed message is updated.
	static var KFMDidUpdate: NSNotification.Name {
		return NSNotification.Name(#function)
	}

	/// A notification posted when the feed message is deleted.
	static var KFMDidDelete: NSNotification.Name {
		return NSNotification.Name(#function)
	}

	/// A notification posted when the feed message activity's sort changes.
	static var KFMActivitySortDidChange: NSNotification.Name {
		return NSNotification.Name(#function)
	}
}

// MARK: - Translation
extension Notification.Name {
	/// A notification posted when translated content's state changes.
	///
	/// The object is a set of the affected content's identities, or `nil` when everything
	/// is affected.
	static var KTranslationDidUpdate: NSNotification.Name {
		return NSNotification.Name(#function)
	}
}

// MARK: - Notifications
extension Notification.Name {
	/// A notification posted when the user notifications are updated.
	static var KUNDidUpdate: NSNotification.Name {
		return NSNotification.Name(#function)
	}

	/// A notification posted when the user notification is deleted.
	static var KUNDidDelete: NSNotification.Name {
		return NSNotification.Name(#function)
	}
}

// MARK: - Notification settings
extension Notification.Name {
	/// A notification posted after the value of `notificationsBadge` in `UserSettings` has changed.
	static var KSNotificationsBadgeIsOn: NSNotification.Name {
		return Notification.Name(#function)
	}

	/// A notification posted after the value of notification options in `UserSettings` has changed.
	static var KSNotificationOptionsValueLabelsNotification: NSNotification.Name {
		return Notification.Name(#function)
	}
}

// MARK: - App settings
extension Notification.Name {
	/// A notification posted after the value of `appearance` options in `UserSettings` has changed.
	static var KSAppAppearanceDidChange: NSNotification.Name {
		return Notification.Name(#function)
	}

	/// A notification posted after the value of `defaultBrowser` in `UserSettings` has changed.
	static var KSAppBrowserDidChange: NSNotification.Name {
		return Notification.Name(#function)
	}

	/// A notification posted after the value of `appIcon` in `UserSettings` has changed.
	static var KSAppIconDidChange: NSNotification.Name {
		return Notification.Name(#function)
	}

	/// A notification posted after the value of `ratingStyle` in `UserSettings` has changed.
	static var KSRatingStyleDidChange: NSNotification.Name {
		return Notification.Name(#function)
	}

	/// A notification posted after the value of `currentSplashScreenAnimation` in `UserSettings` has changed.
	static var KSSplashScreenAnimationDidChange: NSNotification.Name {
		return Notification.Name(#function)
	}

	/// A notification posted after the value of `prefersLargeTitles` in `UserSettings` has changed.
	static var KSPrefersLargeTitlesDidChange: NSNotification.Name {
		return Notification.Name(#function)
	}

	/// A notification posted after the value of `trueBlackEnabled` in `UserSettings` has changed.
	static var KSTrueBlackDidChange: NSNotification.Name {
		return Notification.Name(#function)
	}

	/// A notification posted after the value of `forwardNavigationEnabled` in `UserSettings` has changed.
	static var KSForwardNavigationDidChange: NSNotification.Name {
		return Notification.Name(#function)
	}
}

// MARK: - MiniPlayer settings
extension Notification.Name {
	/// A notification posted after the value of a MiniPlayer option in `UserSettings` has changed.
	static var KSMiniPlayerSettingsDidChange: NSNotification.Name {
		return Notification.Name(#function)
	}
}

// MARK: - Review
extension Notification.Name {
	/// A notification posted when the review is updated.
	static var KReviewDidUpdate: NSNotification.Name {
		return NSNotification.Name(#function)
	}

	/// A notification posted when the review's helpfulness vote is updated.
	static var KReviewVoteDidUpdate: NSNotification.Name {
		return NSNotification.Name(#function)
	}

	/// A notification posted when the review is deleted.
	static var KReviewDidDelete: NSNotification.Name {
		return NSNotification.Name(#function)
	}
}

// MARK: - Parental Guide
extension Notification.Name {
	/// A notification posted when a parental guide entry is updated.
	static var KPGEntryDidUpdate: NSNotification.Name {
		return NSNotification.Name(#function)
	}

	/// A notification posted when a parental guide entry is deleted.
	static var KPGEntryDidDelete: NSNotification.Name {
		return NSNotification.Name(#function)
	}
}

// MARK: - Session settings
extension Notification.Name {
	/// A notification posted after a session is deleted.
	static var KSSessionIsDeleted: NSNotification.Name {
		return Notification.Name(#function)
	}
}

// MARK: - Theme settings
extension Notification.Name {
	/// A notification posted after the value of selected theme has changed.
	static var ThemeUpdateNotification: NSNotification.Name {
		return Notification.Name(#function)
	}

	/// A notification posted after the value of `darkThemeOption` in `UserSettings` has changed.
	static var KSAutomaticDarkThemeDidChange: NSNotification.Name {
		return Notification.Name(#function)
	}
}

// MARK: - Kotodama
extension Notification.Name {
	/// A notification posted when a Kotodama game reaches an end state.
	static var KKotodamaGameDidFinish: NSNotification.Name {
		return Notification.Name(#function)
	}

	/// A notification posted when the countdown to the next Kotodama daily puzzle reaches zero.
	static var KKotodamaNextDailyDidUnlock: NSNotification.Name {
		return Notification.Name(#function)
	}
}
