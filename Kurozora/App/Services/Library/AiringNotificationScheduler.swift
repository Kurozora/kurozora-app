//
//  AiringNotificationScheduler.swift
//  Kurozora
//
//  Created by Khoren Katklian on 13/09/2026.
//  Copyright © 2026 Kurozora. All rights reserved.
//

import CoreData
import KurozoraKit
import UIKit
import UserNotifications
import os.log

private nonisolated let airingLogger = Logger(subsystem: "app.kurozora.Kurozora", category: "AiringNotificationScheduler")

/// Schedules the local notifications for the reminded shows in the library.
actor AiringNotificationScheduler {
	// MARK: - Properties
	/// Returns the singleton `AiringNotificationScheduler` instance.
	static let shared = AiringNotificationScheduler()

	/// The prefix every scheduled request's identifier carries.
	static let identifierPrefix = "library-airing-"

	/// The prefix the identifier of every episode reminder carries.
	static let episodeIdentifierPrefix = "\(identifierPrefix)episode-"

	/// The identifier of the category an airing reminder belongs to.
	static let categoryIdentifier = "LIBRARY_AIRING"

	/// The number of requests the scheduler keeps pending.
	private static let maximumScheduled = 50

	/// The library statuses whose shows get airing reminders.
	private static let notifiableStatuses: [LibraryStatus] = [.inProgress, .planning, .interested]

	// MARK: - Initializers
	private init() {}

	// MARK: - Functions
	/// Rebuilds the pending notifications from the local library.
	func refresh() async {
		let preferences = await MainActor.run {
			(
				isAllowed: UserSettings.airingRemindersAllowed,
				playsSound: UserSettings.notificationsSound,
				setsBadge: UserSettings.notificationsBadge,
				currentBadge: UIApplication.shared.applicationIconBadgeNumber
			)
		}

		guard preferences.isAllowed else {
			await self.cancelAll()
			return
		}

		guard let userSlug = User.current?.attributes.slug else {
			await self.cancelAll()
			return
		}

		guard await self.hasAuthorization() else {
			await self.cancelAll()
			return
		}

		let slots = await self.slots(forUserSlug: userSlug)
		await self.cancelPending(withPrefix: Self.episodeIdentifierPrefix)

		for (index, slot) in slots.prefix(Self.maximumScheduled).enumerated() {
			let badge = preferences.setsBadge ? preferences.currentBadge + index + 1 : nil
			await self.schedule(slot, playsSound: preferences.playsSound, badge: badge)
		}

		if slots.count > Self.maximumScheduled {
			airingLogger.info("Airing reminders truncated to \(Self.maximumScheduled, privacy: .public) of \(slots.count, privacy: .public)")
		}
	}

	/// Removes every pending notification the scheduler owns.
	func cancelAll() async {
		await self.cancelPending(withPrefix: Self.identifierPrefix)
	}

	/// Repeats the given reminder an hour from now.
	///
	/// - Parameter content: The reminder the user snoozed.
	func snooze(_ content: UNNotificationContent) async {
		guard let mutableContent = content.mutableCopy() as? UNMutableNotificationContent else { return }
		mutableContent.badge = nil

		let request = UNNotificationRequest(
			identifier: "\(Self.identifierPrefix)snoozed-\(UUID().uuidString)",
			content: mutableContent,
			trigger: UNTimeIntervalNotificationTrigger(timeInterval: 3600.0, repeats: false)
		)

		do {
			try await UNUserNotificationCenter.current().add(request)
		} catch {
			airingLogger.error("Snoozing an airing reminder failed: \(error.localizedDescription, privacy: .public)")
		}
	}

	/// Removes the pending notifications whose identifier starts with the given prefix.
	///
	/// - Parameter prefix: The identifier prefix to match.
	private func cancelPending(withPrefix prefix: String) async {
		let center = UNUserNotificationCenter.current()
		let identifiers = await center.pendingNotificationRequests()
			.map { $0.identifier }
			.filter { $0.hasPrefix(prefix) }

		center.removePendingNotificationRequests(withIdentifiers: identifiers)
	}

	/// Whether the user has allowed notifications.
	///
	/// - Returns: `true` when notifications may be scheduled.
	private func hasAuthorization() async -> Bool {
		let settings = await UNUserNotificationCenter.current().notificationSettings()

		return settings.authorizationStatus == .authorized || settings.authorizationStatus == .provisional
	}

	/// The broadcasts the account is reminded of.
	///
	/// - Parameter userSlug: The user's account slug.
	///
	/// - Returns: The broadcasts, soonest first.
	private func slots(forUserSlug userSlug: String) async -> [AiringSlot] {
		let context = PersistenceController.shared.container.newBackgroundContext()
		context.automaticallyMergesChangesFromParent = true
		let statusRawValues = Self.notifiableStatuses.map(\.rawValue)

		return await context.perform {
			let request = LocalLibraryEntry.fetchRequest()
			request.predicate = NSPredicate(
				format: "userSlug == %@ AND kindRaw == %d AND isReminded == YES AND status IN %@",
				userSlug,
				Int64(LibraryKind.shows.rawValue),
				statusRawValues
			)
			request.relationshipKeyPathsForPrefetching = ["trackable"]

			guard let entries = try? context.fetch(request) else { return [] }

			var trackables: [String: LocalTrackable] = [:]
			for entry in entries {
				guard let trackable = entry.trackable else { continue }
				trackables[trackable.trackableID] = trackable
			}

			guard !trackables.isEmpty else { return [] }

			let episodes = LocalEpisodeSnapshot.upcoming(forTrackableIDs: Set(trackables.keys), userSlug: userSlug, in: context)
			var batches: [[LocalEpisodeSnapshot]] = []
			var batchIndexes: [String: Int] = [:]

			for episode in episodes {
				guard let startedAt = episode.startedAt else { continue }
				let batchKey = "\(episode.trackableID)-\(startedAt.timeIntervalSince1970)"

				if let batchIndex = batchIndexes[batchKey] {
					batches[batchIndex].append(episode)
				} else {
					batchIndexes[batchKey] = batches.count
					batches.append([episode])
				}
			}

			return batches.compactMap { batch -> AiringSlot? in
				let batch = batch.sorted { ($0.seasonNumber, $0.number) < ($1.seasonNumber, $1.number) }
				guard let earliest = batch.first else { return nil }
				guard let trackable = trackables[earliest.trackableID] else { return nil }
				guard let title = trackable.title else { return nil }
				guard let startedAt = earliest.startedAt else { return nil }

				return AiringSlot(
					showID: trackable.trackableID,
					showTitle: title,
					episodeID: earliest.episodeID,
					episodeIDs: batch.map(\.episodeID),
					episodeNumber: Int(earliest.number),
					artURLStrings: [earliest.banner?.url, trackable.banner?.url, trackable.poster?.url].compactMap(\.self),
					airingDate: startedAt
				)
			}
		}
	}

	/// Adds the notification for the given broadcast.
	///
	/// - Parameters:
	///    - slot: The broadcast to schedule.
	///    - playsSound: Whether the reminder plays a sound.
	///    - badge: The number the reminder sets on the app icon.
	private func schedule(_ slot: AiringSlot, playsSound: Bool, badge: Int?) async {
		let content = UNMutableNotificationContent()
		content.title = L10n.newEpisode
		content.body = slot.body
		content.categoryIdentifier = Self.categoryIdentifier
		content.userInfo = slot.userInfo

		if playsSound {
			content.sound = .default
		}

		if let badge {
			content.badge = NSNumber(value: badge)
		}

		if let attachment = await LibraryArtStore.shared.notificationAttachment(forURLStrings: slot.artURLStrings) {
			content.attachments = [attachment]
		}

		let components = Calendar.current.dateComponents([.year, .month, .day, .hour, .minute], from: slot.airingDate)

		let request = UNNotificationRequest(
			identifier: slot.identifier,
			content: content,
			trigger: UNCalendarNotificationTrigger(dateMatching: components, repeats: false)
		)

		do {
			try await UNUserNotificationCenter.current().add(request)
		} catch {
			airingLogger.error("Scheduling an airing reminder failed: \(error.localizedDescription, privacy: .public)")
		}
	}
}

