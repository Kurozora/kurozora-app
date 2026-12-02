//
//  Episode+Viewings.swift
//  Kurozora
//
//  Created by Khoren Katklian on 22/11/2026.
//  Copyright © 2026 Kurozora. All rights reserved.
//

import KurozoraKit
import UIKit
import WidgetKit

@MainActor extension Episode {
	/// The number of times the authenticated user watched the episode.
	var viewingCount: Int {
		return WatchedStore.shared.viewingCount(forEpisodeID: self.id.rawValue)
	}

	/// The title of the episode's watch status button.
	var watchStatusButtonTitle: String {
		guard self.watchStatus == .watched else { return L10n.markAsWatched }

		return "✓ \(self.watchStatusButtonAccessibilityLabel)"
	}

	/// The accessibility label of the episode's watch status button.
	var watchStatusButtonAccessibilityLabel: String {
		guard self.watchStatus == .watched else { return L10n.markAsWatched }

		let viewingCount = self.viewingCount
		return viewingCount > 1 ? L10n.watchedTimes(viewingCount) : L10n.watched
	}

	/// The subtitle of the viewing screens naming the episode.
	var viewingSubtitle: String {
		return L10n.episodeNumberAndTitle(self.attributes.number, self.attributes.title)
	}

	// MARK: - Menu
	/// Creates the menu of the episode's watch status button.
	///
	/// - Parameters:
	///    - viewController: The view controller presenting the menu's screens.
	///    - seasonEpisodeIDs: The identifiers of the season's episodes up to the episode.
	///    - toggleHandler: The handler toggling the episode's watch status.
	///
	/// - Returns: The menu of the watch status button.
	func makeWatchStatusMenu(in viewController: UIViewController, seasonEpisodeIDs: [KurozoraItemID]? = nil, toggleHandler: @escaping () async -> Void) -> UIMenu {
		let isWatched = self.watchStatus == .watched
		var menuElements: [UIMenuElement] = []

		if isWatched {
			let watchedAgainAction = UIAction(title: L10n.watchedAgain, image: UIImage(systemName: "arrow.clockwise")) { _ in
				Task {
					await self.watchAgain()
				}
			}
			let addPastViewingAction = UIAction(title: L10n.addPastViewingEllipsis, image: UIImage(systemName: "calendar.badge.clock")) { _ in
				self.presentViewingEditor(on: viewController)
			}
			let viewingHistoryAction = UIAction(title: L10n.viewingHistory, image: UIImage(systemName: "list.bullet.rectangle")) { _ in
				self.presentViewingHistory(on: viewController)
			}
			menuElements.append(UIMenu(title: "", options: .displayInline, children: [watchedAgainAction, addPastViewingAction, viewingHistoryAction]))
		} else {
			let markAsWatchedAction = UIAction(title: L10n.markAsWatched, image: UIImage(systemName: "checkmark")) { _ in
				Task {
					await toggleHandler()
				}
			}
			let watchedEarlierAction = UIAction(title: L10n.watchedEarlier, image: UIImage(systemName: "calendar.badge.clock")) { _ in
				self.presentViewingEditor(on: viewController)
			}
			menuElements.append(UIMenu(title: "", options: .displayInline, children: [markAsWatchedAction, watchedEarlierAction]))
		}

		if let seasonEpisodeIDs = seasonEpisodeIDs, self.attributes.number > 1 {
			var rangeMenuElements: [UIMenuElement] = []

			if Self.mayContainEpisode(in: seasonEpisodeIDs, where: { $0 != .watched }) {
				rangeMenuElements.append(UIAction(title: L10n.markAllAsWatched, image: UIImage(systemName: "checkmark.circle")) { _ in
					Task {
						await self.updateWatchStatusThrough(.watched, seasonEpisodeIDs: seasonEpisodeIDs)
					}
				})
			}

			if Self.mayContainEpisode(in: seasonEpisodeIDs, where: { $0 == .watched }) {
				rangeMenuElements.append(UIAction(title: L10n.markAllAsUnwatched, image: UIImage(systemName: "xmark.circle")) { _ in
					Task {
						let isConfirmed = await viewController.presentDestructiveConfirmation(
							title: L10n.markAllAsUnwatchedQuestion,
							message: L10n.markAllAsUnwatchedMessage(self.attributes.number),
							destructiveActionTitle: L10n.markAllAsUnwatched
						)
						guard isConfirmed else { return }

						await self.updateWatchStatusThrough(.notWatched, seasonEpisodeIDs: seasonEpisodeIDs)
					}
				})
			}

			if !rangeMenuElements.isEmpty {
				menuElements.append(UIMenu(title: L10n.episodesOneTo(self.attributes.number), options: .displayInline, children: rangeMenuElements))
			}
		}

		if isWatched {
			let markAsUnwatchedAction = UIAction(title: L10n.markAsUnwatched, image: UIImage(systemName: "xmark"), attributes: .destructive) { _ in
				Task {
					await toggleHandler()
				}
			}
			menuElements.append(UIMenu(title: "", options: .displayInline, children: [markAsUnwatchedAction]))
		}

		return UIMenu(title: "", children: menuElements)
	}

