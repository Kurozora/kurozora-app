//
//  LibraryListCollectionViewController+UICollectionViewDelegate.swift
//  Kurozora
//
//  Created by Khoren Katklian on 22/02/2021.
//  Copyright © 2021 Kurozora. All rights reserved.
//

import KurozoraKit
import UIKit

extension LibraryListCollectionViewController {
	override func collectionView(_ collectionView: UICollectionView, didSelectItemAt indexPath: IndexPath) {
		guard !self.isEditing else {
			self.delegate?.libraryListViewController(self, didUpdateSelection: collectionView.indexPathsForSelectedItems ?? [])
			return
		}

		guard let entry = self.projection(at: indexPath) else { return }

		switch self.libraryKind {
		case .shows: self.show(.showDetailsSegue, sender: entry)
		case .literatures: self.show(.literatureDetailsSegue, sender: entry)
		case .games: self.show(.gameDetailsSegue, sender: entry)
		}
	}

	override func collectionView(_ collectionView: UICollectionView, didDeselectItemAt indexPath: IndexPath) {
		guard self.isEditing else { return }
		self.delegate?.libraryListViewController(self, didUpdateSelection: collectionView.indexPathsForSelectedItems ?? [])
	}

	override func collectionView(_ collectionView: UICollectionView, willDisplay cell: UICollectionViewCell, forItemAt indexPath: IndexPath) {
		guard !self.isEditing, !self.isViewingOtherUser else { return }

		if self.entries.count - 20 < indexPath.item && self.entries.count < self.totalLibraryItemsCount {
			Task { [weak self] in
				guard let self = self else { return }
				await self.fetchLibrary()
			}
		}
	}

	override func setEditing(_ editing: Bool, animated: Bool) {
		guard self.isEditing != editing else { return }

		super.setEditing(editing, animated: animated)
		self.collectionView.isEditing = editing
		self.clearsSelectionOnViewWillAppear = !editing

		// Reload visible items to make sure our collection view cells show their selection indicators.
		self.reconfigureAllSnapshotItems(animated: true)

		if !editing {
			// Clear selection if leaving edit mode.
			self.collectionView.indexPathsForSelectedItems?.forEach { indexPath in
				self.collectionView.deselectItem(at: indexPath, animated: animated)
			}
		}
	}

	override func collectionView(_ collectionView: UICollectionView, shouldBeginMultipleSelectionInteractionAt indexPath: IndexPath) -> Bool {
		return self.viewedUser?.id == User.current?.id
	}

	override func collectionView(_ collectionView: UICollectionView, didBeginMultipleSelectionInteractionAt indexPath: IndexPath) {
		(self.tabmanParent as? LibraryViewController)?.setEditing(true, animated: true)
	}

	override func collectionViewDidEndMultipleSelectionInteraction(_ collectionView: UICollectionView) {}

	// MARK: - Managing Context Menus
	override func collectionView(_ collectionView: UICollectionView, contextMenuConfigurationForItemAt indexPath: IndexPath, point: CGPoint) -> UIContextMenuConfiguration? {
		guard !self.isEditing else { return nil }
		let collectionViewCell = collectionView.cellForItem(at: indexPath)

		if self.isViewingOtherUser {
			return self.projection(at: indexPath)?.contextMenuConfiguration(in: self, userInfo: ["indexPath": indexPath], sourceView: collectionViewCell?.contentView, barButtonItem: nil)
		}

		return self.entries[safe: indexPath.item]?.contextMenuConfiguration(in: self, userInfo: ["indexPath": indexPath], sourceView: collectionViewCell?.contentView, barButtonItem: nil)
	}
}