// MARK: - Debug
#if DEBUG
extension AiringNotificationScheduler {
	/// Fires a reminder for the soonest reminded show a few seconds from now.
	///
	/// - Returns: The name of the show the reminder fires for.
	func fireTestReminder() async -> String? {
		let isAllowed = await MainActor.run { UserSettings.airingRemindersAllowed }
		guard isAllowed else { return nil }
		guard let userSlug = User.current?.attributes.slug else { return nil }
		guard let slot = await self.slots(forUserSlug: userSlug).first else { return nil }

		let content = UNMutableNotificationContent()
		content.title = L10n.newEpisode
		content.body = slot.body
		content.categoryIdentifier = Self.categoryIdentifier
		content.userInfo = slot.userInfo
		content.sound = .default

		if let attachment = await LibraryArtStore.shared.notificationAttachment(forURLStrings: slot.artURLStrings) {
			content.attachments = [attachment]
		} else {
			airingLogger.error("A test reminder has no art among \(slot.artURLStrings.count, privacy: .public) URLs")
		}

		let request = UNNotificationRequest(
			identifier: "\(Self.identifierPrefix)test",
			content: content,
			trigger: UNTimeIntervalNotificationTrigger(timeInterval: 5.0, repeats: false)
		)

		do {
			try await UNUserNotificationCenter.current().add(request)
			return slot.showTitle
		} catch {
			airingLogger.error("Firing a test reminder failed: \(error.localizedDescription, privacy: .public)")
			return nil
		}
	}
}
#endif
