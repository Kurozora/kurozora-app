//
//  EpisodeViewingEditorCollectionViewController+KCollectionViewDataSource.swift
//  Kurozora
//
//  Created by Khoren Katklian on 22/11/2026.
//  Copyright © 2026 Kurozora. All rights reserved.
//

import KurozoraKit
import UIKit

extension EpisodeViewingEditorCollectionViewController {
	override func registerCells(for collectionView: UICollectionView) -> [UICollectionViewCell.Type] {
		return [
			ViewingOptionCollectionViewCell.self,
			ViewingDatePickerCollectionViewCell.self,
			ViewingTimeToggleCollectionViewCell.self,
			ViewingTimesCollectionViewCell.self
		]
	}

	override func configureDataSource() {
		let optionCellRegistration = UICollectionView.CellRegistration<ViewingOptionCollectionViewCell, ItemKind> { [weak self] cell, _, itemKind in
			guard let self = self else { return }

			switch itemKind {
			case .datedOption:
				cell.configure(title: L10n.onADate, isChosen: self.isDated)
			default:
				cell.configure(title: L10n.dontRememberTheDate, isChosen: !self.isDated)
			}
		}

		let datePickerCellRegistration = UICollectionView.CellRegistration<ViewingDatePickerCollectionViewCell, ItemKind> { [weak self] cell, _, _ in
			guard let self = self else { return }
			cell.configure(date: self.watchedAt, includesTime: self.includesTime, isEnabled: self.isDated, delegate: self)
		}

		let timeToggleCellRegistration = UICollectionView.CellRegistration<ViewingTimeToggleCollectionViewCell, ItemKind> { [weak self] cell, _, _ in
			guard let self = self else { return }
			cell.configure(isOn: self.includesTime, isEnabled: self.isDated, delegate: self)
		}

		let timesCellRegistration = UICollectionView.CellRegistration<ViewingTimesCollectionViewCell, ItemKind> { [weak self] cell, _, _ in
			guard let self = self else { return }
			cell.configure(times: self.times, delegate: self)
		}

		self.dataSource = UICollectionViewDiffableDataSource<SectionLayoutKind, ItemKind>(collectionView: self.collectionView) { collectionView, indexPath, itemKind in
			switch itemKind {
			case .datedOption, .undatedOption:
				return collectionView.dequeueConfiguredReusableCell(using: optionCellRegistration, for: indexPath, item: itemKind)
			case .datePicker:
				return collectionView.dequeueConfiguredReusableCell(using: datePickerCellRegistration, for: indexPath, item: itemKind)
			case .timeToggle:
				return collectionView.dequeueConfiguredReusableCell(using: timeToggleCellRegistration, for: indexPath, item: itemKind)
			case .times:
				return collectionView.dequeueConfiguredReusableCell(using: timesCellRegistration, for: indexPath, item: itemKind)
			}
		}
	}

	override func updateDataSource() {
		self.snapshot = NSDiffableDataSourceSnapshot<SectionLayoutKind, ItemKind>()

		self.snapshot.appendSections([.date])
		self.snapshot.appendItems([.datedOption, .datePicker, .timeToggle, .undatedOption], toSection: .date)

		if self.viewing == nil {
			self.snapshot.appendSections([.times])
			self.snapshot.appendItems([.times], toSection: .times)
		}

		self.dataSource.apply(self.snapshot, animatingDifferences: false)
	}
}
