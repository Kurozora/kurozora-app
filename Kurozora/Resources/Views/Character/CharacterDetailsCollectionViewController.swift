//
//  CharacterDetailsCollectionViewController.swift
//  Kurozora
//
//  Created by Khoren Katklian on 15/08/2020.
//  Copyright © 2020 Kurozora. All rights reserved.
//

import KurozoraKit
import UIKit

class CharacterDetailsCollectionViewController: DetailsCollectionViewController, SectionFetchable, TypedSegueHandling {
	// MARK: - Enums
	enum SegueIdentifiers: String, SegueIdentifier {
		case reviewsListSegue
		case showsListSegue
		case showDetailsSegue
		case episodesListSegue
		case episodeDetailsSegue
		case literaturesListSegue
		case literatureDetailsSegue
		case gamesListSegue
		case gameDetailsSegue
		case peopleListSegue
		case personDetailsSegue
		case reviewDetailsSegue
	}

	// MARK: - Properties
	var characterIdentity: CharacterIdentity?

	/// The authenticated user's library state for the character.
	var libraryAttributes: LibraryAttributes?

	/// The entity tag of the last applied favorites overlay.
	var favoritesOverlayETag: String?

	/// The entity tag of the last applied reviews overlay.
	var reviewsOverlayETag: String?

