//
//  LibraryListCollectionViewController+KCollectionViewDataSource.swift
//  Kurozora
//
//  Created by Khoren Katklian on 16/01/2021.
//  Copyright © 2021 Kurozora. All rights reserved.
//

import KurozoraKit
import UIKit

extension LibraryListCollectionViewController {
	override func registerCells(for collectionView: UICollectionView) -> [UICollectionViewCell.Type] {
		[
			LibraryDetailedCollectionViewCell.self,
			LibraryCompactCollectionViewCell.self,
			LibraryListCollectionViewCell.self,
			LibraryTableCollectionViewCell.self
		]
	}

	override func configureDataSource() {
		self.collectionView.register(LibraryTableHeaderReusableView.self, forSupplementaryViewOfKind: UICollectionView.elementKindSectionHeader, withReuseIdentifier: LibraryTableHeaderReusableView.reuseID)

		self.dataSource = UICollectionViewDiffableDataSource<SectionLayoutKind, ItemKind>(collectionView: collectionView) { [weak self] (collectionView: UICollectionView, indexPath: IndexPath, item: ItemKind) -> UICollectionViewCell? in
			guard let self = self else { return nil }

			let effectiveStyle = self.effectiveCellStyleForCurrentEnvironment()

			if effectiveStyle == .table {
				return self.makeTableCell(for: item, at: indexPath, in: collectionView)
			}

			guard let libraryBaseCollectionViewCell = collectionView.dequeueReusableCell(withReuseIdentifier: effectiveStyle.identifierString, for: indexPath) as? LibraryBaseCollectionViewCell else {
				fatalError("Cannot dequeue reusable cell with identifier \(effectiveStyle.identifierString)")
			}

			guard let entry = self.projection(for: item, at: indexPath) else { return libraryBaseCollectionViewCell }

			if let compact = libraryBaseCollectionViewCell as? LibraryCompactCollectionViewCell {
				compact.configure(using: entry, showSelectionIcon: self.isEditing, titleVisibility: self.libraryCompactTitleVisibility)
			} else {
				libraryBaseCollectionViewCell.configure(using: entry, showSelectionIcon: self.isEditing)
			}

			return libraryBaseCollectionViewCell
		}

		let syncStatusRegistration = UICollectionView.SupplementaryRegistration<LibrarySyncStatusView>(elementKind: LibrarySyncStatusView.elementKind) { [weak self] syncStatusView, _, _ in
			guard let self = self else { return }
			syncStatusView.configure(stats: self.syncStatusStats, status: self.syncStatusText)
		}

		let statusHeaderRegistration = UICollectionView.SupplementaryRegistration<LibraryStatusHeaderReusableView>(elementKind: LibraryStatusHeaderReusableView.elementKind) { [weak self] statusHeader, _, indexPath in
			guard let self = self else { return }
			statusHeader.delegate = self
			self.configureStatusHeader(statusHeader, inSection: indexPath.section)
		}

		self.dataSource.supplementaryViewProvider = { [weak self] collectionView, kind, indexPath in
			guard let self = self else { return nil }

			switch kind {
			case LibrarySyncStatusView.elementKind:
				return collectionView.dequeueConfiguredReusableSupplementary(using: syncStatusRegistration, for: indexPath)
			case LibraryStatusHeaderReusableView.elementKind:
				return collectionView.dequeueConfiguredReusableSupplementary(using: statusHeaderRegistration, for: indexPath)
			case UICollectionView.elementKindSectionHeader:
				let header = collectionView.dequeueReusableSupplementaryView(
					ofKind: kind,
					withReuseIdentifier: LibraryTableHeaderReusableView.reuseID,
					for: indexPath
				) as? LibraryTableHeaderReusableView

				header?.delegate = self
				header?.configure(columns: self.visibleColumnsWithWidths())

				return header
			default:
				return nil
			}
		}
	}

	// MARK: - Helpers
	/// Returns the cell style that drives rendering for the current trait collection.
	///
	/// Falls back from ``LibraryCellStyle/table`` to ``LibraryCellStyle/list`` only when
	/// the horizontal size class is compact.
	///
	/// - Returns: The effective cell style for the current environment.
	func effectiveCellStyleForCurrentEnvironment() -> LibraryCellStyle {
		guard self.libraryCellStyle == .table else {
			return self.libraryCellStyle
		}

		if self.viewMode == .list || self.traitCollection.horizontalSizeClass == .compact {
			return .list
		}

		return .table
	}

	/// Returns the `(column, width)` pairs to render in the table layout for the current library kind.
	///
	/// - Returns: The visible columns paired with their resolved widths, in left-to-right order.
	func visibleColumnsWithWidths() -> [(column: LibraryColumn, width: CGFloat)] {
		let ownerOnlyColumns: Set<LibraryColumn> = self.isViewingOtherUser ? [.reminder, .visibility] : []

		return self.libraryColumnPreferences.visibleColumns(for: self.libraryKind)
			.filter { !ownerOnlyColumns.contains($0) }
			.map { column in
				(column: column, width: self.libraryColumnPreferences.width(for: column))
			}
	}

	/// Returns the library entry projection at the given index path.
	///
	/// - Parameter indexPath: The index path of the item.
	///
	/// - Returns: The projection of the item.
	func projection(at indexPath: IndexPath) -> LibraryEntryProjection? {
		guard let item = self.dataSource.itemIdentifier(for: indexPath) else { return nil }
		return self.projection(for: item, at: indexPath)
	}

	/// Returns the library entry projection of the given item.
	///
	/// - Parameters:
	///    - item: The item to project.
	///    - indexPath: The index path of the item.
	///
	/// - Returns: The projection of the item.
	func projection(for item: ItemKind, at indexPath: IndexPath) -> LibraryEntryProjection? {
		switch item {
		case .entry(let trackableID):
			if let entry = self.entrySections[safe: indexPath.section]?.entries[safe: indexPath.item], entry.trackableID == trackableID {
				return entry
			}

			return self.librarySnapshot?.entry(forTrackableID: trackableID)
		}
	}

	private func makeTableCell(for item: ItemKind, at indexPath: IndexPath, in collectionView: UICollectionView) -> UICollectionViewCell {
		guard let cell = collectionView.dequeueReusableCell(withReuseIdentifier: LibraryTableCollectionViewCell.reuseID, for: indexPath) as? LibraryTableCollectionViewCell else {
			fatalError("Cannot dequeue reusable cell with identifier \(LibraryTableCollectionViewCell.reuseID)")
		}

		guard let entry = self.projection(for: item, at: indexPath) else { return cell }

		let totalItems = collectionView.numberOfItems(inSection: indexPath.section)
		let isLastRow = indexPath.item == totalItems - 1

		cell.configure(
			using: entry,
			kind: self.libraryKind,
			columns: self.visibleColumnsWithWidths(),
			showPoster: self.libraryColumnPreferences.showPoster,
			showSelectionIcon: self.isEditing,
			isLastRow: isLastRow,
			delegate: self.isViewingOtherUser ? nil : self
		)

		return cell
	}
}
