//
//  StaffListCollectionViewController.swift
//  Kurozora
//
//  Created by Khoren Katklian on 06/12/2026.
//  Copyright © 2026 Kurozora. All rights reserved.
//

import KurozoraKit
import UIKit

/// The content kind a staff list belongs to.
enum StaffKind: String {
	case show
	case literature
	case game
	case episode
}

/// A paginated list of staff members for a show, literature, game, or episode.
class StaffListCollectionViewController: ListCollectionViewController, TypedSegueHandling {
	// MARK: - Enums
	enum SegueIdentifiers: String, SegueIdentifier {
		case personDetailsSegue
	}

	/// The section identifier.
	enum SectionLayoutKind: Int, CaseIterable {
		case main = 0
	}

	/// An item displayed in the list.
	enum ItemKind: nonisolated Hashable {
		case staff(_: Staff)
	}

	// MARK: - Properties
	var showIdentity: ShowIdentity?
	var literatureIdentity: LiteratureIdentity?
	var gameIdentity: GameIdentity?
	var episodeIdentity: EpisodeIdentity?
	var staffKind: StaffKind = .show
	var staff: [Staff] = []

	var dataSource: UICollectionViewDiffableDataSource<SectionLayoutKind, ItemKind>!
	var snapshot: NSDiffableDataSourceSnapshot<SectionLayoutKind, ItemKind>!

	override var emptyStateImage: UIImage? { UIImage(systemName: "person.crop.circle.badge.questionmark.fill") }
	override var emptyStateTitle: String { L10n.noItemsTitle(L10n.staff) }
	override var emptyStateDetail: String { L10n.noStaffYet(self.staffKind.rawValue) }

	override var hasLoadedInitialData: Bool {
		!self.staff.isEmpty
	}

	override func viewDidLoad() {
		super.viewDidLoad()

		self.title = L10n.staff

		#if !targetEnvironment(macCatalyst)
		self.refreshControl?.attributedTitle = NSAttributedString(string: L10n.pullToRefreshItems(L10n.staff.lowercased(with: Locale.current)))
		#endif
	}

	override func fetchItems() async {
		guard !self.isRequestInProgress else { return }
		self.isRequestInProgress = true

		defer {
			self.endFetch()

			#if !targetEnvironment(macCatalyst)
			self.refreshControl?.attributedTitle = NSAttributedString(string: L10n.pullToRefreshItems(L10n.staff.lowercased(with: Locale.current)))
			#endif
		}

		#if !targetEnvironment(macCatalyst)
		self.refreshControl?.attributedTitle = NSAttributedString(string: L10n.refreshingItems(L10n.staff.lowercased(with: Locale.current)))
		#endif

		let limit = self.nextPageCursor != nil ? 100 : 25

		do {
			let response: ResourceCollection<Staff>

			switch self.staffKind {
			case .show:
				guard let showIdentity = self.showIdentity else { return }
				response = try await KService.staff(for: showIdentity).cursor(self.nextPageCursor).limit(limit).response()
			case .literature:
				guard let literatureIdentity = self.literatureIdentity else { return }
				response = try await KService.staff(for: literatureIdentity).cursor(self.nextPageCursor).limit(limit).response()
			case .game:
				guard let gameIdentity = self.gameIdentity else { return }
				response = try await KService.staff(for: gameIdentity).cursor(self.nextPageCursor).limit(limit).response()
			case .episode:
				guard let episodeIdentity = self.episodeIdentity else { return }
				response = try await KService.staff(for: episodeIdentity).cursor(self.nextPageCursor).limit(limit).response()
			}

			if self.nextPageCursor == nil {
				self.staff = []
			}

			self.nextPageCursor = response.nextCursor
			self.staff.append(contentsOf: response.data)
			self.staff.removeDuplicates()
		} catch {
			print(error.localizedDescription)
		}
	}