	var character: Character! {
		didSet {
			self.title = self.character.attributes.name
			if #available(iOS 26.0, macOS 26.0, tvOS 26.0, visionOS 26.0, watchOS 26.0, *) {
				self.navigationItem.largeTitle = ""
			}
			self.navigationTitleLabel.text = self.character.attributes.name
			self.characterIdentity = CharacterIdentity(id: self.character.id)
			self.configureNavBarButtons()

			self._prefersActivityIndicatorHidden = true
			#if targetEnvironment(macCatalyst)
			self.touchBar = nil
			#endif

			#if DEBUG
			#if !targetEnvironment(macCatalyst)
			self.refreshControl?.endRefreshing()
			#endif
			#endif
		}
	}

	var personIdentities: [PersonIdentity] = []
	var showIdentities: [ShowIdentity] = []

	/// The episodes the character appears in.
	var episodeIdentities: [EpisodeIdentity] = []
	var literatureIdentities: [LiteratureIdentity] = []
	var gameIdentities: [GameIdentity] = []

	var cache: [ItemKind: KurozoraItem] = [:]
	var isFetchingSection: Set<SectionLayoutKind> = []

	/// Observes local library mutations to refresh visible cells.
	private var libraryObserver: LocalLibraryEntryObserver?

	var dataSource: UICollectionViewDiffableDataSource<SectionLayoutKind, ItemKind>!
	var snapshot: NSDiffableDataSourceSnapshot<SectionLayoutKind, ItemKind>!

	// MARK: - Overridden Properties
	override var emptyStateImage: UIImage? { UIImage(systemName: "person.crop.circle.badge.questionmark.fill") }
	override var emptyStateDetail: String { L10n.noDetailsYet(L10n.character.lowercased(with: .current)) }

	override var reviewDetailsSegueIdentifier: (any SegueIdentifier)? { SegueIdentifiers.reviewDetailsSegue }

	override var mediaItems: [MediaItem] {
		guard let character = self.character,
		      let profileURL = URL(string: character.attributes.profile?.url ?? "") else { return [] }
		return [MediaItem(
			url: profileURL,
			type: .image,
			title: character.attributes.name,
			description: nil,
			author: nil,
			provider: nil,
			embedHTML: nil,
			extraInfo: nil
		)]
	}

	// MARK: - Initializers
	func callAsFunction(with characterID: KurozoraItemID) -> CharacterDetailsCollectionViewController {
		let characterDetailsCollectionViewController = CharacterDetailsCollectionViewController()
		characterDetailsCollectionViewController.characterIdentity = CharacterIdentity(id: characterID)
		return characterDetailsCollectionViewController
	}

	func callAsFunction(with character: Character) -> CharacterDetailsCollectionViewController {
		let characterDetailsCollectionViewController = CharacterDetailsCollectionViewController()
		characterDetailsCollectionViewController.character = character
		return characterDetailsCollectionViewController
	}

	// MARK: - View Lifecycle
	override func viewDidLoad() {
		super.viewDidLoad()

		self.configureDataSource()
		self.configureNavigationItems()
		self.observeLibraryChanges()

		NotificationCenter.default.addObserver(self, selector: #selector(self.handleEpisodeWatchStatusDidUpdate(_:)), name: .KEpisodeWatchStatusDidUpdate, object: nil)

		Task { [weak self] in
			guard let self = self else { return }
			await self.fetchDetails()
		}
	}

	/// Redraws the episode the notification names.
	///
	/// - Parameter notification: The notification carrying the episode identifier.
	@objc func handleEpisodeWatchStatusDidUpdate(_ notification: NSNotification) {
		Task { @MainActor [weak self] in
			guard
				let self = self,
				let episodeID = notification.userInfo?["episodeID"] as? String
			else { return }

			self.reconfigureEpisodeItems(forEpisodeID: episodeID)
		}
	}

	// MARK: - Functions
	override func layoutContainerWidthDidChange() {
		self.remeasureCellHeightsNearViewport()
	}

	override func collectionViewWillLayout() {
		self.measureStaleCellHeightsNearViewport()
	}

	override func cellHeightEnvironmentDidChange() {
		self.remeasureAllCellHeights()
	}

	#if DEBUG
	override func measuredItemWidth(forSectionAt section: Int) -> CGFloat? {
		guard let sectionIdentifier = self.snapshot?.sectionIdentifiers[safe: section] else { return nil }

		return self.measuredItemWidth(forSection: sectionIdentifier)
	}
	#endif

	/// Subscribes to local library mutations affecting the visible cells.
	private func observeLibraryChanges() {
		guard let slug = User.current?.attributes.slug else { return }
		self.libraryObserver = LocalLibraryEntryObserver(
			matching: LocalLibraryEntryObserver.matches(userSlug: slug),
			onChange: { [weak self] entry in
				self?.applyLibraryEntryChange(forTrackableID: entry.trackableID, kind: entry.kind)
			},
			onRemove: { [weak self] removed in
				self?.applyLibraryEntryChange(forTrackableID: removed.trackableID, kind: removed.kind)
			}
		)
	}

	/// Updates every cached show, literature and game whose identity matches the given trackable identity.
	///
	/// - Parameters:
	///    - trackableID: The trackable identity of the mutated entry.
	///    - kind: The library kind of the mutated entry.
	private func applyLibraryEntryChange(forTrackableID trackableID: String, kind: LibraryKind) {
		self.reconfigureItems { item in
			guard self.cache[item] != nil else { return false }

			switch (item, kind) {
			case (.showIdentity(let identity), .shows):
				return identity.id.rawValue == trackableID
			case (.literatureIdentity(let identity), .literatures):
				return identity.id.rawValue == trackableID
			case (.gameIdentity(let identity), .games):
				return identity.id.rawValue == trackableID
			default:
				return false
			}
		}
	}

	override func fetchDetails() async {
		guard let characterIdentity = self.characterIdentity else { return }

		let reviewIdentityRequest = KService.reviews(for: characterIdentity).cursor(nil).limit(10)
		let personIdentityRequest = KService.people(for: characterIdentity).limit(10)
		let showIdentityRequest = KService.shows(for: characterIdentity).limit(10)
		let episodeIdentityRequest = KService.episodes(for: characterIdentity).limit(10)
		let literatureIdentityRequest = KService.literatures(for: characterIdentity).limit(10)
		let gameIdentityRequest = KService.games(for: characterIdentity).limit(10)

		async let reviewIdentityResponse = reviewIdentityRequest.response()
		async let personIdentityResponse = personIdentityRequest.response()
		async let showIdentityResponse = showIdentityRequest.response()
		async let episodeIdentityResponse = episodeIdentityRequest.response()
		async let literatureIdentityResponse = literatureIdentityRequest.response()
		async let gameIdentityResponse = gameIdentityRequest.response()

		if self.character == nil {
			do {
				let characterResponse = try await KService.detail(characterIdentity).response()
				self.character = characterResponse.data.first
			} catch {
				print("-----", error.localizedDescription)
			}
		}

		guard self.character != nil else { return }

		await self.fetchUserOverlays()

		do {
			self.reviews = try await reviewIdentityResponse.data
			self.updateDataSource()
		} catch {
			print(error.localizedDescription)
		}

		do {
			self.personIdentities = try await personIdentityResponse.data
			self.updateDataSource()
		} catch {
			print("-----", error.localizedDescription)
		}

		do {
			self.showIdentities = try await showIdentityResponse.data
			self.updateDataSource()
		} catch {
			print("-----", error.localizedDescription)
		}

		do {
			self.episodeIdentities = try await episodeIdentityResponse.data
			self.updateDataSource()
		} catch {
			print("-----", error.localizedDescription)
		}

		do {
			self.literatureIdentities = try await literatureIdentityResponse.data
			self.updateDataSource()
		} catch {
			print("-----", error.localizedDescription)
		}

		do {
			self.gameIdentities = try await gameIdentityResponse.data
			self.updateDataSource()
		} catch {
			print("-----", error.localizedDescription)
		}
	}

	/// Fetches the auth user's favorite and review overlays for the current character.
	private func fetchUserOverlays() async {
		guard
			let characterID = self.character?.id,
			let userID = User.current?.id
		else { return }
		let userIdentity = UserIdentity(id: userID)

		do {
			let overlayResult = try await KService
				.favoritesOverlay(forUser: userIdentity, kind: .characters, itemIDs: [characterID])
				.response(ifNoneMatch: self.favoritesOverlayETag)

			if case .modified(let response, let etag) = overlayResult {
				var libraryAttributes = self.libraryAttributes ?? LibraryAttributes()
				libraryAttributes.isFavorited = !response.data.isEmpty
				self.libraryAttributes = libraryAttributes
				self.favoritesOverlayETag = etag
			}
		} catch {
			print("favoritesOverlay fetch failed: \(error.localizedDescription)")
		}

		do {
			let overlayResult = try await KService
				.reviewsOverlay(forUser: userIdentity, kind: .characters, itemIDs: [characterID])
				.response(ifNoneMatch: self.reviewsOverlayETag)

			if case .modified(let response, let etag) = overlayResult {
				let reviewEntry = response.data.first?.attributes
				var libraryAttributes = self.libraryAttributes ?? LibraryAttributes()
				libraryAttributes.rating = reviewEntry?.score
				libraryAttributes.review = reviewEntry?.description
				libraryAttributes.note = try? await KService
					.notesOverlay(forUser: userIdentity, kind: .characters, itemIDs: [characterID])
					.response().data.first?.attributes.body
				libraryAttributes.isSpoiler = reviewEntry?.isSpoiler
				libraryAttributes.recommendation = reviewEntry?.recommendation
				self.libraryAttributes = libraryAttributes
				self.reviewsOverlayETag = etag
			}
		} catch {
			print("reviewsOverlay fetch failed: \(error.localizedDescription)")
		}

		await MainActor.run { [weak self] in
			self?.updateDataSource()
		}
	}

	override func makeMoreMenu() -> UIMenu? {
		return self.character?.makeContextMenu(in: self, userInfo: [:], sourceView: nil, barButtonItem: self.moreBarButtonItem)
	}

	override func rateItem(using rating: Double, description: String?) async throws(APIError) -> Double? {
		guard let character = self.character else { return nil }
		return try await character.rate(using: rating, description: description)
	}

	override func writeAReviewContext() -> ReviewEditorContext? {
		guard let character = self.character else { return nil }
		return ReviewEditorContext(kind: .character(character), rating: self.libraryAttributes?.rating, review: self.libraryAttributes?.review, note: self.libraryAttributes?.note, isSpoiler: self.libraryAttributes?.isSpoiler ?? false, recommendation: self.libraryAttributes?.recommendation)
	}

	override func libraryStatusTarget(at indexPath: IndexPath, kind: LibraryKind) -> (any Libraryable)? {
		return self.cachedItem(at: indexPath) as? any Libraryable
	}

	override func reminderTarget(at indexPath: IndexPath) -> Show? {
		return self.cachedItem(at: indexPath) as? Show
	}

	override func didDeleteReview() {
		self.libraryAttributes?.rating = nil
		self.libraryAttributes?.review = nil
	}

	override func applyReviewRow(_ review: Review?, for reviewID: KurozoraItemID) {
		guard self.snapshot != nil else { return }

		let staleItem = self.snapshot.itemIdentifiers.first { item in
			switch item {
			case .review(let candidate):
				return candidate.id == reviewID
			default:
				return false
			}
		}

		guard let staleItem = staleItem else { return }

		if let review = review {
			if let index = self.reviews.firstIndex(where: { $0.id == reviewID }) {
				self.reviews[index] = review
			}

			self.snapshot.reconfigureItems([staleItem])
		} else {
			self.reviews.removeAll { $0.id == reviewID }

			let section = self.snapshot.sectionIdentifier(containingItem: staleItem)
			self.snapshot.deleteItems([staleItem])

			// An emptied section leaves with its row.
			if let section = section, self.snapshot.numberOfItems(inSection: section) == 0 {
				self.snapshot.deleteSections([section])
			}
		}

		if self.snapshot.indexOfSection(.reviews) != nil {
			self.setMeasuredItems(self.snapshot.itemIdentifiers(inSection: .reviews), for: .reviews)
		} else {
			self.removeMeasuredSections(notIn: self.snapshot.sectionIdentifiers)
		}

		if review != nil {
			self.measureCellHeights(of: [staleItem])
		}

		self.dataSource.apply(self.snapshot, animatingDifferences: review == nil)
	}

	// MARK: - Segue
	override func makeDestination(for identifier: any SegueIdentifier) -> UIViewController? {
		guard let identifier = identifier as? SegueIdentifiers else { return nil }

		switch identifier {
		case .reviewsListSegue: return ReviewsListCollectionViewController()
		case .showsListSegue: return ShowsListCollectionViewController()
		case .literaturesListSegue: return LiteraturesListCollectionViewController()
		case .gamesListSegue: return GamesListCollectionViewController()
		case .showDetailsSegue: return ShowDetailsCollectionViewController()
		case .episodesListSegue: return EpisodesListCollectionViewController()
		case .episodeDetailsSegue: return EpisodeDetailsCollectionViewController()
		case .literatureDetailsSegue: return LiteratureDetailsCollectionViewController()
		case .gameDetailsSegue: return GameDetailsCollectionViewController()
		case .peopleListSegue: return PeopleListCollectionViewController()
		case .personDetailsSegue: return PersonDetailsCollectionViewController()
		case .reviewDetailsSegue: return KNavigationController(rootViewController: ReviewDetailsCollectionViewController())
		}
	}

	override func prepare(for identifier: any SegueIdentifier, destination: UIViewController, sender: Any?) {
		guard let identifier = identifier as? SegueIdentifiers else { return }

		switch identifier {
		case .reviewsListSegue:
			guard let reviewsCollectionViewController = destination as? ReviewsListCollectionViewController else { return }
			reviewsCollectionViewController.listType = .character(self.character)
			reviewsCollectionViewController.givenRating = self.libraryAttributes?.rating
			reviewsCollectionViewController.givenReview = self.libraryAttributes?.review
			reviewsCollectionViewController.givenNote = self.libraryAttributes?.note
			reviewsCollectionViewController.givenIsSpoiler = self.libraryAttributes?.isSpoiler ?? false
			reviewsCollectionViewController.givenRecommendation = self.libraryAttributes?.recommendation
		case .showsListSegue:
			guard let showsListCollectionViewController = destination as? ShowsListCollectionViewController else { return }
			showsListCollectionViewController.characterIdentity = self.characterIdentity
			showsListCollectionViewController.showsListFetchType = .character
		case .showDetailsSegue:
			guard let showDetailsCollectionViewController = destination as? ShowDetailsCollectionViewController else { return }

			if let show = sender as? Show {
				showDetailsCollectionViewController.show = show
			} else if let showIdentity = sender as? ShowIdentity {
				showDetailsCollectionViewController.showIdentity = showIdentity
			}
		case .episodesListSegue:
			guard let episodesListCollectionViewController = destination as? EpisodesListCollectionViewController else { return }

			if let seasonIdentity = sender as? SeasonIdentity {
				episodesListCollectionViewController.seasonIdentity = seasonIdentity
				episodesListCollectionViewController.episodesListFetchType = .season
			} else {
				episodesListCollectionViewController.characterIdentity = self.characterIdentity
				episodesListCollectionViewController.episodesListFetchType = .character
			}
		case .episodeDetailsSegue:
			guard let episodeDetailsCollectionViewController = destination as? EpisodeDetailsCollectionViewController else { return }
			guard let episode = sender as? Episode else { return }
			episodeDetailsCollectionViewController.episode = episode
		case .literaturesListSegue:
			guard let literaturesListCollectionViewController = destination as? LiteraturesListCollectionViewController else { return }
			literaturesListCollectionViewController.characterIdentity = self.characterIdentity
			literaturesListCollectionViewController.literaturesListFetchType = .character
		case .literatureDetailsSegue:
			guard let literatureDetailCollectionViewController = destination as? LiteratureDetailsCollectionViewController else { return }
			guard let literature = sender as? Literature else { return }
			literatureDetailCollectionViewController.literature = literature
		case .gamesListSegue:
			guard let gamesListCollectionViewController = destination as? GamesListCollectionViewController else { return }
			gamesListCollectionViewController.characterIdentity = self.characterIdentity
			gamesListCollectionViewController.gamesListFetchType = .character
		case .gameDetailsSegue:
			guard let gameDetailCollectionViewController = destination as? GameDetailsCollectionViewController else { return }
			guard let game = sender as? Game else { return }
			gameDetailCollectionViewController.game = game
		case .peopleListSegue:
			guard let peopleListCollectionViewController = destination as? PeopleListCollectionViewController else { return }
			peopleListCollectionViewController.characterIdentity = self.characterIdentity
			peopleListCollectionViewController.peopleListFetchType = .character
		case .personDetailsSegue:
			guard let personDetailsCollectionViewController = destination as? PersonDetailsCollectionViewController else { return }
			guard let person = sender as? Person else { return }
			personDetailsCollectionViewController.person = person
		case .reviewDetailsSegue:
			guard
				let navigationController = destination as? KNavigationController,
				let reviewDetailsCollectionViewController = navigationController.viewControllers.first as? ReviewDetailsCollectionViewController,
				let review = sender as? Review
			else { return }
			navigationController.modalPresentationStyle = .formSheet
			reviewDetailsCollectionViewController.review = review
		}
	}
}

