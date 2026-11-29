//
//  WorkflowController+PushNotifications.swift
//  Kurozora
//
//  Created by Khoren Katklian on 25/02/2020.
//  Copyright © 2020 Kurozora. All rights reserved.
//

import UIKit
import KurozoraKit

// MARK: - Push Notifications
extension WorkflowController {
	func scheduleNotification(_ title: String, body: String) {
		print("----- Schedule notification.")

		// Create notification content
		let content = UNMutableNotificationContent()
		content.title = "\(title)"
		content.body = "\(body)"
		content.sound = .default
		content.badge = 1
		content.categoryIdentifier = NotificationKind.newSession.identifierValue

		let trigger = UNTimeIntervalNotificationTrigger(timeInterval: 2, repeats: false)
		let request = UNNotificationRequest(identifier: "LocalNotification", content: content, trigger: trigger)

		// Add notification to notification center
		self.notificationCenter.add(request) { error in
			guard let error = error else { return }
			print("Error \(error.localizedDescription)")
		}
	}

	/// Returns a boolean value indicating whether the app should register the current device for push notifications.
	///
	/// A value of `true` is returned if the device has not been registered before or if the last registration date is an old week. For all other cases `false` is returned.
	///
	/// - Returns: a boolean value indicating whether the app should register the current device for push notifications.
	fileprivate func shouldRegisterForPushNotifications() -> Bool {
		print("----- Should register for push notifications")
		if let lastDate = UserSettings.lastNotificationRegistrationRequest {
			let weekFromLastDate = lastDate.addingTimeInterval(604800)
			return Date() >= weekFromLastDate
		}
		return true
	}

	/// Asks the user for permission to register the device for push notifications.
	func registerForPushNotifications() {
		print("----- Register for push notifications.")
		if shouldRegisterForPushNotifications() {
			UserSettings.set(Date(), forKey: .lastNotificationRegistrationRequest)
			Task { [weak self] in
				let granted = try? await UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound, .badge, .providesAppNotificationSettings])
				guard let self = self, granted == true else { return }
				self.getNotificationSettings()
			}
		}

		self.setupCategoryActions()
	}

	/// The identifier of the action that marks an episode watched.
	static let markWatchedActionIdentifier = "LIBRARY_AIRING_MARK_WATCHED"

	/// The identifier of the action that repeats a reminder later.
	static let snoozeActionIdentifier = "LIBRARY_AIRING_SNOOZE"

	/// The identifier of the action that stops a show's reminders.
	static let turnOffReminderActionIdentifier = "LIBRARY_AIRING_TURN_OFF"

	/// Sets up the notification actions for each of the available categories.
	func setupCategoryActions() {
		print("----- Setup category actions.")
		var notificationCategories: Set<UNNotificationCategory> = []

		// Configure notification categories.
		NotificationKind.allCases.forEach { notificationKind in
			let notificationCategory = UNNotificationCategory(identifier: notificationKind.identifierValue, actions: notificationKind.actionValue.actionValue, intentIdentifiers: [], options: [.hiddenPreviewsShowTitle])
			notificationCategories.insert(notificationCategory)
		}

		// Skip action
		let skipAction = UNNotificationAction(identifier: MusicManager.skipActionIdentifier, title: L10n.skip, options: [])
		notificationCategories.insert(UNNotificationCategory(identifier: MusicManager.songChangeCategoryIdentifier, actions: [skipAction], intentIdentifiers: [], options: []))

		// Airing reminder actions
		let markWatchedAction = UNNotificationAction(identifier: Self.markWatchedActionIdentifier, title: L10n.markAsWatched, options: [])
		let snoozeAction = UNNotificationAction(identifier: Self.snoozeActionIdentifier, title: L10n.remindInAnHour, options: [])
		let turnOffAction = UNNotificationAction(identifier: Self.turnOffReminderActionIdentifier, title: L10n.turnOffReminder, options: [.destructive])
		notificationCategories.insert(UNNotificationCategory(
			identifier: AiringNotificationScheduler.categoryIdentifier,
			actions: [markWatchedAction, snoozeAction, turnOffAction],
			intentIdentifiers: [],
			options: [.hiddenPreviewsShowTitle]
		))

		// Register notification categories.
		UNUserNotificationCenter.current().setNotificationCategories(notificationCategories)
	}

	/// Registers the device for push notifications if authorized.
	func getNotificationSettings() {
		print("----- Get notification settings.")
		UNUserNotificationCenter.current().getNotificationSettings { settings in
			guard settings.authorizationStatus == .authorized else { return }
			DispatchQueue.main.async {
				UIApplication.shared.registerForRemoteNotifications()
			}
		}
	}
}