	// MARK: - Segue
	override func makeDestination(for identifier: any SegueIdentifier) -> UIViewController? {
		guard let identifier = identifier as? SegueIdentifiers else { return nil }

		switch identifier {
		case .personDetailsSegue: return PersonDetailsCollectionViewController()
		}
	}

	override func prepare(for identifier: any SegueIdentifier, destination: UIViewController, sender: Any?) {
		guard let identifier = identifier as? SegueIdentifiers else { return }

		switch identifier {
		case .personDetailsSegue:
			guard let destination = destination as? PersonDetailsCollectionViewController else { return }
			guard let person = sender as? Person else { return }
			destination.person = person
		}
	}
}

// MARK: - KCollectionViewDataSource
extension StaffListCollectionViewController {
	override func configureDataSource() {
		let staffCellRegistration = self.getStaffCellRegistration()

		self.dataSource = UICollectionViewDiffableDataSource<SectionLayoutKind, ItemKind>(collectionView: collectionView) { collectionView, indexPath, itemKind in
			return collectionView.dequeueConfiguredReusableCell(using: staffCellRegistration, for: indexPath, item: itemKind)
		}
	}

	override func updateDataSource() {
		self.snapshot = NSDiffableDataSourceSnapshot<SectionLayoutKind, ItemKind>()
		self.snapshot.appendSections([.main])

		let items: [ItemKind] = self.staff.map { .staff($0) }
		self.snapshot.appendItems(items, toSection: .main)

		self.dataSource.apply(self.snapshot)
	}

	private func getStaffCellRegistration() -> UICollectionView.CellRegistration<ProfileLockupCollectionViewCell, ItemKind> {
		return UICollectionView.CellRegistration<ProfileLockupCollectionViewCell, ItemKind>(cellNib: ProfileLockupCollectionViewCell.nib) { cell, _, itemKind in
			switch itemKind {
			case .staff(let staff):
				cell.configure(using: staff.relationships.person.data.first, role: staff.attributes.role)
			}
		}
	}
}

// MARK: - KCollectionViewDelegateLayout
extension StaffListCollectionViewController {
	override func columnCount(forSection section: Int, layout layoutEnvironment: NSCollectionLayoutEnvironment) -> Int {
		let width = layoutEnvironment.container.effectiveContentSize.width
		let columnCount = Int((width / 140.0).rounded())

		return columnCount > 0 ? columnCount : 1
	}

	override func createLayout() -> UICollectionViewLayout? {
		return UICollectionViewCompositionalLayout { [weak self] section, layoutEnvironment in
			guard let self = self else { return nil }
			let columns = self.columnCount(forSection: section, layout: layoutEnvironment)

			return Layouts.castSection(section, columns: columns, layoutEnvironment: layoutEnvironment, isHorizontal: false)
		}
	}
}

// MARK: - UICollectionViewDelegate
extension StaffListCollectionViewController {
	override func collectionView(_ collectionView: UICollectionView, didSelectItemAt indexPath: IndexPath) {
		guard let person = self.staff[safe: indexPath.item]?.relationships.person.data.first else { return }

		self.show(.personDetailsSegue, sender: person)
	}

	override func collectionView(_ collectionView: UICollectionView, willDisplay cell: UICollectionViewCell, forItemAt indexPath: IndexPath) {
		self.paginateIfNeeded(at: indexPath, totalItems: self.staff.count)
	}

	override func collectionView(_ collectionView: UICollectionView, contextMenuConfigurationForItemAt indexPath: IndexPath, point: CGPoint) -> UIContextMenuConfiguration? {
		guard let person = self.staff[safe: indexPath.item]?.relationships.person.data.first else { return nil }

		let collectionViewCell = collectionView.cellForItem(at: indexPath)
		return person.contextMenuConfiguration(in: self, userInfo: ["indexPath": indexPath], sourceView: collectionViewCell?.contentView, barButtonItem: nil)
	}
}
