//
//  JournalCollectionViewController+UICollectionViewDelegate.swift
//  Kurozora
//
//  Created by Khoren Katklian on 22/11/2026.
//  Copyright © 2026 Kurozora. All rights reserved.
//

import KurozoraKit
import UIKit

extension JournalCollectionViewController {
	/// Returns the item at the given index path of the given collection view.
	private func itemIdentifier(at indexPath: IndexPath, in collectionView: UICollectionView) -> ItemKind? {
		let dataSource = collectionView === self.dayListCollectionView ? self.dayListDataSource : self.dataSource
		return dataSource?.itemIdentifier(for: indexPath)
	}

	override func collectionView(_ collectionView: UICollectionView, didSelectItemAt indexPath: IndexPath) {
		collectionView.deselectItem(at: indexPath, animated: true)

		switch self.itemIdentifier(at: indexPath, in: collectionView) {
		case .entry(let entry):
			self.showDetails(forShowID: entry.showID)
		case .episode(let viewing), .graphEpisode(let viewing, _), .timelineEpisode(let viewing):
			self.show(EpisodeDetailsCollectionViewController()(with: viewing.episode), sender: nil)
		case .graphRow(.session(let session)):
			self.toggleExpansion(of: session)
		case .timelineRow(let showID):
			guard let row = self.timelineRowsByShowID[showID] else { return }
			self.toggleExpansion(of: row)
		default:
			break
		}
	}

	override func collectionView(_ collectionView: UICollectionView, contextMenuConfigurationForItemAt indexPath: IndexPath, point: CGPoint) -> UIContextMenuConfiguration? {
		let sourceView = collectionView.cellForItem(at: indexPath)?.contentView

		switch self.itemIdentifier(at: indexPath, in: collectionView) {
		case .entry(let entry):
			return self.contextMenuConfiguration(forShowID: entry.showID, at: indexPath, sourceView: sourceView)
		case .graphRow(.session(let session)):
			return self.contextMenuConfiguration(forShowID: session.showID, at: indexPath, sourceView: sourceView)
		case .timelineRow(let showID):
			return self.contextMenuConfiguration(forShowID: showID, at: indexPath, sourceView: sourceView)
		case .episode(let viewing), .graphEpisode(let viewing, _), .timelineEpisode(let viewing):
			return viewing.episode.contextMenuConfiguration(in: self, userInfo: ["indexPath": indexPath], sourceView: sourceView, barButtonItem: nil)
		default:
			return nil
		}
	}

	override func collectionView(_ collectionView: UICollectionView, previewForHighlightingContextMenuWithConfiguration configuration: UIContextMenuConfiguration) -> UITargetedPreview? {
		self.rowPreview(for: configuration, in: collectionView)
	}

	override func collectionView(_ collectionView: UICollectionView, previewForDismissingContextMenuWithConfiguration configuration: UIContextMenuConfiguration) -> UITargetedPreview? {
		self.rowPreview(for: configuration, in: collectionView)
	}

	/// Returns the preview of a graph or timeline row without its lanes or marks.
	///
	/// - Parameters:
	///    - configuration: The configuration of the context menu.
	///    - collectionView: The collection view presenting the menu.
	///
	/// - Returns: The preview of the row's image and labels.
	private func rowPreview(for configuration: UIContextMenuConfiguration, in collectionView: UICollectionView) -> UITargetedPreview? {
		guard
			collectionView === self.collectionView,
			let indexPath = configuration.identifier as? IndexPath,
			let cell = collectionView.cellForItem(at: indexPath),
			cell.window != nil
		else { return nil }

		let previewView: UIView
		switch cell {
		case let graphCell as JournalGraphCollectionViewCell:
			previewView = graphCell.previewView
		case let episodeCell as JournalEpisodeCollectionViewCell where self.viewMode == .graph:
			previewView = episodeCell.previewView
		case let timelineCell as JournalTimelineCollectionViewCell:
			previewView = timelineCell.previewView
		default:
			return nil
		}

		let parameters = UIPreviewParameters()
		parameters.backgroundColor = .clear
		return UITargetedPreview(view: previewView, parameters: parameters)
	}

	override func collectionView(_ collectionView: UICollectionView, willDisplay cell: UICollectionViewCell, forItemAt indexPath: IndexPath) {
		guard collectionView === self.collectionView else { return }

		if let timelineCell = cell as? JournalTimelineCollectionViewCell {
			timelineCell.setTimelineOffset(self.timelineOffset, animated: false)
		}

		guard self.viewMode == .list || self.viewMode == .graph else { return }

		let snapshot = self.dataSource.snapshot()
		let isNearEnd = self.viewMode == .graph || self.scope == .undated
			? indexPath.item >= snapshot.numberOfItems - 10
			: indexPath.section >= snapshot.numberOfSections - 3

		if isNearEnd {
			Task { [weak self] in
				await self?.fetchNextPage()
			}
		}
	}

	override func scrollViewWillEndDragging(_ scrollView: UIScrollView, withVelocity velocity: CGPoint, targetContentOffset: UnsafeMutablePointer<CGPoint>) {
		guard
			scrollView === self.collectionView,
			self.viewMode == .calendar,
			let restingMonth = self.calendarRestingMonth(forProposedOffset: targetContentOffset.pointee.y, velocity: velocity.y)
		else { return }

		targetContentOffset.pointee.y = restingMonth.top - self.collectionView.adjustedContentInset.top
		self.settleCalendar(on: restingMonth.month)
	}

	override func scrollViewDidEndDecelerating(_ scrollView: UIScrollView) {
		guard scrollView === self.collectionView else { return }

		if self.viewMode == .calendar {
			self.settleCalendarAfterScrolling()
		} else {
			self.revealVisibleTimelineRows(animated: true)
		}
	}

	override func scrollViewDidEndDragging(_ scrollView: UIScrollView, willDecelerate decelerate: Bool) {
		guard scrollView === self.collectionView, !decelerate else { return }

		if self.viewMode == .calendar {
			self.settleCalendarAfterScrolling()
		} else {
			self.revealVisibleTimelineRows(animated: true)
		}
	}

	override func scrollViewDidScrollToTop(_ scrollView: UIScrollView) {
		guard scrollView === self.collectionView else { return }
		self.revealVisibleTimelineRows(animated: true)
	}
}