// MARK: - UNUserNotificationCenterDelegate
extension WorkflowController: UNUserNotificationCenterDelegate {
	func userNotificationCenter(_ center: UNUserNotificationCenter, didReceive response: UNNotificationResponse, withCompletionHandler completionHandler: @escaping () -> Void) {
		print("----- Notification center received response.")
		let userInfo = response.notification.request.content.userInfo

		// Perform the task associated with the action.
		switch response.actionIdentifier {
		case MusicManager.skipActionIdentifier:
			MusicManager.shared.skipForward()
			completionHandler()
			return
		case Self.markWatchedActionIdentifier:
			if let episodeIDs = userInfo["EPISODE_IDS"] as? [String], let slug = User.current?.attributes.slug {
				Task {
					await LibraryOutbox.shared.enqueueEpisodesWatchStatus(.watched, episodeIDs: episodeIDs, userSlug: slug)
				}
			}
		case Self.snoozeActionIdentifier:
			Task {
				await AiringNotificationScheduler.shared.snooze(response.notification.request.content)
			}
		case Self.turnOffReminderActionIdentifier:
			if let showID = userInfo["SHOW_ID"] as? String, let slug = User.current?.attributes.slug {
				Task {
					await LibraryOutbox.shared.enqueueSetReminder(false, trackableID: showID, userSlug: slug, kind: .shows)
				}
			}
		case NotificationKind.Action.viewSessionDetails.identifierValue:
			self.openSessionsManager()
		case NotificationKind.Action.viewShowDetails.identifierValue:
			if let showIDString = userInfo["SHOW_ID"] as? String {
				let showID = KurozoraItemID(showIDString)
				self.openShowDetails(for: showID)
			}
		case NotificationKind.Action.viewProfileDetails.identifierValue:
			if let userIDString = userInfo["USER_ID"] as? String {
				let userID = KurozoraItemID(userIDString)
				self.openUserProfile(for: userID)
			}
		default:
			if let path = userInfo["path"] as? String {
				self.handleDeepLinkPath(path)
			}
		}

		if let notificationIDString = userInfo["notification_id"] as? String, !notificationIDString.isEmpty {
			self.markNotificationRead(notificationIDString)
		}

		completionHandler()
	}

	/// Marks the in-app notification with the given identifier as read.
	///
	/// - Parameter notificationID: The identifier of the notification.
	private func markNotificationRead(_ notificationID: String) {
		Task { @MainActor in
			do {
				_ = try await KService.updateNotification(notificationID, readStatus: .read).response()
			} catch {
				print("----- Failed to mark notification \(notificationID) as read: \(error.localizedDescription)")
				return
			}

			NotificationCenter.default.post(name: .KUNDidUpdate, object: nil, userInfo: [
				"ids": [notificationID],
				"read": true
			])
		}
	}

	func userNotificationCenter(_ center: UNUserNotificationCenter, willPresent notification: UNNotification, withCompletionHandler completionHandler: @escaping (UNNotificationPresentationOptions) -> Void) {
		print("----- Notification center will present notification.")
		if !UserSettings.notificationsAllowed {
			completionHandler([])
			return
		}

		var notificationPresentationOptions: UNNotificationPresentationOptions = [.list, .banner]

		if UserSettings.notificationsSound {
			notificationPresentationOptions.insert(.sound)
		}
		if UserSettings.notificationsBadge {
			notificationPresentationOptions.insert(.badge)
		}

		completionHandler(notificationPresentationOptions)
	}

	func userNotificationCenter(_ center: UNUserNotificationCenter, openSettingsFor notification: UNNotification?) {
		print("----- Notification center open settings.")
		self.openNotificationSettings()
	}
}

// MARK: - Push Notification Actions
extension WorkflowController {
	/// Open the notification settings view if the current view is not the sessions view.
	func openNotificationSettings(in viewController: UIViewController? = UIApplication.topViewController) {
		if UIApplication.topViewController as? NotificationsSettingsViewController == nil {
			let notificationsSettingsViewController = NotificationsSettingsViewController()
			viewController?.show(notificationsSettingsViewController, sender: nil)
		}
	}

	/// Open the sessions view if the current view is not the sessions view.
	func openSessionsManager(in viewController: UIViewController? = UIApplication.topViewController) {
		if UIApplication.topViewController as? ManageActiveSessionsController == nil {
			let manageActiveSessionsController = ManageActiveSessionsController()
			viewController?.show(manageActiveSessionsController, sender: nil)
		}
	}

	/// Open the show details view for the given show ID.
	///
	/// - Parameter showID: The id of the show with which the details view will be loaded.
	func openShowDetails(for showID: KurozoraItemID, in viewController: UIViewController? = UIApplication.topViewController) {
		let showDetailsCollectionViewController = ShowDetailsCollectionViewController()(with: showID)
		viewController?.show(showDetailsCollectionViewController, sender: nil)
	}

	/// Open the profile view for the given user ID.
	///
	/// - Parameter userID: The id of the user with which the profile view will be loaded.
	func openUserProfile(for userID: KurozoraItemID, in viewController: UIViewController? = UIApplication.topViewController) {
		let profileTableViewController = ProfileTableViewController()(with: userID)
		viewController?.show(profileTableViewController, sender: nil)
	}

	/// Open the feed message details view for the given feed message ID.
	///
	/// - Parameter userID: The id of the feed message with which the feed message details view will be loaded.
	func openFeedMessage(for feedMessageID: KurozoraItemID, in viewController: UIViewController? = UIApplication.topViewController) {
		let fmDetailsTableViewController = FMDetailsTableViewController()(with: feedMessageID)
		viewController?.show(fmDetailsTableViewController, sender: nil)
	}

	/// Routes the given deep-link path carried by a notification's payload to its screen.
	///
	/// - Parameter path: The deep-link path carried by the notification's payload.
	func handleDeepLinkPath(_ path: String) {
		switch path {
		case "digest":
			self.openDigest()
		default:
			guard let url = URL(string: "kurozora://\(path)") else { return }

			UIApplication.shared.open(url)
		}
	}

	/// Open the weekly digest view if it isn't already the current view.
	func openDigest(in viewController: UIViewController? = UIApplication.topViewController) {
		if UIApplication.topViewController as? DigestCollectionViewController == nil {
			let digestCollectionViewController = DigestCollectionViewController()
			viewController?.show(digestCollectionViewController, sender: nil)
		}
	}
}
