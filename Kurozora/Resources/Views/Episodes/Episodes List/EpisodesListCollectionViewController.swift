//
//  EpisodesListCollectionViewController.swift
//  Kurozora
//
//  Created by Khoren Katklian on 11/10/2018.
//  Copyright © 2018 Kurozora. All rights reserved.
//

import KurozoraKit
import Obfuscation
import UIKit

/// A source of episodes for ``EpisodesListCollectionViewController``.
enum EpisodesListFetchType: Equatable {
	case charts
	case season
	case search
	case character
	case person
	case upNext(exploreCategory: ExploreCategory)

	/// Whether the list shows the user's Up Next queue.
	var isUpNext: Bool {
		switch self {
		case .upNext:
			return true
		case .charts, .season, .search, .character, .person:
			return false
		}
	}

	static func == (_ lhs: EpisodesListFetchType, _ rhs: EpisodesListFetchType) -> Bool {
		switch (lhs, rhs) {
		case (.charts, .charts),
			 (.season, .season),
			 (.search, .search),
			 (.character, .character),
			 (.person, .person):
			return true
		case (.upNext(let exploreCategory1), .upNext(exploreCategory: let exploreCategory2)):
			return exploreCategory1 == exploreCategory2
		default:
			return false
		}
	}
}

/// An edge of the list the go-to menu can jump to.
private enum GoToEdge {
	case first
	case last

	/// The name of the system image pointing towards the edge.
	var systemImageName: String {
		switch self {
		case .first: return "chevron.up.circle"
		case .last: return "chevron.down.circle"
		}
	}

	/// The title of the menu action jumping to the edge.
	var actionTitle: String {
		switch self {
		case .first: return L10n.goToFirstEpisode
		case .last: return L10n.goToLastEpisode
		}
	}
}

/// A paginated list of episodes.
class EpisodesListCollectionViewController: ListCollectionViewController, SectionFetchable, TypedSegueHandling {
	// MARK: - Enums
	enum SegueIdentifiers: String, SegueIdentifier {
		case showDetailsSegue
		case episodeDetailsSegue
		case episodesListSegue
		case journalSegue
	}

	/// The section identifier.
	enum SectionLayoutKind: Int, CaseIterable {
		case main = 0
		case upNextEmpty
		case recentlyWatched
	}

	/// An item displayed in the list.
	enum ItemKind: nonisolated Hashable {
		case episodeIdentity(_: EpisodeIdentity)
		case recentlyWatchedEpisodeIdentity(_: EpisodeIdentity)
		case upNextEmpty
	}

	// MARK: - Views
	private var moreBarButtonItem: UIBarButtonItem!
	private var goToBarButtonItem: UIBarButtonItem!

	// MARK: - Properties
	var season: Season? {
		didSet {
			guard let season = self.season else {
				self.seasonIdentity = nil
				return
			}
			self.seasonIdentity = SeasonIdentity(id: season.id)
		}
	}
	var seasonIdentity: SeasonIdentity?

	/// The character whose episode appearances the list shows.
	var characterIdentity: CharacterIdentity?

	/// The person whose episode credits the list shows.
	var personIdentity: PersonIdentity?
	var episodeIdentities: [EpisodeIdentity] = []
	var searchQuery: String = ""
	var episodesListFetchType: EpisodesListFetchType = .search

	/// The episodes the user watched last, shown below the Up Next queue.
	private var recentlyWatchedEpisodeIdentities: [EpisodeIdentity] = []

	/// The number of episodes the Recently Watched section shows.
	private static let recentlyWatchedEpisodeLimit = 12

	/// Whether the Up Next queue was fetched at least once.
	private var hasFetchedUpNext = false

	/// Observes local library mutations so the Up Next queue reflects additions and removals.
	private var libraryObserver: LocalLibraryEntryObserver?

	/// The filler kinds the list is limited to.
	var selectedFillerKinds: Set<EpisodeFillerKind> = []

	/// The characters cast in the season's episodes.
	private var seasonCharacters: [Character] = []

	/// The character whose episodes the list is limited to.
	private var selectedCharacterIdentity: CharacterIdentity?

	/// The number of episodes the list currently shows.
	private var visibleEpisodeCount = 0

	/// The identifier of the section holding the filler-kind menu.
	private static let fillerKindSectionIdentifier = UIMenu.Identifier("app.kurozora.episodes.fillerKindSection")

	/// The identifier of the filler-kind menu.
	private static let fillerKindMenuIdentifier = UIMenu.Identifier("app.kurozora.episodes.fillerKind")

