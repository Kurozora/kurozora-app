//
//  CastListCollectionViewController.swift
//  Kurozora
//
//  Created by Khoren Katklian on 01/10/2018.
//  Copyright © 2018 Kurozora. All rights reserved.
//

import KurozoraKit
import UIKit

/// The content kind a cast list belongs to.
enum CastKind: String {
	case show
	case literature
	case game
	case episode
}

/// A paginated list of cast entries for a show, literature, game, or episode.
class CastListCollectionViewController: ListCollectionViewController, SectionFetchable, TypedSegueHandling {
	// MARK: - Enums
	enum SegueIdentifiers: String, SegueIdentifier {
		case characterDetailsSegue
		case personDetailsSegue
	}

	/// The section identifier.
	enum SectionLayoutKind: Int, CaseIterable {
		case main = 0
	}

	/// An item displayed in the list.
	enum ItemKind: nonisolated Hashable {
		case castIdentity(_: CastIdentity)
	}

	// MARK: - Properties
	var literatureIdentity: LiteratureIdentity?
	var showIdentity: ShowIdentity?
	var gameIdentity: GameIdentity?
	var episodeIdentity: EpisodeIdentity?
	var castKind: CastKind = .show
	var castIdentities: [CastIdentity] = []

	/// The languages the cast is voiced in, original language first.
	private var castLanguages: [Language] = []

	/// The language the cast is shown in.
	private var selectedCastLanguage: Language?

	// MARK: - SectionFetchable
	var cache: [ItemKind: KurozoraItem] = [:]
	var isFetchingSection: Set<SectionLayoutKind> = []

	var dataSource: UICollectionViewDiffableDataSource<SectionLayoutKind, ItemKind>!
	var snapshot: NSDiffableDataSourceSnapshot<SectionLayoutKind, ItemKind>!

	override var emptyStateImage: UIImage? { UIImage(systemName: "person.crop.circle.badge.questionmark.fill") }
	override var emptyStateTitle: String { L10n.noItemsTitle(L10n.cast) }
	override var emptyStateDetail: String { L10n.noCastsYet(self.castKind.rawValue) }

	override var hasLoadedInitialData: Bool {
		!self.castIdentities.isEmpty
	}

	override func viewDidLoad() {
		super.viewDidLoad()

		self.title = L10n.cast

		#if !targetEnvironment(macCatalyst)
		self.refreshControl?.attributedTitle = NSAttributedString(string: L10n.pullToRefreshItems(L10n.cast.lowercased(with: Locale.current)))
		#endif

		Task { [weak self] in
			guard let self = self else { return }
			await self.fetchCastLanguages()
		}
	}

	override func fetchItems() async {
		guard !self.isRequestInProgress else { return }
		self.isRequestInProgress = true

		defer {
			self.endFetch()

			#if !targetEnvironment(macCatalyst)
			self.refreshControl?.attributedTitle = NSAttributedString(string: L10n.pullToRefreshItems(L10n.cast.lowercased(with: Locale.current)))
			#endif
		}

		#if !targetEnvironment(macCatalyst)
		self.refreshControl?.attributedTitle = NSAttributedString(string: L10n.refreshingItems(L10n.cast.lowercased(with: Locale.current)))
		#endif

		do {
			switch self.castKind {
			case .show:
				guard let showIdentity = self.showIdentity else { return }
				let response = try await KService.cast(for: showIdentity).language(self.selectedCastLanguage).cursor(self.nextPageCursor).limit(self.nextPageCursor != nil ? 100 : 25).response()

				if self.nextPageCursor == nil {
					self.castIdentities = []
				}

				self.nextPageCursor = response.nextCursor
				self.castIdentities.append(contentsOf: response.data)
				self.castIdentities.removeDuplicates()
			case .literature:
				guard let literatureIdentity = self.literatureIdentity else { return }
				let response = try await KService.cast(for: literatureIdentity).cursor(self.nextPageCursor).limit(self.nextPageCursor != nil ? 100 : 25).response()

				if self.nextPageCursor == nil {
					self.castIdentities = []
				}

				self.nextPageCursor = response.nextCursor
				self.castIdentities.append(contentsOf: response.data)
				self.castIdentities.removeDuplicates()
			case .game:
				guard let gameIdentity = self.gameIdentity else { return }
				let response = try await KService.cast(for: gameIdentity).language(self.selectedCastLanguage).cursor(self.nextPageCursor).limit(self.nextPageCursor != nil ? 100 : 25).response()

				if self.nextPageCursor == nil {
					self.castIdentities = []
				}

				self.nextPageCursor = response.nextCursor
				self.castIdentities.append(contentsOf: response.data)
				self.castIdentities.removeDuplicates()
			case .episode:
				guard let episodeIdentity = self.episodeIdentity else { return }
				let response = try await KService.cast(for: episodeIdentity).language(self.selectedCastLanguage).cursor(self.nextPageCursor).limit(self.nextPageCursor != nil ? 100 : 25).response()

				if self.nextPageCursor == nil {
					self.castIdentities = []
				}

				self.nextPageCursor = response.nextCursor
				self.castIdentities.append(contentsOf: response.data)
				self.castIdentities.removeDuplicates()
			}
		} catch {
			print(error.localizedDescription)
		}
	}