// MARK: - Measurement
extension CharacterDetailsCollectionViewController {
	func measuredItemWidth(for section: SectionLayoutKind, containerWidth: CGFloat) -> CGFloat? {
		switch section {
		case .reviews, .people, .shows, .episodes, .literatures, .games:
			let columns = self.columnCount(forSection: section, width: containerWidth)

			return Layouts.itemWidth(columns: columns, containerWidth: containerWidth, isHorizontal: true)
		default:
			return nil
		}
	}

	func measurableItem(for itemKind: ItemKind, in _: SectionLayoutKind) -> CellHeightMeasurer.Item? {
		switch itemKind {
		case .review(let review):
			return ReviewCollectionViewCell.measurableItem(for: self.reviews.first { $0.id == review.id } ?? review)
		case .personIdentity:
			return self.personMeasurableItem(for: itemKind)
		case .showIdentity:
			return self.showMeasurableItem(for: itemKind)
		case .episodeIdentity:
			return self.episodeMeasurableItem(for: itemKind)
		case .literatureIdentity:
			return self.literatureMeasurableItem(for: itemKind)
		case .gameIdentity:
			return self.gameMeasurableItem(for: itemKind)
		default:
			return nil
		}
	}

	/// Returns the item that measures the given item's person cell.
	///
	/// - Parameter itemKind: The item whose cell is measured.
	///
	/// - Returns: The item that measures the cell.
	private func personMeasurableItem(for itemKind: ItemKind) -> CellHeightMeasurer.Item {
		let person: Person? = self.fetchModel(for: itemKind)

		guard let person = person else {
			return CellHeightMeasurer.Item(cellType: ProfileLockupCollectionViewCell.self, isSkeleton: true) { cell in
				cell.configure(using: nil as Person?)
			}
		}

		return ProfileLockupCollectionViewCell.measurableItem(for: person)
	}

