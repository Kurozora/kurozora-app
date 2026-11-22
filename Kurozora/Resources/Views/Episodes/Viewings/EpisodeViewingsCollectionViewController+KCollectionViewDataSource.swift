//
//  EpisodeViewingsCollectionViewController+KCollectionViewDataSource.swift
//  Kurozora
//
//  Created by Khoren Katklian on 22/11/2026.
//  Copyright © 2026 Kurozora. All rights reserved.
//

import KurozoraKit
import UIKit

extension EpisodeViewingsCollectionViewController {
	override func registerCells(for collectionView: UICollectionView) -> [UICollectionViewCell.Type] {
		return [EpisodeViewingCollectionViewCell.self]
	}

	override func configureDataSource() {
		let viewingCellRegistration = UICollectionView.CellRegistration<EpisodeViewingCollectionViewCell, KurozoraItemID> { [weak self] cell, _, viewingID in
			guard
				let self = self,
				let viewing = self.viewings.first(where: { $0.id == viewingID })
			else { return }

			cell.configure(dateString: viewing.dateString, detailsString: self.detailsString(for: viewing))
		}

		self.dataSource = UICollectionViewDiffableDataSource<SectionLayoutKind, KurozoraItemID>(collectionView: self.collectionView) { collectionView, indexPath, viewingID in
			collectionView.dequeueConfiguredReusableCell(using: viewingCellRegistration, for: indexPath, item: viewingID)
		}
	}

	override func updateDataSource() {
		let shownViewingIDs = Set(self.dataSource.snapshot().itemIdentifiers)

		var snapshot = NSDiffableDataSourceSnapshot<SectionLayoutKind, KurozoraItemID>()
		snapshot.appendSections([.main])
		snapshot.appendItems(self.viewings.map(\.id), toSection: .main)
		snapshot.reconfigureItems(snapshot.itemIdentifiers.filter { shownViewingIDs.contains($0) })
		self.snapshot = snapshot

		self.dataSource.apply(snapshot) { [weak self] in
			self?.toggleEmptyDataView()
		}
	}
}
