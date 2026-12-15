//
//  UsersListCollectionViewController+PinnedRow.swift
//  Kurozora
//
//  Created by Khoren Katklian on 15/12/2026.
//  Copyright © 2026 Kurozora. All rights reserved.
//

import KurozoraKit
import UIKit

extension UsersListCollectionViewController {
	/// The index of the signed-in user in the loaded leaderboard.
	var ownRowIndex: Int? {
		guard let userID = User.current?.id else { return nil }
		return self.userIdentities.firstIndex(where: { $0.id == userID })
	}

	/// The index path of the signed-in user's row in the loaded leaderboard.
	var ownRowIndexPath: IndexPath? {
		guard let index = self.ownRowIndex else { return nil }

		if index < 3 {
			guard let section = self.snapshot?.indexOfSection(.podium) else { return nil }
			let podiumItems = [1, 0, 2]
			return IndexPath(item: podiumItems[index], section: section)
		}

		guard let section = self.snapshot?.indexOfSection(.main) else { return nil }
		return IndexPath(item: index - 3, section: section)
	}

	/// Pins the signed-in user's row to the bottom of the leaderboard.
	func configurePinnedRow() {
		guard self.mentionSelectionDelegate == nil, let user = User.current else { return }

		let pinnedRowView = LeaderboardPinnedRowView()
		pinnedRowView.configure(using: user, rank: user.attributes.reputationRank)
		pinnedRowView.addGestureRecognizer(UITapGestureRecognizer(target: self, action: #selector(self.handlePinnedRowTap)))
		self.view.addSubview(pinnedRowView)

		if #available(iOS 26.0, macOS 26.0, tvOS 26.0, visionOS 26.0, watchOS 26.0, *) {
			let interaction = UIScrollEdgeElementContainerInteraction()
			interaction.scrollView = self.collectionView
			interaction.edge = .bottom
			pinnedRowView.addInteraction(interaction)
		}

		let horizontalInset = Layouts.horizontalInset - LeaderboardPinnedRowView.padding

		NSLayoutConstraint.activate([
			pinnedRowView.leadingAnchor.constraint(equalTo: self.view.readableContentGuide.leadingAnchor, constant: horizontalInset),
			pinnedRowView.trailingAnchor.constraint(equalTo: self.view.readableContentGuide.trailingAnchor, constant: -horizontalInset),
			pinnedRowView.bottomAnchor.constraint(equalTo: self.view.safeAreaLayoutGuide.bottomAnchor, constant: -LeaderboardPinnedRowView.padding),
		])

		self.pinnedRowView = pinnedRowView
	}

	/// Shows the signed-in user's loaded place on the pinned row.
	func updatePinnedRow() {
		guard let pinnedRowView = self.pinnedRowView, let user = User.current else { return }

		if let index = self.ownRowIndex {
			pinnedRowView.configure(using: user, rank: index + 1)
		}

		self.updatePinnedRowVisibility()
	}

	/// Insets the list so its last row clears the pinned row.
	func updatePinnedRowInset() {
		guard let pinnedRowView = self.pinnedRowView else { return }

		let inset = pinnedRowView.bounds.height + LeaderboardPinnedRowView.padding
		guard inset != self.pinnedRowInset else { return }

		self.collectionView.contentInset.bottom += inset - self.pinnedRowInset
		self.collectionView.verticalScrollIndicatorInsets.bottom += inset - self.pinnedRowInset
		self.pinnedRowInset = inset
	}

	/// Fades the pinned row out once the list reaches the signed-in user's row.
	func updatePinnedRowVisibility() {
		guard let pinnedRowView = self.pinnedRowView else { return }

		var hasReachedOwnRow = false

		if let indexPath = self.ownRowIndexPath,
		   let frame = self.collectionView.layoutAttributesForItem(at: indexPath)?.frame {
			let rowTop = self.collectionView.convert(frame, to: self.view).minY
			let lockupCell = pinnedRowView.lockupCell
			let lockupTop = lockupCell.convert(lockupCell.bounds, to: self.view).minY
			hasReachedOwnRow = rowTop <= lockupTop
		}

		guard hasReachedOwnRow != self.hasReachedOwnRow else { return }

		self.hasReachedOwnRow = hasReachedOwnRow
		pinnedRowView.isUserInteractionEnabled = !hasReachedOwnRow

		UIView.animate(withDuration: 0.25) {
			pinnedRowView.alpha = hasReachedOwnRow ? 0.0 : 1.0
		}
	}

	/// Scrolls to the signed-in user's row, or opens Explore when they aren't ranked.
	@objc func handlePinnedRowTap() {
		guard (User.current?.attributes.reputationCount ?? 0) > 0 else {
			self.view.window?.windowScene.flatMap { NavigationContext(scene: $0) }?.selectTab(.home)
			return
		}

		Task { [weak self] in
			await self?.scrollToOwnRow()
		}
	}

	/// Scrolls to the signed-in user's row.
	func scrollToOwnRow() async {
		guard !self.isJumpingToOwnRow else { return }

		self.isJumpingToOwnRow = true
		defer { self.isJumpingToOwnRow = false }

		while self.ownRowIndex == nil, self.nextPageCursor != nil {
			if self.isRequestInProgress {
				try? await Task.sleep(nanoseconds: 100_000_000)
				continue
			}

			let loadedCount = self.userIdentities.count
			await self.fetchItems()

			if self.userIdentities.count == loadedCount {
				break
			}
		}

		guard let indexPath = self.ownRowIndexPath,
			  let frame = self.collectionView.layoutAttributesForItem(at: indexPath)?.frame
		else { return }

		let visibleRect = self.collectionView.bounds.inset(by: self.collectionView.adjustedContentInset)

		if visibleRect.contains(frame) {
			self.highlightOwnRow(at: indexPath)
			return
		}

		self.pendingHighlightIndexPath = indexPath
		self.collectionView.scrollToItem(at: indexPath, at: .centeredVertically, animated: true)
	}

	/// Briefly highlights the signed-in user's row.
	///
	/// - Parameter indexPath: The index path of the row.
	func highlightOwnRow(at indexPath: IndexPath) {
		guard let cell = self.collectionView.cellForItem(at: indexPath) else { return }

		let padding = LeaderboardPinnedRowView.padding
		let highlightView = UIView(frame: cell.frame.insetBy(dx: -padding, dy: 0.0))
		highlightView.backgroundColor = KThemePicker.tintColor.colorValue.withAlphaComponent(0.2)
		highlightView.layer.cornerRadius = min(highlightView.bounds.width, highlightView.bounds.height) / 2.0
		highlightView.layer.cornerCurve = .continuous
		highlightView.isUserInteractionEnabled = false
		highlightView.alpha = 0.0
		self.collectionView.insertSubview(highlightView, belowSubview: cell)

		UIView.animate(withDuration: 0.25) {
			highlightView.alpha = 1.0
		} completion: { _ in
			UIView.animate(withDuration: 0.5, delay: 0.75, options: []) {
				highlightView.alpha = 0.0
			} completion: { _ in
				highlightView.removeFromSuperview()
			}
		}
	}
}