	/// Returns the item that measures the given item's show cell.
	///
	/// - Parameter itemKind: The item whose cell is measured.
	///
	/// - Returns: The item that measures the cell.
	private func showMeasurableItem(for itemKind: ItemKind) -> CellHeightMeasurer.Item {
		let show: Show? = self.fetchModel(for: itemKind)

		guard let show = show else {
			return CellHeightMeasurer.Item(cellType: SmallLockupCollectionViewCell.self, isSkeleton: true) { cell in
				cell.configure(using: nil as Show?)
			}
		}

		return SmallLockupCollectionViewCell.measurableItem(for: show)
	}

	/// Returns the item that measures the given item's episode cell.
	///
	/// - Parameter itemKind: The item whose cell is measured.
	///
	/// - Returns: The item that measures the cell.
	private func episodeMeasurableItem(for itemKind: ItemKind) -> CellHeightMeasurer.Item {
		let episode: Episode? = self.fetchModel(for: itemKind)

		guard let episode = episode else {
			return CellHeightMeasurer.Item(cellType: EpisodeLockupCollectionViewCell.self, isSkeleton: true) { cell in
				cell.configure(using: nil as Episode?)
			}
		}

		return EpisodeLockupCollectionViewCell.measurableItem(for: episode)
	}

	/// Returns the item that measures the given item's literature cell.
	///
	/// - Parameter itemKind: The item whose cell is measured.
	///
	/// - Returns: The item that measures the cell.
	private func literatureMeasurableItem(for itemKind: ItemKind) -> CellHeightMeasurer.Item {
		let literature: Literature? = self.fetchModel(for: itemKind)

		guard let literature = literature else {
			return CellHeightMeasurer.Item(cellType: SmallLockupCollectionViewCell.self, isSkeleton: true) { cell in
				cell.configure(using: nil as Literature?)
			}
		}

		return SmallLockupCollectionViewCell.measurableItem(for: literature)
	}