	/// The interaction presenting the more menu.
	private var moreMenuInteraction: UIContextMenuInteraction? {
		let control = self.moreBarButtonItem.value(forKey: #obfuscated("view")) as? UIControl

		return control?.contextMenuInteraction
	}

	/// The edge currently reflected by ``goToBarButtonItem``'s image.
	private var displayedGoToEdge: GoToEdge?

	/// The edge the go-to menu offers.
	private var goToEdge: GoToEdge? {
		let visibleIndexPaths = self.collectionView.indexPathsForVisibleItems

		guard !visibleIndexPaths.isEmpty else {
			return nil
		}

		guard visibleIndexPaths.contains(IndexPath(item: 0, section: 0)) else {
			return .first
		}

		let lastItem = self.dataSource.snapshot().numberOfItems - 1

		guard self.nextPageCursor == nil, visibleIndexPaths.contains(IndexPath(item: lastItem, section: 0)) else {
			return .last
		}

		return nil
	}

	// MARK: - SectionFetchable
	var cache: [ItemKind: KurozoraItem] = [:]
	var isFetchingSection: Set<SectionLayoutKind> = []

	var dataSource: UICollectionViewDiffableDataSource<SectionLayoutKind, ItemKind>!
	var snapshot: NSDiffableDataSourceSnapshot<SectionLayoutKind, ItemKind>!

	override var emptyStateImage: UIImage? { .Empty.tvPhoto }
	override var emptyStateTitle: String {
		switch self.episodesListFetchType {
		case .charts: return L10n.noItemsTitle(L10n.topCharts)
		default: return L10n.noItemsTitle(L10n.episodes)
		}
	}
	override var emptyStateDetail: String {
		switch self.episodesListFetchType {
		case .charts: return L10n.cantGetListDetail(L10n.topCharts.lowercased(with: .current))
		default: return L10n.noItemsYet(L10n.season.lowercased(with: .current), L10n.episodes.lowercased(with: .current))
		}
	}

	override var hasLoadedInitialData: Bool {
		!self.episodeIdentities.isEmpty
	}

	// MARK: - Initializers
	/// Creates a controller configured for the given season.
	///
	/// - Parameter seasonID: The identifier of the season.
	/// - Returns: A new ``EpisodesListCollectionViewController``.
	func callAsFunction(with seasonID: KurozoraItemID) -> EpisodesListCollectionViewController {
		let episodesListCollectionViewController = EpisodesListCollectionViewController()
		episodesListCollectionViewController.seasonIdentity = SeasonIdentity(id: seasonID)
		episodesListCollectionViewController.episodesListFetchType = .season
		return episodesListCollectionViewController
	}

	// MARK: - View
	override func viewDidLoad() {
		super.viewDidLoad()

		NotificationCenter.default.addObserver(self, selector: #selector(self.handleSeasonWatchStatusDidUpdate(_:)), name: .KSeasonWatchStatusDidUpdate, object: nil)
		NotificationCenter.default.addObserver(self, selector: #selector(self.handleEpisodeWatchStatusDidUpdate(_:)), name: .KEpisodeWatchStatusDidUpdate, object: nil)
		NotificationCenter.default.addObserver(self, selector: #selector(self.handleUserStateDidChangeRemotely(_:)), name: .KUserStateDidChangeRemotely, object: nil)

		NotificationCenter.default.addObserver(self, selector: #selector(self.handleUpNextDidChangeRemotely(_:)), name: .KUpNextDidChangeRemotely, object: nil)
		NotificationCenter.default.addObserver(self, selector: #selector(self.handleEpisodeWatchStatusDidSync(_:)), name: .KEpisodeWatchStatusDidSync, object: nil)

		self.observeLibraryChanges()

		#if !targetEnvironment(macCatalyst)
		self.refreshControl?.attributedTitle = NSAttributedString(string: L10n.pullToRefreshItems(L10n.episodes.lowercased(with: Locale.current)))
		#endif

		switch self.episodesListFetchType {
		case .charts:
			self.title = L10n.xTopCharts(L10n.episodes)
		case .season:
			self.title = self.season?.attributes.title
		case .search:
			self.title = self.searchQuery
		case .character:
			self.title = L10n.episodeAppearances
		case .person:
			self.title = L10n.episodeCredits
		case .upNext:
			self.title = L10n.upNext
		}

		self.configureNavigationItems()

		if self.episodesListFetchType == .season {
			Task { [weak self] in
				guard let self = self else { return }
				await self.fetchSeasonCharacters()
			}
		}

		if self.season == nil {
			Task { [weak self] in
				guard let self = self else { return }
				await self.fetchSeason()
			}
		} else {
			self.configureNavBarButtons()
		}
	}

	// MARK: - Functions
	/// Creates the more bar-button item.
	private func configureMoreBarButtonItem() {
		self.moreBarButtonItem = UIBarButtonItem(title: L10n.more, image: UIImage(systemName: "ellipsis.circle"))
		self.navigationItem.rightBarButtonItem = self.moreBarButtonItem
	}

	/// Creates the go-to bar-button item.
	private func configureGoToBarButtonItem() {
		self.displayedGoToEdge = .last
		self.goToBarButtonItem = UIBarButtonItem(title: L10n.goTo, image: UIImage(systemName: GoToEdge.last.systemImageName))
		self.navigationItem.rightBarButtonItems?.append(self.goToBarButtonItem)
	}

	fileprivate func configureNavigationItems() {
		self.configureMoreBarButtonItem()
		self.configureGoToBarButtonItem()

		if #available(iOS 16.0, *) {
			self.moreBarButtonItem.isHidden = self.episodesListFetchType != .season
			self.goToBarButtonItem.isHidden = self.episodesListFetchType != .season
		} else if self.episodesListFetchType != .season {
			self.navigationItem.rightBarButtonItems = []
		}
	}

	func configureNavBarButtons() {
		self.moreBarButtonItem.menu = self.createMoreMenu()
		self.goToBarButtonItem.menu = self.createGoToEpisodeMenu()

		self.updateGoToBarButtonItemImage()
	}

	// MARK: - Fetch
	func fetchSeason() async {
		do {
			guard let seasonIdentity = self.seasonIdentity else { return }

			let seasonResponse = try await KService.detail(seasonIdentity).response()
			self.season = seasonResponse.data.first
		} catch {
			print(error.localizedDescription)
		}

		self.configureNavBarButtons()
	}

	/// Fetches the characters cast in the season's episodes.
	private func fetchSeasonCharacters() async {
		guard let seasonIdentity = self.seasonIdentity else { return }

		do {
			var characterIdentities: [CharacterIdentity] = []
			var cursor: PageCursor?

			repeat {
				let response = try await KService.characters(for: seasonIdentity).cursor(cursor).limit(100).response()
				characterIdentities.append(contentsOf: response.data)
				cursor = response.nextCursor
			} while cursor != nil

			var characters: [Character] = []

			for characterIdentityChunk in characterIdentities.chunked(into: 25) {
				characters.append(contentsOf: try await KService.details(characterIdentityChunk).response().data)
			}

			self.seasonCharacters = characters.sorted { lhs, rhs in
				lhs.attributes.name.localizedStandardCompare(rhs.attributes.name) == .orderedAscending
			}
			self.configureNavBarButtons()
		} catch {
			print(error.localizedDescription)
		}
	}

	override func fetchItems() async {
		guard !self.isRequestInProgress else { return }
		self.isRequestInProgress = true

		defer {
			self.endFetch()

			#if !targetEnvironment(macCatalyst)
			self.refreshControl?.attributedTitle = NSAttributedString(string: L10n.pullToRefreshItems(L10n.episodes.lowercased(with: Locale.current)))
			#endif
		}

		#if !targetEnvironment(macCatalyst)
		self.refreshControl?.attributedTitle = NSAttributedString(string: L10n.refreshingItems(L10n.episodes.lowercased(with: Locale.current)))
		#endif

		do {
			switch self.episodesListFetchType {
			case .charts:
				let response = try await KService.topEpisodes().cursor(self.nextPageCursor).limit(self.nextPageCursor != nil ? 100 : 25).response()

				if self.nextPageCursor == nil {
					self.episodeIdentities = []
				}

				self.nextPageCursor = response.nextCursor
				self.episodeIdentities.append(contentsOf: response.data)
				self.episodeIdentities.removeDuplicates()
			case .season:
				guard let seasonIdentity = self.seasonIdentity else { return }
				let response = try await KService.episodes(for: seasonIdentity).character(self.selectedCharacterIdentity).cursor(self.nextPageCursor).limit(self.nextPageCursor != nil ? 100 : 25).response()

				if self.nextPageCursor == nil {
					self.episodeIdentities = []
				}

				self.nextPageCursor = response.nextCursor
				self.episodeIdentities.append(contentsOf: response.data)
				self.episodeIdentities.removeDuplicates()

				// Fetch the auth user's per-episode watched overlay in parallel with episode hydration.
				await self.fetchWatchedOverlay(for: self.episodeIdentities)
			case .search:
				let searchResponse = try await KService.search(.kurozora, types: [.episodes], query: self.searchQuery).cursor(self.nextPageCursor).limit(self.nextPageCursor != nil ? 100 : 25).filter(nil).response()

				if self.nextPageCursor == nil {
					self.episodeIdentities = []
				}

				self.nextPageCursor = searchResponse.data.episodes?.nextCursor
				self.episodeIdentities.append(contentsOf: searchResponse.data.episodes?.data ?? [])
				self.episodeIdentities.removeDuplicates()
			case .character:
				guard let characterIdentity = self.characterIdentity else { return }
				let response = try await KService.episodes(for: characterIdentity).cursor(self.nextPageCursor).limit(self.nextPageCursor != nil ? 100 : 25).response()

				if self.nextPageCursor == nil {
					self.episodeIdentities = []
				}

				self.nextPageCursor = response.nextCursor
				self.episodeIdentities.append(contentsOf: response.data)
				self.episodeIdentities.removeDuplicates()

				await self.fetchWatchedOverlay(for: self.episodeIdentities)
			case .person:
				guard let personIdentity = self.personIdentity else { return }
				let response = try await KService.episodes(for: personIdentity).cursor(self.nextPageCursor).limit(self.nextPageCursor != nil ? 100 : 25).response()

				if self.nextPageCursor == nil {
					self.episodeIdentities = []
				}

				self.nextPageCursor = response.nextCursor
				self.episodeIdentities.append(contentsOf: response.data)
				self.episodeIdentities.removeDuplicates()

				await self.fetchWatchedOverlay(for: self.episodeIdentities)
			case .upNext(let exploreCategory):
				let exploreCategoryIdentity = ExploreCategoryIdentity(id: exploreCategory.id)

				// The first page also reloads the Recently Watched section.
				async let recentlyWatchedEpisodeIdentities = self.nextPageCursor == nil ? self.fetchRecentlyWatchedEpisodeIdentities() : nil

				let upNextResponse = try await KService.exploreCategory(exploreCategoryIdentity).cursor(self.nextPageCursor).limit(self.nextPageCursor != nil ? 100 : 25).response()

				if self.nextPageCursor == nil {
					self.episodeIdentities = []
				}

				let episodeResponse = upNextResponse.data.first { exploreCategory in
					exploreCategory.relationships.episodes != nil
				}
				self.nextPageCursor = episodeResponse?.relationships.episodes?.nextCursor
				self.episodeIdentities.append(contentsOf: episodeResponse?.relationships.episodes?.data ?? [])
				self.episodeIdentities.removeDuplicates()
				self.hasFetchedUpNext = true

				if let recentlyWatchedEpisodeIdentities = await recentlyWatchedEpisodeIdentities {
					self.recentlyWatchedEpisodeIdentities = recentlyWatchedEpisodeIdentities

					await self.fetchWatchedOverlay(for: recentlyWatchedEpisodeIdentities)
				}
			}
		} catch {
			print(error.localizedDescription)
		}
	}

	/// Fetches the episodes the user watched last.
	///
	/// - Returns: The identities of the episodes, most recently watched first.
	private func fetchRecentlyWatchedEpisodeIdentities() async -> [EpisodeIdentity]? {
		do {
			return try await KService.watchedEpisodes().limit(Self.recentlyWatchedEpisodeLimit).response().data
		} catch {
			print("Recently Watched fetch failed: \(error.localizedDescription)")
			return nil
		}
	}

	/// Fetches the auth user's per-episode watched overlay for the given episodes.
	///
	/// - Parameter episodeIdentities: The episodes whose watch status is fetched.
	private func fetchWatchedOverlay(for episodeIdentities: [EpisodeIdentity]) async {
		guard let userID = User.current?.id, !episodeIdentities.isEmpty else { return }
		let userIdentity = UserIdentity(id: userID)
		let episodeIDs = episodeIdentities.map(\.id)
		var hasChanges = false

		for startIndex in stride(from: 0, to: episodeIDs.count, by: WatchedOverlayRequest.maximumEpisodeCount) {
			let batchIDs = Array(episodeIDs[startIndex ..< min(startIndex + WatchedOverlayRequest.maximumEpisodeCount, episodeIDs.count)])
			let requestedIDs = batchIDs.map(\.rawValue)

			do {
				let cachedETag = WatchedStore.shared.etag(forRequestedIDs: requestedIDs)
				let overlayResult = try await KService
					.watchedOverlay(forUser: userIdentity, episodes: batchIDs)
					.response(ifNoneMatch: cachedETag)

				guard case .modified(let response, let etag) = overlayResult else { continue }

				WatchedStore.shared.apply(response.data, requestedIDs: requestedIDs)
				WatchedStore.shared.setETag(etag, forRequestedIDs: requestedIDs)
				hasChanges = true
			} catch {
				print("watchedOverlay fetch failed: \(error.localizedDescription)")
			}
		}

		guard hasChanges else { return }

		await MainActor.run { [weak self] in
			guard let self = self else { return }
			var newSnapshot = self.dataSource.snapshot()
			newSnapshot.reconfigureItems(newSnapshot.itemIdentifiers)
			self.dataSource.apply(newSnapshot)
		}
	}

	// MARK: - Watch status observers
	/// Re-fetches the watched overlay when another device or the website changes the user's state.
	@objc func handleUserStateDidChangeRemotely(_ notification: NSNotification) {
		Task { @MainActor [weak self] in
			guard let self = self else { return }

			switch self.episodesListFetchType {
			case .charts, .season, .search, .character, .person:
				await self.fetchWatchedOverlay(for: self.episodeIdentities)
			case .upNext:
				self.nextPageCursor = nil
				await self.fetchItems()
			}
		}
	}

	@objc func handleSeasonWatchStatusDidUpdate(_ notification: NSNotification) {
		Task { @MainActor [weak self] in
			guard let self = self else { return }
			self.configureNavBarButtons()
		}
	}

	@objc func handleEpisodeWatchStatusDidUpdate(_ notification: NSNotification) {
		Task { @MainActor [weak self] in
			guard
				let self = self,
				let episodeID = notification.userInfo?["episodeID"] as? String
			else { return }

			self.reconfigureEpisodeItems(forEpisodeID: episodeID)
		}
	}

	/// Drops the cached details of every item that shows the given episode.
	///
	/// - Parameter episodeID: The identifier of the episode.
	fileprivate func prepareUpNextRefresh(forEpisodeID episodeID: String) {
		for itemKind in self.dataSource.snapshot().itemIdentifiers {
			let episodeIdentity: EpisodeIdentity? = self.extractIdentity(from: itemKind)

			if episodeIdentity?.id.rawValue == episodeID {
				self.cache.removeValue(forKey: itemKind)
			}
		}
	}

	/// Refetches the Up Next queue once the watch status has reached the server.
	@objc private func handleEpisodeWatchStatusDidSync(_ notification: NSNotification) {
		guard self.episodesListFetchType.isUpNext else { return }

		self.refreshUpNextQueue()
	}

	/// Handles an Up Next change reported by the paired Watch.
	@objc private func handleUpNextDidChangeRemotely(_ notification: NSNotification) {
		guard self.episodesListFetchType.isUpNext else { return }

		self.refreshUpNextQueue()
	}

	/// Watches for library mutations while the list is showing the Up Next queue.
	private func observeLibraryChanges() {
		guard self.episodesListFetchType.isUpNext, let slug = User.current?.attributes.slug else { return }

		self.libraryObserver = LocalLibraryEntryObserver(
			matching: LocalLibraryEntryObserver.matches(userSlug: slug),
			onChange: { [weak self] _ in
				self?.refreshUpNextQueue()
			},
			onRemove: { [weak self] _ in
				self?.refreshUpNextQueue()
			}
		)
	}

	private func refreshUpNextQueue() {
		Task { @MainActor [weak self] in
			guard let self = self else { return }

			// A nil cursor makes the fetch rebuild the queue from the first page.
			self.nextPageCursor = nil
			self.cache.removeAll()

			await self.fetchItems()
		}
	}

	// MARK: - Go-to menu
	fileprivate func goToFirstEpisode() {
		self.collectionView.safeScrollToItem(at: IndexPath(item: 0, section: 0), at: .centeredVertically, animated: true)
	}

	/// Loads every page that hasn't been fetched yet, then scrolls to the final episode.
	fileprivate func goToLastEpisode() async {
		await self.loadRemainingEpisodes()

		let lastItem = self.dataSource.snapshot().numberOfItems - 1
		self.collectionView.safeScrollToItem(at: IndexPath(item: lastItem, section: 0), at: .centeredVertically, animated: true)
	}

	/// Scrolls to the last watched episode.
	fileprivate func goToLastWatchedEpisode() async {
		await self.loadRemainingEpisodes()

		let lastWatchedItemKind = self.dataSource.snapshot().itemIdentifiers.last { itemKind in
			switch itemKind {
			case .episodeIdentity(let episodeIdentity):
				return WatchedStore.shared.status(forEpisodeID: episodeIdentity.id.rawValue) == .watched
			case .recentlyWatchedEpisodeIdentity, .upNextEmpty:
				return false
			}
		}

		guard
			let lastWatchedItemKind = lastWatchedItemKind,
			let indexPath = self.dataSource.indexPath(for: lastWatchedItemKind)
		else { return }

		self.collectionView.safeScrollToItem(at: indexPath, at: .centeredVertically, animated: true)
	}

	/// Requests every remaining page of episodes.
	private func loadRemainingEpisodes() async {
		while self.nextPageCursor != nil {
			let cursor = self.nextPageCursor
			await self.fetchItems()

			// A cursor that hasn't advanced means the page couldn't be loaded.
			guard self.nextPageCursor != cursor else { return }
		}
	}

	/// Points ``goToBarButtonItem``'s image at the edge the menu offers.
	private func updateGoToBarButtonItemImage() {
		guard let goToEdge = self.goToEdge, goToEdge != self.displayedGoToEdge else { return }

		self.displayedGoToEdge = goToEdge
		self.goToBarButtonItem?.image = UIImage(systemName: goToEdge.systemImageName)
	}

	/// Creates the action jumping to the given edge of the list.
	///
	/// - Parameter edge: The edge to jump to.
	///
	/// - Returns: A new `UIAction`.
	private func makeGoToEdgeEpisodeAction(for edge: GoToEdge) -> UIAction {
		return UIAction(title: edge.actionTitle, image: nil) { [weak self] _ in
			guard let self = self else { return }

			switch edge {
			case .first:
				self.goToFirstEpisode()
			case .last:
				Task {
					await self.goToLastEpisode()
				}
			}
		}
	}

	fileprivate func createGoToEpisodeMenu() -> UIMenu {
		let goToEdgeEpisode = UIDeferredMenuElement.uncached { [weak self] completion in
			guard let self = self, let goToEdge = self.goToEdge else {
				completion([])
				return
			}

			completion([self.makeGoToEdgeEpisodeAction(for: goToEdge)])
		}

		let goToLastWatchedEpisode = UIAction(title: L10n.goToLastWatchedEpisode, image: nil) { [weak self] _ in
			guard let self = self else { return }

			Task {
				await self.goToLastWatchedEpisode()
			}
		}

		return UIMenu(title: "", children: [goToEdgeEpisode, goToLastWatchedEpisode])
	}

	/// Creates the more menu.
	fileprivate func createMoreMenu() -> UIMenu? {
		guard let children = self.makeMoreMenuChildren(deferred: true) else { return nil }

		return UIMenu(title: "", children: children)
	}

	/// Creates the more menu's elements.
	///
	/// - Parameter deferred: Whether the filler kinds are resolved at presentation.
	///
	/// - Returns: The more menu's elements.
	private func makeMoreMenuChildren(deferred: Bool = true) -> [UIMenuElement]? {
		guard let season = self.season else { return nil }

		let seasonMenu = season.makeContextMenu(in: self, userInfo: [:], sourceView: nil, barButtonItem: self.moreBarButtonItem)
		var children = seasonMenu.children

		var filterMenus: [UIMenuElement] = [self.createFillerKindMenu(deferred: deferred)]

		if let characterMenu = self.createCharacterMenu() {
			filterMenus.append(characterMenu)
		}

		let filterSection = UIMenu(title: "", identifier: Self.fillerKindSectionIdentifier, options: .displayInline, children: filterMenus)

		// The season's share section trails its menu.
		children.insert(filterSection, at: Swift.max(children.count - 1, 0))

		return children
	}

	/// Remarks the presented menu so the marks match the current choice.
	private func refreshFillerKindMenu() {
		DispatchQueue.main.async { [weak self] in
			guard let self = self, let interaction = self.moreMenuInteraction else { return }

			interaction.updateVisibleMenu { [weak self] menu in
				guard let self = self else { return menu }

				return self.remarkingFillerKinds(in: menu)
			}
		}
	}

	/// Rebuilds the filler-kind sections wherever they sit in the given menu.
	///
	/// - Parameter menu: The menu on screen.
	///
	/// - Returns: The menu carrying the current marks.
	private func remarkingFillerKinds(in menu: UIMenu) -> UIMenu {
		if menu.identifier == Self.fillerKindMenuIdentifier {
			return menu.replacingChildren(self.makeFillerKindSections())
		}

		let children = menu.children.map { element -> UIMenuElement in
			guard let submenu = element as? UIMenu else { return element }

			return self.remarkingFillerKinds(in: submenu)
		}

		return menu.replacingChildren(children)
	}

	override func configureEmptyDataView() {
		// The list says nothing until its own identities arrive.
		guard !self.episodeIdentities.isEmpty, self.visibleEpisodeCount == 0 else {
			self.collectionView.backgroundView = nil

			return
		}

		if let image = UIImage(systemName: "line.3.horizontal.decrease.circle") {
			self.emptyBackgroundView.configureImageView(image: image)
		}

		self.emptyBackgroundView.configureLabels(title: L10n.noEpisodesMatchFilterTitle, detail: L10n.noEpisodesMatchFilterDetail)
		self.emptyBackgroundView.configureButton(title: L10n.removeFilters(self.selectedFillerKinds.count)) { [weak self] in
			guard let self = self else { return }

			self.selectedFillerKinds.removeAll()
			self.applyFillerKindSelection()
		}

		self.collectionView.backgroundView = self.emptyBackgroundView
	}

	/// Creates the menu limiting the list to the chosen filler kinds.
	///
	/// - Parameter deferred: Whether the sections are resolved at presentation.
	///
	/// - Returns: The filler-kind menu.
	fileprivate func createFillerKindMenu(deferred: Bool = true) -> UIMenu {
		let children: [UIMenuElement] = deferred
			? [UIDeferredMenuElement.uncached { [weak self] completion in
				completion(self?.makeFillerKindSections() ?? [])
			}]
			: self.makeFillerKindSections()

		return UIMenu(
			title: L10n.filter,
			image: UIImage(systemName: "line.3.horizontal.decrease.circle"),
			identifier: Self.fillerKindMenuIdentifier,
			children: children
		)
	}

	/// Creates the sections marking the chosen filler kinds.
	private func makeFillerKindSections() -> [UIMenuElement] {
		let allAction = UIAction(
			title: L10n.allEpisodes,
			image: UIImage(systemName: "square.grid.2x2"),
			state: self.selectedFillerKinds.isEmpty ? .on : .off
		) { [weak self] _ in
			guard let self = self else { return }

			self.selectedFillerKinds.removeAll()
			self.applyFillerKindSelection()
		}
		self.keepPresented(allAction)

		let kindActions: [UIMenuElement] = EpisodeFillerKind.allCases.map { kind in
			let action = UIAction(
				title: kind.stringValue,
				image: kind.image,
				state: self.selectedFillerKinds.contains(kind) ? .on : .off
			) { [weak self] _ in
				guard let self = self else { return }

				if self.selectedFillerKinds.contains(kind) {
					self.selectedFillerKinds.remove(kind)
				} else {
					self.selectedFillerKinds.insert(kind)
				}

				self.applyFillerKindSelection()
			}
			self.keepPresented(action)

			return action
		}

		return [
			UIMenu(title: "", options: .displayInline, children: [allAction]),
			UIMenu(title: "", options: .displayInline, children: kindActions)
		]
	}

	/// Creates the menu limiting the list to the episodes a character appears in.
	///
	/// - Returns: The character menu.
	private func createCharacterMenu() -> UIMenu? {
		guard !self.seasonCharacters.isEmpty else { return nil }

		let allAction = UIAction(
			title: L10n.allCharacters,
			image: UIImage(systemName: "person.2"),
			state: self.selectedCharacterIdentity == nil ? .on : .off
		) { [weak self] _ in
			self?.applyCharacterSelection(nil)
		}

		let characterActions: [UIMenuElement] = self.seasonCharacters.map { character in
			UIAction(
				title: character.attributes.name,
				state: self.selectedCharacterIdentity?.id == character.id ? .on : .off
			) { [weak self] _ in
				self?.applyCharacterSelection(CharacterIdentity(id: character.id))
			}
		}

		return UIMenu(
			title: L10n.character,
			image: UIImage(systemName: "person.crop.circle"),
			children: [
				UIMenu(title: "", options: .displayInline, children: [allAction]),
				UIMenu(title: "", options: .displayInline, children: characterActions)
			]
		)
	}

	/// Limits the list to the episodes the given character appears in.
	///
	/// - Parameter characterIdentity: The character to limit the list to.
	private func applyCharacterSelection(_ characterIdentity: CharacterIdentity?) {
		guard self.selectedCharacterIdentity != characterIdentity else { return }

		self.selectedCharacterIdentity = characterIdentity
		self.nextPageCursor = nil
		self.configureNavBarButtons()

		Task { [weak self] in
			guard let self = self else { return }
			await self.fetchItems()
		}
	}

	/// Keeps the menu open after the action runs.
	///
	/// - Parameter action: The action to mark.
	private func keepPresented(_ action: UIAction) {
		if #available(iOS 16.0, *) {
			action.attributes.insert(.keepsMenuPresented)
		}
	}

	/// Applies the chosen filler kinds to the list and the menu.
	private func applyFillerKindSelection() {
		self.updateDataSource()
		self.refreshFillerKindMenu()
	}

	// MARK: - SectionFetchable
	func extractIdentity<Element>(from item: ItemKind) -> Element? where Element: KurozoraItem {
		switch item {
		case .episodeIdentity(let id), .recentlyWatchedEpisodeIdentity(let id): return id as? Element
		case .upNextEmpty: return nil
		}
	}

	// MARK: - Segue
	override func makeDestination(for identifier: any SegueIdentifier) -> UIViewController? {
		guard let identifier = identifier as? SegueIdentifiers else { return nil }

		switch identifier {
		case .showDetailsSegue: return ShowDetailsCollectionViewController()
		case .episodeDetailsSegue: return EpisodeDetailsCollectionViewController()
		case .episodesListSegue: return EpisodesListCollectionViewController()
		case .journalSegue: return JournalCollectionViewController()
		}
	}

	override func prepare(for identifier: any SegueIdentifier, destination: UIViewController, sender: Any?) {
		guard let identifier = identifier as? SegueIdentifiers else { return }

		switch identifier {
		case .showDetailsSegue:
			guard let destination = destination as? ShowDetailsCollectionViewController else { return }
			if let show = sender as? Show {
				destination.show = show
			} else if let showIdentity = sender as? ShowIdentity {
				destination.showIdentity = showIdentity
			}
		case .episodeDetailsSegue:
			guard let destination = destination as? EpisodeDetailsCollectionViewController else { return }
			guard let episode = sender as? Episode else { return }
			destination.episode = episode
		case .episodesListSegue:
			guard let destination = destination as? EpisodesListCollectionViewController else { return }
			guard let seasonIdentity = sender as? SeasonIdentity else { return }
			destination.seasonIdentity = seasonIdentity
			destination.episodesListFetchType = .season
		case .journalSegue: break
		}
	}
}

// MARK: - KCollectionViewDataSource
extension EpisodesListCollectionViewController {
	override func registerNibs(for collectionView: UICollectionView) -> [UICollectionReusableView.Type] {
		return [TitleHeaderCollectionReusableView.self]
	}

	override func configureDataSource() {
		let episodeCellRegistration = self.getConfiguredEpisodeCell()
		let emptyStateCellRegistration = UICollectionView.CellRegistration<EmptyStateCollectionViewCell, ItemKind> { cell, _, _ in
			cell.configure(image: .Empty.libraryAnime, title: L10n.upNextEmptyTitle, detail: L10n.upNextEmptyDetail)
		}

		self.dataSource = UICollectionViewDiffableDataSource<SectionLayoutKind, ItemKind>(collectionView: collectionView) { collectionView, indexPath, itemKind in
			switch itemKind {
			case .episodeIdentity, .recentlyWatchedEpisodeIdentity:
				return collectionView.dequeueConfiguredReusableCell(using: episodeCellRegistration, for: indexPath, item: itemKind)
			case .upNextEmpty:
				return collectionView.dequeueConfiguredReusableCell(using: emptyStateCellRegistration, for: indexPath, item: itemKind)
			}
		}
		self.dataSource.supplementaryViewProvider = { [weak self] collectionView, kind, indexPath in
			let titleHeaderCollectionReusableView = collectionView.dequeueReusableSupplementaryView(ofKind: kind, withClass: TitleHeaderCollectionReusableView.self, for: indexPath)
			titleHeaderCollectionReusableView.delegate = self
			titleHeaderCollectionReusableView.configure(withTitle: L10n.recentlyWatched, showsSeeAllButton: true)
			return titleHeaderCollectionReusableView
		}
	}

	override func updateDataSource() {
		let episodes = self.cache.values.compactMap { $0 as? Episode }
		let visibleEpisodeIdentities: [EpisodeIdentity] = {
			guard !self.selectedFillerKinds.isEmpty else {
				return self.episodeIdentities
			}

			// Episodes still being fetched carry no kind.
			let hiddenIDs = Set(
				episodes
					.filter { !self.selectedFillerKinds.contains($0.attributes.fillerKind) }
					.map { $0.id }
			)

			return self.episodeIdentities.filter { !hiddenIDs.contains($0.id) }
		}()

		self.snapshot = NSDiffableDataSourceSnapshot<SectionLayoutKind, ItemKind>()
		self.snapshot.appendSections([.main])

		let items: [ItemKind] = visibleEpisodeIdentities.map { .episodeIdentity($0) }
		self.snapshot.appendItems(items, toSection: .main)

		if self.episodesListFetchType.isUpNext, self.hasFetchedUpNext, self.episodeIdentities.isEmpty {
			self.snapshot.appendSections([.upNextEmpty])
			self.snapshot.appendItems([.upNextEmpty], toSection: .upNextEmpty)
		}

		// Recently Watched follows the queue once every page of it is loaded.
		if self.episodesListFetchType.isUpNext, self.nextPageCursor == nil, !self.recentlyWatchedEpisodeIdentities.isEmpty {
			self.snapshot.appendSections([.recentlyWatched])
			self.snapshot.appendItems(self.recentlyWatchedEpisodeIdentities.map { .recentlyWatchedEpisodeIdentity($0) }, toSection: .recentlyWatched)
		}

		self.dataSource.apply(self.snapshot)

		self.visibleEpisodeCount = visibleEpisodeIdentities.count
		self.configureEmptyDataView()
	}

	private func getConfiguredEpisodeCell() -> UICollectionView.CellRegistration<EpisodeLockupCollectionViewCell, ItemKind> {
		return UICollectionView.CellRegistration<EpisodeLockupCollectionViewCell, ItemKind>(cellNib: EpisodeLockupCollectionViewCell.nib) { [weak self] cell, indexPath, itemKind in
			guard let self = self else { return }

			let episode: Episode? = self.fetchModel(at: indexPath)

			if episode == nil, let section = self.snapshot.sectionIdentifier(containingItem: itemKind), !self.isFetchingSection.contains(section) {
				Task {
					await self.fetchSectionIfNeeded(ResourceCollection<Episode>.self, EpisodeIdentity.self, for: itemKind)
				}
			}

			let rank: Int?
			switch itemKind {
			case .episodeIdentity:
				rank = self.episodesListFetchType == .charts ? indexPath.item + 1 : nil
			case .recentlyWatchedEpisodeIdentity, .upNextEmpty:
				rank = nil
			}

			cell.delegate = self
			cell.configure(using: episode, rank: rank, isWatchStatusPending: self.isEpisodeWatchStatusPending(for: itemKind))
		}
	}
}

// MARK: - KCollectionViewDelegateLayout
extension EpisodesListCollectionViewController {
	override func columnCount(forSection section: Int, layout layoutEnvironment: NSCollectionLayoutEnvironment) -> Int {
		let width = layoutEnvironment.container.effectiveContentSize.width
		let columnCount = Int(width >= 414 ? (width / 384).rounded() : (width / 284).rounded())
		return columnCount > 0 ? columnCount : 1
	}

	override func createLayout() -> UICollectionViewLayout? {
		return UICollectionViewCompositionalLayout { [weak self] section, layoutEnvironment in
			guard let self = self else { return nil }
			let sectionLayoutKind = self.dataSource?.sectionIdentifier(for: section)
			let layoutSection: NSCollectionLayoutSection

			if sectionLayoutKind == .upNextEmpty {
				let size = NSCollectionLayoutSize(widthDimension: .fractionalWidth(1.0), heightDimension: .estimated(320.0))
				let group = NSCollectionLayoutGroup.vertical(layoutSize: size, subitems: [NSCollectionLayoutItem(layoutSize: size)])
				layoutSection = NSCollectionLayoutSection(group: group)
				layoutSection.contentInsetsReference = .layoutMargins
			} else {
				let columns = self.columnCount(forSection: section, layout: layoutEnvironment)
				layoutSection = Layouts.episodesSection(section, columns: columns, layoutEnvironment: layoutEnvironment, isHorizontal: false)
			}

			if sectionLayoutKind == .recentlyWatched {
				let headerSize = NSCollectionLayoutSize(widthDimension: .fractionalWidth(1.0), heightDimension: .estimated(50.0))
				let sectionHeader = NSCollectionLayoutBoundarySupplementaryItem(layoutSize: headerSize, elementKind: UICollectionView.elementKindSectionHeader, alignment: .top)
				layoutSection.boundarySupplementaryItems = [sectionHeader]
			} else if self.dataSource?.sectionIdentifier(for: section + 1) == .recentlyWatched {
				layoutSection.contentInsets.bottom = 40.0
			}

			return layoutSection
		}
	}
}

// MARK: - UICollectionViewDelegate
extension EpisodesListCollectionViewController {
	override func collectionView(_ collectionView: UICollectionView, didSelectItemAt indexPath: IndexPath) {
		guard let episode = self.cachedItem(at: indexPath) as? Episode else { return }

		self.show(.episodeDetailsSegue, sender: episode)
	}

	override func collectionView(_ collectionView: UICollectionView, willDisplay cell: UICollectionViewCell, forItemAt indexPath: IndexPath) {
		guard self.dataSource.sectionIdentifier(for: indexPath.section) == .main else { return }

		self.paginateIfNeeded(at: indexPath, totalItems: self.episodeIdentities.count)
	}

	override func collectionView(_ collectionView: UICollectionView, contextMenuConfigurationForItemAt indexPath: IndexPath, point: CGPoint) -> UIContextMenuConfiguration? {
		guard let episode = self.cachedItem(at: indexPath) as? Episode else { return nil }

		let collectionViewCell = collectionView.cellForItem(at: indexPath)
		return episode.contextMenuConfiguration(in: self, userInfo: ["indexPath": indexPath], sourceView: collectionViewCell?.contentView, barButtonItem: nil, seasonEpisodeIDs: self.seasonEpisodeIDs(through: episode)) { [weak self] in
			guard let self = self else { return }

			if let episodeLockupCollectionViewCell = self.collectionView.cellForItem(at: indexPath) as? EpisodeLockupCollectionViewCell {
				await self.episodeLockupCollectionViewCell(episodeLockupCollectionViewCell, didPressWatchStatusButton: episodeLockupCollectionViewCell.watchStatusButton)
			} else {
				guard await episode.confirmWatchStatusUpdate(on: self) else { return }
				await episode.updateWatchStatus()
			}
		}
	}
}

// MARK: - TitleHeaderCollectionReusableViewDelegate
extension EpisodesListCollectionViewController: TitleHeaderCollectionReusableViewDelegate {
	func titleHeaderCollectionReusableView(_ reusableView: TitleHeaderCollectionReusableView, didPress button: UIButton) {
		self.show(.journalSegue, sender: nil)
	}
}

// MARK: - UIScrollViewDelegate
extension EpisodesListCollectionViewController {
	override func scrollViewDidScroll(_ scrollView: UIScrollView) {
		self.updateGoToBarButtonItemImage()
	}
}

// MARK: - EpisodeLockupCollectionViewCellDelegate
extension EpisodesListCollectionViewController: EpisodeLockupCollectionViewCellDelegate {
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

		if self.episodesListFetchType.isUpNext {
			self.prepareUpNextRefresh(forEpisodeID: episodeID)
			await self.fetchItems()
		}
	}

	func episodeLockupCollectionViewCell(_ cell: EpisodeLockupCollectionViewCell, menuFor button: UIButton) -> UIMenu? {
		guard
			let indexPath = self.collectionView.indexPath(for: cell),
			let episode = self.cachedItem(at: indexPath) as? Episode
		else { return nil }

		return episode.makeContextMenu(in: self, userInfo: nil, sourceView: button, barButtonItem: nil, seasonEpisodeIDs: self.seasonEpisodeIDs(through: episode)) { [weak self, weak cell] in
			guard let self = self, let cell = cell else { return }
			await self.episodeLockupCollectionViewCell(cell, didPressWatchStatusButton: cell.watchStatusButton)
		}
	}

	/// Returns the identifiers of the season's episodes up to the given episode.
	///
	/// - Parameter episode: The last episode of the range.
	///
	/// - Returns: The identifiers of the season's episodes up to the episode.
	private func seasonEpisodeIDs(through episode: Episode) -> [KurozoraItemID]? {
		guard
			self.episodesListFetchType == .season,
			let index = self.episodeIdentities.firstIndex(where: { $0.id == episode.id })
		else { return nil }

		return self.episodeIdentities[...index].map(\.id)
	}

	func episodeLockupCollectionViewCell(_ cell: EpisodeLockupCollectionViewCell, didPressShowButton button: UIButton) async {
		guard
			let indexPath = collectionView.indexPath(for: cell),
			let episode = self.cachedItem(at: indexPath) as? Episode,
			let showIdentity = episode.relationships?.shows?.data.first
		else { return }

		self.show(.showDetailsSegue, sender: showIdentity)
	}

	func episodeLockupCollectionViewCell(_ cell: EpisodeLockupCollectionViewCell, didPressSeasonButton button: UIButton) async {
		guard
			let indexPath = collectionView.indexPath(for: cell),
			let episode = self.cachedItem(at: indexPath) as? Episode,
			let seasonIdentity = episode.relationships?.seasons?.data.first
		else { return }

		self.show(.episodesListSegue, sender: seasonIdentity)
	}
}