	// MARK: - Watch Status
	/// Asks the user to confirm unwatching the episode when it was watched more than once.
	///
	/// - Parameter viewController: The view controller presenting the confirmation.
	///
	/// - Returns: Whether the watch status may change.
	func confirmWatchStatusUpdate(on viewController: UIViewController) async -> Bool {
		let viewingCount = self.viewingCount
		guard self.watchStatus == .watched, viewingCount > 1 else { return true }

		return await viewController.presentDestructiveConfirmation(
			title: L10n.markAsUnwatchedQuestion,
			message: L10n.markAsUnwatchedMessage(viewingCount),
			destructiveActionTitle: L10n.markAsUnwatched
		)
	}

	/// Gives the season's episodes up to the episode the given watch status.
	///
	/// - Parameters:
	///    - watchStatus: The watch status the episodes are given.
	///    - seasonEpisodeIDs: The identifiers of the season's episodes up to the episode.
	func updateWatchStatusThrough(_ watchStatus: WatchStatus, seasonEpisodeIDs: [KurozoraItemID]) async {
		guard let slug = User.current?.attributes.slug, !seasonEpisodeIDs.isEmpty else { return }

		let rawEpisodeIDs = seasonEpisodeIDs.map(\.rawValue)
		let addsShowToLibrary = watchStatus == .watched && self.addsShowToLibrary(userSlug: slug)

		await LibraryOutbox.shared.enqueueEpisodesWatchStatus(watchStatus, episodeIDs: rawEpisodeIDs, userSlug: slug)

		for episodeID in rawEpisodeIDs {
			NotificationCenter.default.post(name: .KEpisodeWatchStatusDidUpdate, object: nil, userInfo: ["episodeID": episodeID])
		}
		WidgetCenter.shared.reloadTimelines(ofKind: "app.kurozora.tracker.upNextWidget")

		if addsShowToLibrary {
			self.presentAddedToLibraryNotice()
		}

		await LibraryOutbox.shared.flush()
	}

	/// Returns whether any of the given episodes may have a watch status matching the given condition.
	///
	/// - Parameters:
	///    - episodeIDs: The identifiers of the episodes.
	///    - condition: The condition the watch status meets.
	///
	/// - Returns: Whether an episode matches the condition or has an unknown watch status.
	private static func mayContainEpisode(in episodeIDs: [KurozoraItemID], where condition: (WatchStatus) -> Bool) -> Bool {
		return episodeIDs.contains { episodeID in
			guard let watchStatus = WatchedStore.shared.status(forEpisodeID: episodeID.rawValue) else { return true }
			return condition(watchStatus)
		}
	}

	// MARK: - Viewings
	/// Adds a viewing of the episode at the current moment.
	func watchAgain() async {
		do {
			try await self.addViewings(datePrecision: .exact, watchedAt: nil, times: 1)
		} catch let error as APIError {
			UIApplication.topViewController?.presentAlertController(title: L10n.error, message: error.message)
		} catch {
			UIApplication.topViewController?.presentAlertController(title: L10n.error, message: error.localizedDescription)
		}
	}

	/// Fetches the authenticated user's viewings of the episode.
	///
	/// - Returns: The viewings of the episode, newest first.
	func fetchViewings() async throws -> [EpisodeViewing] {
		var viewings: [EpisodeViewing] = []
		var nextCursor: PageCursor?

		repeat {
			let response = try await KService.episodeViewings(for: [self.id]).cursor(nextCursor).limit(100).response()
			viewings.append(contentsOf: response.data)
			nextCursor = response.nextCursor
		} while nextCursor != nil

		return viewings
	}

	/// Adds viewings of the episode.
	///
	/// - Parameters:
	///    - datePrecision: The precision of the viewings' date.
	///    - watchedAt: The date the episode was watched.
	///    - times: The number of viewings to add.
	///
	/// - Returns: The viewings of the episode, newest first.
	@discardableResult
	func addViewings(datePrecision: ViewingDatePrecision, watchedAt: Date?, times: Int) async throws -> [EpisodeViewing] {
		return try await self.changeViewings {
			try await KService.addEpisodeViewings(to: [self.id], datePrecision: datePrecision)
				.watchedAt(watchedAt)
				.times(times)
				.response()
				.data
		}
	}