	/// Returns the item that measures the given item's game cell.
	///
	/// - Parameter itemKind: The item whose cell is measured.
	///
	/// - Returns: The item that measures the cell.
	private func gameMeasurableItem(for itemKind: ItemKind) -> CellHeightMeasurer.Item {
		let game: Game? = self.fetchModel(for: itemKind)

		guard let game = game else {
			return CellHeightMeasurer.Item(cellType: GameLockupCollectionViewCell.self, isSkeleton: true) { cell in
				cell.configure(using: nil as Game?)
			}
		}

		return GameLockupCollectionViewCell.measurableItem(for: game)
	}
}

// MARK: - UICollectionViewDataSource
extension CharacterDetailsCollectionViewController {
	override func collectionView(_ collectionView: UICollectionView, viewForSupplementaryElementOfKind kind: String, at indexPath: IndexPath) -> UICollectionReusableView {
		let characterDetailSection = self.snapshot.sectionIdentifiers[indexPath.section]
		let titleHeaderCollectionReusableView = collectionView.dequeueReusableSupplementaryView(ofKind: kind, withClass: TitleHeaderCollectionReusableView.self, for: indexPath)
		titleHeaderCollectionReusableView.delegate = self
		titleHeaderCollectionReusableView.configure(withTitle: characterDetailSection.stringValue, showsSeeAllButton: characterDetailSection.segueIdentifier != nil)
		return titleHeaderCollectionReusableView
	}
}

