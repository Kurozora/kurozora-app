//
//  LibraryEntryProvider.swift
//  Kurozora
//
//  Created by Khoren Katklian on 18/12/2026.
//  Copyright © 2026 Kurozora. All rights reserved.
//

import Foundation
import KurozoraKit

/// Loads the library entries of one user and publishes their changes.
@MainActor
final class LibraryEntryProvider: NSObject {
	// MARK: - Properties
	/// The user whose library the provider loads.
	let user: User

	/// The handler called with each snapshot published after a change.
	var onChange: ((LibraryEntrySnapshot) -> Void)?

	/// The account slug of the signed-in user when the library is their own.
	private let ownUserSlug: String?

	/// The latest snapshot of the signed-in user's library.
	private var snapshot: LibraryEntrySnapshot?

	/// The observer of the local entries of the snapshot's kind.
	private var libraryObserver: LocalLibraryEntryObserver?

	/// The trackable identifiers of the entries changed since the last flush.
	private var pendingTrackableIDs: Set<String> = []

	/// Whether a flush of the pending changes is scheduled.
	private var isFlushScheduled = false

	/// Whether a sync was in flight at the last sync progress change.
	private var wasSyncing: Bool

	// MARK: - Initializers
	/// Creates a provider of the given user's library.
	///
	/// - Parameter user: The user whose library the provider loads.
	init(user: User) {
		self.user = user
		self.ownUserSlug = user == User.current ? User.current?.attributes.slug : nil
		self.wasSyncing = LibrarySyncProgress.shared.isSyncing
		super.init()

		if self.ownUserSlug != nil {
			NotificationCenter.default.addObserver(self, selector: #selector(self.handleSyncProgressDidChange), name: .KLibrarySyncProgressDidChange, object: nil)
		}
	}

	// MARK: - Functions
	/// Returns the library entries of the given kind.
	///
	/// - Parameter kind: The library kind to load.
	///
	/// - Returns: The snapshot of the entries.
	///
	/// - Throws: The error the library index request failed with.
	func snapshot(for kind: LibraryKind) async throws -> LibraryEntrySnapshot {
		guard let ownUserSlug = self.ownUserSlug else {
			let entries = try await LibraryIndexStore.shared.index(forUser: self.user, kind: kind)
			return LibraryEntrySnapshot(kind: kind, entries: entries)
		}

		let snapshot = LibraryEntrySnapshot(kind: kind, entries: Self.projections(kind: kind, userSlug: ownUserSlug))
		self.snapshot = snapshot
		self.pendingTrackableIDs = []
		self.observeEntries(kind: kind, userSlug: ownUserSlug)

		return snapshot
	}

	/// Syncs the library of the given kind and publishes the result.
	///
	/// - Parameter kind: The library kind to refresh.
	func refresh(kind: LibraryKind) async {
		guard let ownUserSlug = self.ownUserSlug else {
			do {
				let entries = try await LibraryIndexStore.shared.index(forUser: self.user, kind: kind)
				self.onChange?(LibraryEntrySnapshot(kind: kind, entries: entries, changedTrackableIDs: Set(entries.map(\.trackableID))))
			} catch {
				print("Library index refresh failed: \(error.localizedDescription)")
			}

			return
		}

		await LibrarySyncEngine.shared.syncAll(forUserSlug: ownUserSlug)
		self.rebuild()
	}

	/// Observes the local entries of the given kind.
	///
	/// - Parameters:
	///    - kind: The library kind to observe.
	///    - userSlug: The user's account slug.
	private func observeEntries(kind: LibraryKind, userSlug: String) {
		self.libraryObserver = LocalLibraryEntryObserver(
			matching: LocalLibraryEntryObserver.matches(userSlug: userSlug, kind: kind),
			onChange: { [weak self] entry in
				self?.enqueueChange(forTrackableID: entry.trackableID, kind: kind)
			},
			onRemove: { [weak self] removed in
				self?.enqueueChange(forTrackableID: removed.trackableID, kind: kind)
			}
		)
	}

	/// Records a change to the entry of the given trackable and schedules a flush.
	///
	/// - Parameters:
	///    - trackableID: The identifier of the changed trackable.
	///    - kind: The library kind of the changed entry.
	private func enqueueChange(forTrackableID trackableID: String, kind: LibraryKind) {
		guard kind == self.snapshot?.kind else { return }

		self.pendingTrackableIDs.insert(trackableID)

		guard !self.isFlushScheduled else { return }
		self.isFlushScheduled = true

		Task { @MainActor [weak self] in
			self?.flushPendingChanges()
		}
	}

	/// Publishes a snapshot with the pending changes read from the local store.
	private func flushPendingChanges() {
		self.isFlushScheduled = false

		guard let ownUserSlug = self.ownUserSlug, let snapshot = self.snapshot, !self.pendingTrackableIDs.isEmpty else { return }
		let changedTrackableIDs = self.pendingTrackableIDs
		self.pendingTrackableIDs = []

		var changedEntries: [String: LibraryEntryProjection] = [:]

		for entry in LibraryStore.shared.entries(forTrackableIDs: changedTrackableIDs, userSlug: ownUserSlug, kind: snapshot.kind) where changedEntries[entry.trackableID] == nil {
			changedEntries[entry.trackableID] = LibraryEntryProjection(entry: entry)
		}

		var entries = snapshot.entries.compactMap { entry -> LibraryEntryProjection? in
			guard changedTrackableIDs.contains(entry.trackableID) else { return entry }
			return changedEntries.removeValue(forKey: entry.trackableID)
		}
		entries.append(contentsOf: changedEntries.values)

		self.publish(LibraryEntrySnapshot(kind: snapshot.kind, entries: entries, changedTrackableIDs: changedTrackableIDs))
	}

	/// Publishes a snapshot read in full from the local store.
	private func rebuild() {
		guard let ownUserSlug = self.ownUserSlug, let kind = self.snapshot?.kind else { return }

		let entries = Self.projections(kind: kind, userSlug: ownUserSlug)
		self.pendingTrackableIDs = []
		self.publish(LibraryEntrySnapshot(kind: kind, entries: entries, changedTrackableIDs: Set(entries.map(\.trackableID))))
	}

	/// Stores the given snapshot and hands it to the change handler.
	///
	/// - Parameter snapshot: The snapshot to publish.
	private func publish(_ snapshot: LibraryEntrySnapshot) {
		self.snapshot = snapshot
		self.onChange?(snapshot)
	}

	/// Returns the projections of the local entries of the given kind.
	///
	/// - Parameters:
	///    - kind: The library kind to read.
	///    - userSlug: The user's account slug.
	///
	/// - Returns: The projections sorted by `updatedAt` descending.
	private static func projections(kind: LibraryKind, userSlug: String) -> [LibraryEntryProjection] {
		return LibraryStore.shared.entries(forUserSlug: userSlug, kind: kind).map { LibraryEntryProjection(entry: $0) }
	}

	@objc private func handleSyncProgressDidChange() {
		Task { @MainActor [weak self] in
			self?.syncProgressDidChange()
		}
	}

	/// Publishes a rebuilt snapshot when a sync finishes.
	private func syncProgressDidChange() {
		let isSyncing = LibrarySyncProgress.shared.isSyncing
		let didFinishSyncing = self.wasSyncing && !isSyncing
		self.wasSyncing = isSyncing

		guard didFinishSyncing else { return }
		self.rebuild()
	}
}