	/// Fetches the languages the cast is voiced in.
	private func fetchCastLanguages() async {
		do {
			let response: ResourceCollection<Language>

			switch self.castKind {
			case .show:
				guard let showIdentity = self.showIdentity else { return }
				response = try await KService.castLanguages(for: showIdentity).response()
			case .game:
				guard let gameIdentity = self.gameIdentity else { return }
				response = try await KService.castLanguages(for: gameIdentity).response()
			case .episode:
				guard let episodeIdentity = self.episodeIdentity else { return }
				response = try await KService.castLanguages(for: episodeIdentity).response()
			case .literature:
				return
			}

			self.castLanguages = response.data
			self.configureNavBarButtons()
		} catch {
			print(error.localizedDescription)
		}
	}

	/// Shows the language menu when the cast is voiced in more than one language.
	private func configureNavBarButtons() {
		guard self.castLanguages.count > 1 else {
			self.navigationItem.rightBarButtonItem = nil
			return
		}

		let shownLanguage = self.selectedCastLanguage ?? self.castLanguages.first
		let languageActions: [UIMenuElement] = self.castLanguages.map { language in
			UIAction(title: language.name, state: language == shownLanguage ? .on : .off) { [weak self] _ in
				self?.applyCastLanguageSelection(language)
			}
		}

		let languageMenu = UIMenu(title: "", options: .singleSelection, children: languageActions)
		self.navigationItem.rightBarButtonItem = UIBarButtonItem(title: shownLanguage?.name, menu: languageMenu)
	}

	/// Shows the cast voiced in the given language.
	///
	/// - Parameter language: The language to show the cast in.
	private func applyCastLanguageSelection(_ language: Language) {
		guard (self.selectedCastLanguage ?? self.castLanguages.first) != language else { return }

		self.selectedCastLanguage = language
		self.nextPageCursor = nil
		self.configureNavBarButtons()

		Task { [weak self] in
			guard let self = self else { return }
			await self.fetchItems()
		}
	}

	// MARK: - SectionFetchable
	func extractIdentity<Element>(from item: ItemKind) -> Element? where Element: KurozoraItem {
		switch item {
		case .castIdentity(let id): return id as? Element
		}
	}

	// MARK: - Segue
	override func makeDestination(for identifier: any SegueIdentifier) -> UIViewController? {
		guard let identifier = identifier as? SegueIdentifiers else { return nil }

		switch identifier {
		case .characterDetailsSegue: return CharacterDetailsCollectionViewController()
		case .personDetailsSegue: return PersonDetailsCollectionViewController()
		}
	}

	override func prepare(for identifier: any SegueIdentifier, destination: UIViewController, sender: Any?) {
		guard let identifier = identifier as? SegueIdentifiers else { return }

		switch identifier {
		case .characterDetailsSegue:
			guard let destination = destination as? CharacterDetailsCollectionViewController else { return }
			guard let character = sender as? Character else { return }
			destination.character = character
		case .personDetailsSegue:
			guard let destination = destination as? PersonDetailsCollectionViewController else { return }
			guard let person = sender as? Person else { return }
			destination.person = person
		}
	}
}

// MARK: - KCollectionViewDataSource
extension CastListCollectionViewController {
	override func configureDataSource() {
		let castCellRegistration = self.getCastCellRegistration()
		let characterCellRegistration = self.getCharacterCellRegistration()

		self.dataSource = UICollectionViewDiffableDataSource<SectionLayoutKind, ItemKind>(collectionView: collectionView) { [weak self] collectionView, indexPath, itemKind in
			guard let self = self else { return nil }

			switch self.castKind {
			case .show, .game, .episode:
				return collectionView.dequeueConfiguredReusableCell(using: castCellRegistration, for: indexPath, item: itemKind)
			case .literature:
				return collectionView.dequeueConfiguredReusableCell(using: characterCellRegistration, for: indexPath, item: itemKind)
			}
		}
	}