// MARK: - TitleHeaderCollectionReusableViewDelegate
extension CharacterDetailsCollectionViewController: TitleHeaderCollectionReusableViewDelegate {
	func titleHeaderCollectionReusableView(_ reusableView: TitleHeaderCollectionReusableView, didPress button: UIButton) {
		guard
			let indexPath = self.collectionView.indexPath(forSupplementaryView: reusableView),
			let characterDetailSection = self.dataSource.sectionIdentifier(for: indexPath.section),
			let segueID = characterDetailSection.segueIdentifier
		else { return }

		self.show(segueID, sender: characterDetailSection)
	}
}

// MARK: - TextViewCollectionViewCellDelegate
extension CharacterDetailsCollectionViewController: TextViewCollectionViewCellDelegate {
	func textViewCollectionViewCell(_ cell: TextViewCollectionViewCell, didPressButton button: UIButton) {
		let synopsisViewController = SynopsisViewController()
		synopsisViewController.title = cell.textViewCollectionViewCellType.stringValue
		synopsisViewController.synopsis = self.character.attributes.about

		let kNavigationController = KNavigationController(rootViewController: synopsisViewController)
		kNavigationController.modalPresentationStyle = .formSheet

		self.present(kNavigationController, animated: true)
	}
}

// MARK: - EpisodeLockupCollectionViewCellDelegate
extension CharacterDetailsCollectionViewController: EpisodeLockupCollectionViewCellDelegate {
	func episodeLockupCollectionViewCell(_ cell: EpisodeLockupCollectionViewCell, didPressWatchStatusButton button: UIButton) async {
		let signedIn = await WorkflowController.shared.isSignedIn(on: self)
		guard
			signedIn,
			let indexPath = self.collectionView.indexPath(for: cell),
			let episode = self.cachedItem(at: indexPath) as? Episode
		else { return }

		let episodeID = episode.id.rawValue
		guard !WatchedStore.shared.isPending(forEpisodeID: episodeID) else { return }
		guard await episode.confirmWatchStatusUpdate(on: self) else { return }

		defer { self.setEpisodeWatchStatusPending(false, forEpisodeID: episodeID) }

		self.setEpisodeWatchStatusPending(true, forEpisodeID: episodeID)

		await episode.updateWatchStatus()
		await LibraryOutbox.shared.flush()
	}