	/// Changes the date of the given viewing of the episode.
	///
	/// - Parameters:
	///    - viewing: The viewing to change.
	///    - datePrecision: The precision of the viewing's date.
	///    - watchedAt: The date the episode was watched.
	///
	/// - Returns: The viewings of the episode, newest first.
	@discardableResult
	func updateViewing(_ viewing: EpisodeViewing, datePrecision: ViewingDatePrecision, watchedAt: Date?) async throws -> [EpisodeViewing] {
		return try await self.changeViewings {
			try await KService.updateEpisodeViewings([viewing.id], datePrecision: datePrecision)
				.watchedAt(watchedAt)
				.response()
				.data
		}
	}

	/// Removes the given viewing of the episode.
	///
	/// - Parameter viewing: The viewing to remove.
	///
	/// - Returns: The remaining viewings of the episode, newest first.
	@discardableResult
	func removeViewing(_ viewing: EpisodeViewing) async throws -> [EpisodeViewing] {
		return try await self.changeViewings {
			try await KService.deleteEpisodeViewings([viewing.id]).response().data
		}
	}

	/// Runs the given change and records the episode's resulting viewings.
	///
	/// - Parameter change: The request changing the episode's viewings.
	///
	/// - Returns: The viewings of the episode, newest first.
	private func changeViewings(_ change: () async throws -> [EpisodeViewing]) async throws -> [EpisodeViewing] {
		let episodeID = self.id.rawValue

		await LibraryOutbox.shared.flush()

		self.setViewingsPending(true)
		defer { self.setViewingsPending(false) }

		let viewings = try await change().filter { viewing in
			viewing.relationships.episodes.data.first?.id == self.id
		}
		WatchedStore.shared.setViewingCount(viewings.count, forEpisodeID: episodeID)

		NotificationCenter.default.post(name: .KEpisodeWatchStatusDidUpdate, object: nil, userInfo: ["episodeID": episodeID])
		NotificationCenter.default.post(name: .KEpisodeWatchStatusDidSync, object: nil, userInfo: ["episodeID": episodeID])
		WidgetCenter.shared.reloadTimelines(ofKind: "app.kurozora.tracker.upNextWidget")

		return viewings
	}

	/// Records whether the episode's viewings change is still settling.
	///
	/// - Parameter isPending: Whether the change is still settling.
	private func setViewingsPending(_ isPending: Bool) {
		WatchedStore.shared.setPending(isPending, forEpisodeID: self.id.rawValue)
		NotificationCenter.default.post(name: .KEpisodeWatchStatusDidUpdate, object: nil, userInfo: ["episodeID": self.id.rawValue])
	}

	// MARK: - Presentation
	/// Presents the editor adding a past viewing of the episode or changing the given viewing.
	///
	/// - Parameters:
	///    - viewController: The view controller presenting the editor.
	///    - viewing: The viewing to change.
	///    - viewingsHandler: Receives the episode's viewings after a change.
	func presentViewingEditor(on viewController: UIViewController, viewing: EpisodeViewing? = nil, viewingsHandler: (([EpisodeViewing]) -> Void)? = nil) {
		let episodeViewingEditorCollectionViewController = self.makeViewingEditor(viewing: viewing, viewingsHandler: viewingsHandler)
		let kNavigationController = KNavigationController(rootViewController: episodeViewingEditorCollectionViewController)
		viewController.present(kNavigationController, animated: true)
	}

	/// Creates the editor adding a past viewing of the episode or changing the given viewing.
	///
	/// - Parameters:
	///    - viewing: The viewing to change.
	///    - viewingsHandler: Receives the episode's viewings after a change.
	///
	/// - Returns: The viewing editor.
	func makeViewingEditor(viewing: EpisodeViewing? = nil, viewingsHandler: (([EpisodeViewing]) -> Void)? = nil) -> EpisodeViewingEditorCollectionViewController {
		let episodeViewingEditorCollectionViewController = EpisodeViewingEditorCollectionViewController()
		episodeViewingEditorCollectionViewController.episode = self
		episodeViewingEditorCollectionViewController.viewing = viewing
		episodeViewingEditorCollectionViewController.viewingsHandler = viewingsHandler
		return episodeViewingEditorCollectionViewController
	}

	/// Presents the authenticated user's viewings of the episode.
	///
	/// - Parameter viewController: The view controller presenting the viewings.
	func presentViewingHistory(on viewController: UIViewController) {
		let episodeViewingsCollectionViewController = EpisodeViewingsCollectionViewController()
		episodeViewingsCollectionViewController.episode = self

		let kNavigationController = KNavigationController(rootViewController: episodeViewingsCollectionViewController)
		viewController.present(kNavigationController, animated: true)
	}
}