	override func updateDataSource() {
		self.snapshot = NSDiffableDataSourceSnapshot<SectionLayoutKind, ItemKind>()
		self.snapshot.appendSections([.main])

		let items: [ItemKind] = self.castIdentities.map { .castIdentity($0) }
		self.snapshot.appendItems(items, toSection: .main)

		self.dataSource.apply(self.snapshot)
	}

	private func getCastCellRegistration() -> UICollectionView.CellRegistration<CastCollectionViewCell, ItemKind> {
		return UICollectionView.CellRegistration<CastCollectionViewCell, ItemKind>(cellNib: CastCollectionViewCell.nib) { [weak self] cell, indexPath, itemKind in
			guard let self = self else { return }

			switch itemKind {
			case .castIdentity:
				let cast: Cast? = self.fetchModel(at: indexPath)

				if cast == nil, let section = self.snapshot.sectionIdentifier(containingItem: itemKind), !self.isFetchingSection.contains(section) {
					Task {
						await self.fetchSectionIfNeeded(ResourceCollection<Cast>.self, CastIdentity.self, for: itemKind)
					}
				}

				cell.delegate = self
				cell.configure(using: cast)
			}
		}
	}

	private func getCharacterCellRegistration() -> UICollectionView.CellRegistration<ProfileLockupCollectionViewCell, ItemKind> {
		return UICollectionView.CellRegistration<ProfileLockupCollectionViewCell, ItemKind>(cellNib: ProfileLockupCollectionViewCell.nib) { [weak self] cell, indexPath, itemKind in
			guard let self = self else { return }

			switch itemKind {
			case .castIdentity:
				let cast: Cast? = self.fetchModel(at: indexPath)

				if cast == nil, let section = self.snapshot.sectionIdentifier(containingItem: itemKind), !self.isFetchingSection.contains(section) {
					Task {
						await self.fetchSectionIfNeeded(ResourceCollection<Cast>.self, CastIdentity.self, for: itemKind)
					}
				}

				cell.configure(using: cast?.relationships.characters.data.first, role: cast?.attributes.role)
			}
		}
	}
}

// MARK: - KCollectionViewDelegateLayout
extension CastListCollectionViewController {
	override func columnCount(forSection section: Int, layout layoutEnvironment: NSCollectionLayoutEnvironment) -> Int {
		let width = layoutEnvironment.container.effectiveContentSize.width
		let columnCount: Int

		switch self.castKind {
		case .show, .game, .episode:
			columnCount = Int(width >= 414 ? (width / 384).rounded() : (width / 284).rounded())
		case .literature:
			columnCount = Int((width / 140.0).rounded())
		}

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
extension CastListCollectionViewController {
	override func collectionView(_ collectionView: UICollectionView, didSelectItemAt indexPath: IndexPath) {
		switch self.castKind {
		case .show, .game, .episode:
			break
		case .literature:
			guard
				let cast = self.cachedItem(at: indexPath) as? Cast,
				let character = cast.relationships.characters.data.first
			else { return }

			self.show(.characterDetailsSegue, sender: character)
		}
	}

	override func collectionView(_ collectionView: UICollectionView, willDisplay cell: UICollectionViewCell, forItemAt indexPath: IndexPath) {
		self.paginateIfNeeded(at: indexPath, totalItems: self.castIdentities.count)
	}

	override func collectionView(_ collectionView: UICollectionView, contextMenuConfigurationForItemAt indexPath: IndexPath, point: CGPoint) -> UIContextMenuConfiguration? {
		guard let cast = self.cachedItem(at: indexPath) as? Cast else { return nil }

		let collectionViewCell = collectionView.cellForItem(at: indexPath)
		return cast.contextMenuConfiguration(in: self, userInfo: ["indexPath": indexPath], sourceView: collectionViewCell?.contentView, barButtonItem: nil)
	}
}

// MARK: - CastCollectionViewCellDelegate
extension CastListCollectionViewController: CastCollectionViewCellDelegate {
	func castCollectionViewCell(_ cell: CastCollectionViewCell, didPressPersonButton button: UIButton) {
		guard let indexPath = collectionView.indexPath(for: cell) else { return }
		guard let cast = self.cachedItem(at: indexPath) as? Cast else { return }
		guard let person = cast.relationships.people?.data.first else { return }

		self.show(.personDetailsSegue, sender: person)
	}

	func castCollectionViewCell(_ cell: CastCollectionViewCell, didPressCharacterButton button: UIButton) {
		guard let indexPath = collectionView.indexPath(for: cell) else { return }
		guard let cast = self.cachedItem(at: indexPath) as? Cast else { return }
		guard let character = cast.relationships.characters.data.first else { return }

		self.show(.characterDetailsSegue, sender: character)
	}
}