	func episodeLockupCollectionViewCell(_ cell: EpisodeLockupCollectionViewCell, menuFor button: UIButton) -> UIMenu? {
		guard
			let indexPath = self.collectionView.indexPath(for: cell),
			let episode = self.cachedItem(at: indexPath) as? Episode
		else { return nil }

		return episode.makeContextMenu(in: self, userInfo: nil, sourceView: button, barButtonItem: nil) { [weak self, weak cell] in
			guard let self = self, let cell = cell else { return }
			await self.episodeLockupCollectionViewCell(cell, didPressWatchStatusButton: cell.watchStatusButton)
		}
	}

	func episodeLockupCollectionViewCell(_ cell: EpisodeLockupCollectionViewCell, didPressShowButton button: UIButton) async {
		guard
			let indexPath = self.collectionView.indexPath(for: cell),
			let episode = self.cachedItem(at: indexPath) as? Episode,
			let showIdentity = episode.relationships?.shows?.data.first
		else { return }

		self.show(.showDetailsSegue, sender: showIdentity)
	}

	func episodeLockupCollectionViewCell(_ cell: EpisodeLockupCollectionViewCell, didPressSeasonButton button: UIButton) async {
		guard
			let indexPath = self.collectionView.indexPath(for: cell),
			let episode = self.cachedItem(at: indexPath) as? Episode,
			let seasonIdentity = episode.relationships?.seasons?.data.first
		else { return }

		self.show(.episodesListSegue, sender: seasonIdentity)
	}
}

