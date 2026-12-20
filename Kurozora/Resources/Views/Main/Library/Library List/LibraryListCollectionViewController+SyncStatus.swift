//
//  LibraryListCollectionViewController+SyncStatus.swift
//  Kurozora
//
//  Created by Khoren Katklian on 12/09/2026.
//  Copyright © 2026 Kurozora. All rights reserved.
//

import KurozoraKit
import UIKit

// MARK: - Sync status
extension LibraryListCollectionViewController {
	/// The frame of the sync status in the list's content.
	var syncStatusFrame: CGRect? {
		guard self.showsSyncStatus else { return nil }

		let topRect = CGRect(x: 0.0, y: 0.0, width: max(self.collectionView.bounds.width, 1.0), height: 1.0)
		return self.collectionView.collectionViewLayout.layoutAttributesForElements(in: topRect)?
			.first { $0.representedElementKind == LibrarySyncStatusView.elementKind }?
			.frame
	}

	/// Observes the library sync and loads the sync status.
	func configureSyncStatusView() {
		guard !self.isViewingOtherUser else { return }

		NotificationCenter.default.addObserver(self, selector: #selector(self.handleSyncStatusDidChange), name: .KLibrarySyncProgressDidChange, object: nil)
		self.refreshSyncStatus()
	}

	/// Adds the sync status to the layout while the list has entries.
	func updateSyncStatusVisibility() {
		let showsSyncStatus = !self.isViewingOtherUser && !self.entries.isEmpty
		guard showsSyncStatus != self.showsSyncStatus else { return }

		self.showsSyncStatus = showsSyncStatus

		if showsSyncStatus {
			self.didParkSyncStatus = false
		}

		(self.collectionView.collectionViewLayout as? UICollectionViewCompositionalLayout)?.configuration = self.makeLayoutConfiguration()
	}

	/// Scrolls the sync status out of view once on a list long enough to hide it.
	func parkSyncStatusIfNeeded() {
		guard !self.didParkSyncStatus, self.collectionView.window != nil, let syncStatusFrame = self.syncStatusFrame, !syncStatusFrame.isEmpty else { return }

		let adjustedContentInset = self.collectionView.adjustedContentInset
		let visibleHeight = self.collectionView.bounds.height - adjustedContentInset.top - adjustedContentInset.bottom
		guard visibleHeight > 0.0, self.collectionView.contentSize.height > visibleHeight + syncStatusFrame.maxY else { return }

		self.didParkSyncStatus = true
		self.collectionView.contentOffset.y = -adjustedContentInset.top + syncStatusFrame.maxY
	}

	/// Refreshes the sync status.
	func refreshSyncStatus() {
		let stats: String
		let status: String

		if let userSlug = User.current?.attributes.slug {
			status = LibrarySyncProgress.shared.isSyncing
				? L10n.syncingNow
				: LibrarySyncProgress.lastSyncSentence(for: LocalSyncCursor.lastSyncedAt(forUserSlug: userSlug, in: PersistenceController.shared.viewContext))

			var counts: [String: Int] = [:]

			if let librarySnapshot = self.librarySnapshot, librarySnapshot.kind == self.libraryKind {
				switch self.viewMode {
				case .pages:
					counts = librarySnapshot.mediaTypeCounts(status: self.libraryStatus)
				case .list:
					counts = librarySnapshot.mediaTypeCounts()
				}
			}

			let orderedNames = self.orderedMediaTypeNames
			stats = counts
				.sorted { lhs, rhs in
					let lhsIndex = orderedNames.firstIndex(of: lhs.key) ?? orderedNames.count
					let rhsIndex = orderedNames.firstIndex(of: rhs.key) ?? orderedNames.count
					return lhsIndex == rhsIndex ? lhs.key < rhs.key : lhsIndex < rhsIndex
				}
				.map { "\($0.value) \($0.key)" }
				.joined(separator: ", ")
		} else {
			stats = ""
			status = LibrarySyncProgress.lastSyncSentence(for: nil)
		}

		guard stats != self.syncStatusStats || status != self.syncStatusText else { return }

		self.syncStatusStats = stats
		self.syncStatusText = status

		let syncStatusViews = self.collectionView.visibleSupplementaryViews(ofKind: LibrarySyncStatusView.elementKind).compactMap { $0 as? LibrarySyncStatusView }
		guard !syncStatusViews.isEmpty else { return }

		syncStatusViews.forEach { $0.configure(stats: stats, status: status) }
		self.collectionView.collectionViewLayout.invalidateLayout()
	}

	/// The media type names in the order their kind declares them.
	private var orderedMediaTypeNames: [String] {
		switch self.libraryKind {
		case .shows:
			return ShowType.allCases.map(\.name)
		case .literatures:
			return LiteratureType.allCases.map(\.name)
		case .games:
			return GameType.allCases.map(\.name)
		}
	}

	@objc private func handleSyncStatusDidChange() {
		Task { @MainActor [weak self] in
			self?.refreshSyncStatus()
		}
	}
}

// MARK: - UIScrollViewDelegate
extension LibraryListCollectionViewController {
	override func scrollViewDidScroll(_ scrollView: UIScrollView) {
		self.updateStatusHeaderEdgeEffect()
	}

	override func scrollViewWillEndDragging(_ scrollView: UIScrollView, withVelocity velocity: CGPoint, targetContentOffset: UnsafeMutablePointer<CGPoint>) {
		guard let syncStatusFrame = self.syncStatusFrame else { return }

		let shownOffsetY = -scrollView.adjustedContentInset.top + syncStatusFrame.minY
		let hiddenOffsetY = -scrollView.adjustedContentInset.top + syncStatusFrame.maxY
		let targetOffsetY = targetContentOffset.pointee.y

		guard targetOffsetY > shownOffsetY, targetOffsetY < hiddenOffsetY else { return }

		let midpointOffsetY = (shownOffsetY + hiddenOffsetY) / 2
		let showsStatus = velocity.y < 0 || (velocity.y == 0 && targetOffsetY < midpointOffsetY)
		targetContentOffset.pointee.y = showsStatus ? shownOffsetY : hiddenOffsetY
	}
}
