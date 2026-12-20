//
//  LibraryListCollectionViewController+Sections.swift
//  Kurozora
//
//  Created by Khoren Katklian on 19/12/2026.
//  Copyright © 2026 Kurozora. All rights reserved.
//

import KurozoraKit
import UIKit

// MARK: - Status sections
extension LibraryListCollectionViewController {
	/// The inset of the list's content from the trailing edge.
	var listTrailingInset: CGFloat {
		return 10.0 + self.sectionIndexWidth
	}

	/// Shows the status, entry count and fold state of the given section in the header.
	///
	/// - Parameters:
	///    - statusHeader: The header to configure.
	///    - section: The index of the section.
	func configureStatusHeader(_ statusHeader: LibraryStatusHeaderReusableView, inSection section: Int) {
		guard let entrySection = self.entrySections[safe: section] else { return }

		let isCollapsed = self.collapsedStatuses[self.libraryKind]?.contains(entrySection.status) ?? false
		statusHeader.configure(title: entrySection.status.stringValue(for: self.libraryKind), count: entrySection.entries.count, isCollapsed: isCollapsed, trailingInset: self.listTrailingInset)
	}

	/// Refreshes the visible status headers.
	func reconfigureStatusHeaders() {
		let elementKind = LibraryStatusHeaderReusableView.elementKind

		for indexPath in self.collectionView.indexPathsForVisibleSupplementaryElements(ofKind: elementKind) {
			guard let statusHeader = self.collectionView.supplementaryView(forElementKind: elementKind, at: indexPath) as? LibraryStatusHeaderReusableView else { continue }
			self.configureStatusHeader(statusHeader, inSection: indexPath.section)
		}
	}

	/// Keeps the scroll edge effect on whichever status header overlaps the top edge.
	func updateStatusHeaderEdgeEffect() {
		guard #available(iOS 26.0, *), self.viewMode == .list else { return }

		let interaction: UIScrollEdgeElementContainerInteraction

		if let statusHeaderEdgeInteraction = self.statusHeaderEdgeInteraction as? UIScrollEdgeElementContainerInteraction {
			interaction = statusHeaderEdgeInteraction
		} else {
			interaction = UIScrollEdgeElementContainerInteraction()
			interaction.scrollView = self.collectionView
			interaction.edge = .top
			self.statusHeaderEdgeInteraction = interaction
		}

		let topEdgeY = self.collectionView.contentOffset.y + self.collectionView.adjustedContentInset.top
		let overlapMargin: CGFloat = 1.0

		func overlapsTopEdge(_ statusHeader: UIView) -> Bool {
			return statusHeader.frame.minY <= topEdgeY + overlapMargin && statusHeader.frame.maxY > topEdgeY - overlapMargin
		}

		if let currentStatusHeader = interaction.view, overlapsTopEdge(currentStatusHeader) {
			return
		}

		let topStatusHeader = self.collectionView.visibleSupplementaryViews(ofKind: LibraryStatusHeaderReusableView.elementKind).first(where: overlapsTopEdge)

		guard interaction.view !== topStatusHeader else { return }

		interaction.view?.removeInteraction(interaction)
		topStatusHeader?.addInteraction(interaction)
	}

	/// Scrolls the list to the section of the given status.
	///
	/// - Parameter status: The status to scroll to.
	func scrollToSection(of status: LibraryStatus) {
		guard self.entrySections.contains(where: { $0.status == status }) else { return }

		self.collectionView.layoutIfNeeded()
		self.scrollToSectionTop(of: status)

		self.collectionView.layoutIfNeeded()
		self.scrollToSectionTop(of: status)
	}

	/// Scrolls the list so the section of the given status starts under the top bars.
	///
	/// - Parameter status: The status to scroll to.
	private func scrollToSectionTop(of status: LibraryStatus) {
		guard let sectionMinY = self.sectionMinY(of: status) else { return }

		let adjustedContentInset = self.collectionView.adjustedContentInset
		let minimumOffsetY = -adjustedContentInset.top
		let maximumOffsetY = max(minimumOffsetY, self.collectionView.contentSize.height - self.collectionView.bounds.height + adjustedContentInset.bottom)
		let offsetY = min(max(sectionMinY - adjustedContentInset.top, minimumOffsetY), maximumOffsetY)

		guard abs(self.collectionView.contentOffset.y - offsetY) > 0.5 else { return }
		self.collectionView.setContentOffset(CGPoint(x: self.collectionView.contentOffset.x, y: offsetY), animated: false)
	}

	/// Returns where the section of the given status starts in the list's content.
	///
	/// - Parameter status: The status of the section.
	///
	/// - Returns: The top of the section's header.
	private func sectionMinY(of status: LibraryStatus) -> CGFloat? {
		guard let section = self.entrySections.firstIndex(where: { $0.status == status }) else { return nil }

		let layout = self.collectionView.collectionViewLayout
		let sectionIndexPath = IndexPath(item: 0, section: section)
		guard let headerAttributes = layout.layoutAttributesForSupplementaryView(ofKind: LibraryStatusHeaderReusableView.elementKind, at: sectionIndexPath) else { return nil }

		guard self.dataSource.snapshot().numberOfItems(inSection: .status(status)) > 0, let itemAttributes = layout.layoutAttributesForItem(at: sectionIndexPath) else {
			return headerAttributes.frame.minY
		}

		return itemAttributes.frame.minY - headerAttributes.frame.height
	}
}

// MARK: - LibraryStatusHeaderReusableViewDelegate
extension LibraryListCollectionViewController: LibraryStatusHeaderReusableViewDelegate {
	func libraryStatusHeaderDidTap(_ header: LibraryStatusHeaderReusableView) {
		let elementKind = LibraryStatusHeaderReusableView.elementKind
		let indexPath = self.collectionView.indexPathsForVisibleSupplementaryElements(ofKind: elementKind).first { indexPath in
			self.collectionView.supplementaryView(forElementKind: elementKind, at: indexPath) === header
		}

		guard let section = indexPath?.section, let status = self.entrySections[safe: section]?.status else { return }

		var collapsedStatuses = self.collapsedStatuses[self.libraryKind] ?? []

		if collapsedStatuses.contains(status) {
			collapsedStatuses.remove(status)
		} else {
			collapsedStatuses.insert(status)
		}

		self.collapsedStatuses[self.libraryKind] = collapsedStatuses
		self.applyEntries(reconfiguring: [])

		self.collectionView.layoutIfNeeded()

		guard let sectionMinY = self.sectionMinY(of: status), sectionMinY < self.collectionView.contentOffset.y + self.collectionView.adjustedContentInset.top else { return }
		self.scrollToSectionTop(of: status)
	}
}