// MARK: - Cell Configuration
extension CharacterDetailsCollectionViewController {
	func getConfiguredEpisodeCell() -> UICollectionView.CellRegistration<EpisodeLockupCollectionViewCell, ItemKind> {
		return UICollectionView.CellRegistration<EpisodeLockupCollectionViewCell, ItemKind>(cellNib: EpisodeLockupCollectionViewCell.nib) { [weak self] cell, _, itemKind in
			guard let self = self else { return }
			cell.delegate = self

			switch itemKind {
			case .episodeIdentity:
				let episode: Episode? = self.fetchModelOrTriggerSectionFetch(for: itemKind, response: ResourceCollection<Episode>.self, identity: EpisodeIdentity.self)
				cell.configure(using: episode, isWatchStatusPending: self.isEpisodeWatchStatusPending(for: itemKind))
			default: break
			}
		}
	}

	func getConfiguredSmallCell() -> UICollectionView.CellRegistration<SmallLockupCollectionViewCell, ItemKind> {
		return UICollectionView.CellRegistration<SmallLockupCollectionViewCell, ItemKind>(cellNib: SmallLockupCollectionViewCell.nib) { [weak self] smallLockupCollectionViewCell, indexPath, itemKind in
			guard let self = self else { return }

			switch itemKind {
			case .showIdentity:
				let show: Show? = self.fetchModel(at: indexPath)

				if show == nil, let section = self.snapshot.sectionIdentifier(containingItem: itemKind), !self.isFetchingSection.contains(section) {
					Task {
						await self.fetchSectionIfNeeded(ResourceCollection<Show>.self, ShowIdentity.self, for: itemKind)
					}
				}

				smallLockupCollectionViewCell.delegate = self
				smallLockupCollectionViewCell.configure(using: show)
			case .literatureIdentity:
				let literature: Literature? = self.fetchModel(at: indexPath)

				if literature == nil, let section = self.snapshot.sectionIdentifier(containingItem: itemKind), !self.isFetchingSection.contains(section) {
					Task {
						await self.fetchSectionIfNeeded(ResourceCollection<Literature>.self, LiteratureIdentity.self, for: itemKind)
					}
				}

				smallLockupCollectionViewCell.delegate = self
				smallLockupCollectionViewCell.configure(using: literature)
			default: break
			}
		}
	}

	func getConfiguredGameCell() -> UICollectionView.CellRegistration<GameLockupCollectionViewCell, ItemKind> {
		return UICollectionView.CellRegistration<GameLockupCollectionViewCell, ItemKind>(cellNib: GameLockupCollectionViewCell.nib) { [weak self] gameLockupCollectionViewCell, indexPath, itemKind in
			guard let self = self else { return }

			switch itemKind {
			case .gameIdentity:
				let game: Game? = self.fetchModel(at: indexPath)

				if game == nil, let section = self.snapshot.sectionIdentifier(containingItem: itemKind), !self.isFetchingSection.contains(section) {
					Task {
						await self.fetchSectionIfNeeded(ResourceCollection<Game>.self, GameIdentity.self, for: itemKind)
					}
				}

				gameLockupCollectionViewCell.delegate = self
				gameLockupCollectionViewCell.configure(using: game)
			default: break
			}
		}
	}

	func getConfiguredPersonCell() -> UICollectionView.CellRegistration<ProfileLockupCollectionViewCell, ItemKind> {
		return UICollectionView.CellRegistration<ProfileLockupCollectionViewCell, ItemKind>(cellNib: ProfileLockupCollectionViewCell.nib) { [weak self] personLockupCollectionViewCell, indexPath, itemKind in
			guard let self = self else { return }

			switch itemKind {
			case .personIdentity:
				let person: Person? = self.fetchModel(at: indexPath)

				if person == nil, let section = self.snapshot.sectionIdentifier(containingItem: itemKind), !self.isFetchingSection.contains(section) {
					Task {
						await self.fetchSectionIfNeeded(ResourceCollection<Person>.self, PersonIdentity.self, for: itemKind)
					}
				}

				personLockupCollectionViewCell.configure(using: person)
			default: break
			}
		}
	}
}
