//
//  TopChartsCollectionViewController.swift
//  Kurozora
//
//  Created by Khoren Katklian on 02/08/2026.
//  Copyright © 2026 Kurozora. All rights reserved.
//

import Combine
import KurozoraKit
import UIKit

class TopChartsCollectionViewController: KCollectionViewController, SectionFetchable, MusicResolving, TypedSegueHandling {
	// MARK: - Enums
	enum SegueIdentifiers: String, SegueIdentifier {
		case showsListSegue
		case charactersListSegue
		case episodesListSegue
		case gamesListSegue
		case literaturesListSegue
		case peopleListSegue
		case songsListSegue
		case studiosListSegue
		case showDetailsSegue
		case characterDetailsSegue
		case episodeDetailsSegue
		case gameDetailsSegue
		case literatureDetailsSegue
		case personDetailsSegue
		case songDetailsSegue
		case studioDetailsSegue
	}

	// MARK: - Properties
	/// The number of entries shown in a chart's row.
	static let entryLimit = 15

	var showIdentities: [ShowIdentity] = []
	var characterIdentities: [CharacterIdentity] = []
	var episodeIdentities: [EpisodeIdentity] = []
	var gameIdentities: [GameIdentity] = []
	var literatureIdentities: [LiteratureIdentity] = []
	var personIdentities: [PersonIdentity] = []
	var songIdentities: [SongIdentity] = []
	var studioIdentities: [StudioIdentity] = []

	/// The chart kinds whose request has settled.
	var settledChartKinds: Set<ChartKind> = []

	/// The position each item holds in its chart.
	var chartRanks: [ItemKind: Int] = [:]

	/// The resolved Apple Music songs keyed by Apple Music identifier.
	var resolvedSongs: [Int: MKSong] = [:]

	/// Observes local library mutations to refresh visible cells.
	private var libraryObserver: LocalLibraryEntryObserver?

	/// Observes playback changes so visible song cells reflect the currently playing song.
	private var playbackObserver: AnyCancellable?

	// MARK: - SectionFetchable
	var cache: [ItemKind: KurozoraItem] = [:]
	var isFetchingSection: Set<SectionLayoutKind> = []

	var dataSource: UICollectionViewDiffableDataSource<SectionLayoutKind, ItemKind>!
	var snapshot: NSDiffableDataSourceSnapshot<SectionLayoutKind, ItemKind>!

	// Refresh control
	var _prefersRefreshControlDisabled = false {
		didSet {
			self.setNeedsRefreshControlAppearanceUpdate()
		}
	}

	override var prefersRefreshControlDisabled: Bool {
		return self._prefersRefreshControlDisabled
	}

	// Activity indicator
	var _prefersActivityIndicatorHidden = false {
		didSet {
			self.setNeedsActivityIndicatorAppearanceUpdate()
		}
	}

	override var prefersActivityIndicatorHidden: Bool {
		return self._prefersActivityIndicatorHidden
	}

	// MARK: - View
	override func viewDidLoad() {
		super.viewDidLoad()

		NotificationCenter.default.addObserver(self, selector: #selector(self.handleEpisodeWatchStatusDidUpdate(_:)), name: .KEpisodeWatchStatusDidUpdate, object: nil)

		#if DEBUG
		self._prefersRefreshControlDisabled = false
		#else
		self._prefersRefreshControlDisabled = true
		#endif

		self.title = L10n.topCharts

		self.configureDataSource()
		self.observeLibraryChanges()
		self.observePlaybackChanges()

		self.fetchCharts()
	}

	// MARK: - Functions
	override func handleRefreshControl() {
		self.settledChartKinds = []
		self.cache = [:]

		self.fetchCharts()
	}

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

	override func configureEmptyDataView() {
		self.emptyBackgroundView.configureImageView(image: .Empty.libraryAnime)
		self.emptyBackgroundView.configureLabels(title: L10n.noItemsTitle(L10n.topCharts), detail: L10n.cantGetListRefresh(L10n.topCharts.lowercased(with: .current)))

		self.collectionView.backgroundView?.alpha = 0
	}

	/// Fades in and out the empty data view according to the number of items.
	func toggleEmptyDataView() {
		if self.snapshot.itemIdentifiers.isEmpty {
			self.collectionView.backgroundView?.animateFadeIn()
		} else {
			self.collectionView.backgroundView?.animateFadeOut()
		}
	}

	/// Requests every chart's highest ranked entries.
	private func fetchCharts() {
		for chartKind in ChartKind.allCases {
			Task { [weak self] in
				guard let self = self else { return }
				await self.fetchChart(for: chartKind)
			}
		}
	}

	/// Requests a single chart's highest ranked entries.
	///
	/// - Parameter chartKind: The chart to request.
	private func fetchChart(for chartKind: ChartKind) async {
		defer {
			self.settledChartKinds.insert(chartKind)
			self._prefersActivityIndicatorHidden = true
			self.updateDataSource()

			#if DEBUG
			#if !targetEnvironment(macCatalyst)
			if self.settledChartKinds.count == ChartKind.allCases.count {
				self.refreshControl?.endRefreshing()
			}
			#endif
			#endif
		}

		do {
			switch chartKind {
			case .shows:
				let response = try await KService.topShows().limit(Self.entryLimit).response()
				self.showIdentities = response.data
			case .characters:
				let response = try await KService.topCharacters().limit(Self.entryLimit).response()
				self.characterIdentities = response.data
			case .episodes:
				let response = try await KService.topEpisodes().limit(Self.entryLimit).response()
				self.episodeIdentities = response.data
			case .games:
				let response = try await KService.topGames().limit(Self.entryLimit).response()
				self.gameIdentities = response.data
			case .literatures:
				let response = try await KService.topLiteratures().limit(Self.entryLimit).response()
				self.literatureIdentities = response.data
			case .people:
				let response = try await KService.topPeople().limit(Self.entryLimit).response()
				self.personIdentities = response.data
			case .songs:
				let response = try await KService.topSongs().limit(Self.entryLimit).response()
				self.songIdentities = response.data
			case .studios:
				let response = try await KService.topStudios().limit(Self.entryLimit).response()
				self.studioIdentities = response.data
			}
		} catch {
			print(error.localizedDescription)
		}
	}

	/// The localized noun naming the given chart's resource.
	///
	/// - Parameter chartKind: The chart whose resource is named.
	///
	/// - Returns: The localized plural noun of the charted resource.
	func name(for chartKind: ChartKind) -> String {
		switch chartKind {
		case .shows: return L10n.shows
		case .characters: return L10n.characters
		case .episodes: return L10n.episodes
		case .games: return L10n.games
		case .literatures: return L10n.literatures
		case .people: return L10n.people
		case .songs: return L10n.songs
		case .studios: return L10n.studios
		}
	}

	/// The segue that opens the given chart's ranked list.
	///
	/// - Parameter chartKind: The chart whose list is opened.
	///
	/// - Returns: The identifier of the segue to perform.
	func listSegueIdentifier(for chartKind: ChartKind) -> SegueIdentifiers {
		switch chartKind {
		case .shows: return .showsListSegue
		case .characters: return .charactersListSegue
		case .episodes: return .episodesListSegue
		case .games: return .gamesListSegue
		case .literatures: return .literaturesListSegue
		case .people: return .peopleListSegue
		case .songs: return .songsListSegue
		case .studios: return .studiosListSegue
		}
	}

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

	/// Used to reload the episode whose watch status has been updated.
	///
	/// - Parameter notification: An object containing information broadcast to registered observers that bridges to Notification.
	@objc func handleEpisodeWatchStatusDidUpdate(_ notification: NSNotification) {
		Task { @MainActor [weak self] in
			guard
				let self = self,
				let episodeID = notification.userInfo?["episodeID"] as? String
			else { return }

			self.reconfigureEpisodeItems(forEpisodeID: episodeID)
		}
	}

	/// Subscribes to playback changes so visible song cells reflect the currently playing song.
	private func observePlaybackChanges() {
		self.playbackObserver = Publishers.CombineLatest(MusicManager.shared.currentKKSongPublisher, MusicManager.shared.isPlayingPublisher)
			.receive(on: RunLoop.main)
			.sink { [weak self] _, _ in
				self?.refreshVisibleMusicCells()
			}
	}

	/// Refreshes the play button glyph and artwork of every visible song cell.
	func song(at indexPath: IndexPath) -> KKSong? {
		return self.cachedItem(at: indexPath) as? Song
	}

	// MARK: - SectionFetchable
	func extractIdentity<Element>(from item: ItemKind) -> Element? where Element: KurozoraItem {
		switch item {
		case .showIdentity(let id): return id as? Element
		case .characterIdentity(let id): return id as? Element
		case .episodeIdentity(let id): return id as? Element
		case .gameIdentity(let id): return id as? Element
		case .literatureIdentity(let id): return id as? Element
		case .personIdentity(let id): return id as? Element
		case .songIdentity(let id): return id as? Element
		case .studioIdentity(let id): return id as? Element
		case .pending: return nil
		}
	}

	// MARK: - Segue
	override func makeDestination(for identifier: any SegueIdentifier) -> UIViewController? {
		guard let identifier = identifier as? SegueIdentifiers else { return nil }

		switch identifier {
		case .showsListSegue: return ShowsListCollectionViewController()
		case .charactersListSegue: return CharactersListCollectionViewController()
		case .episodesListSegue: return EpisodesListCollectionViewController()
		case .gamesListSegue: return GamesListCollectionViewController()
		case .literaturesListSegue: return LiteraturesListCollectionViewController()
		case .peopleListSegue: return PeopleListCollectionViewController()
		case .songsListSegue: return ShowSongsListCollectionViewController()
		case .studiosListSegue: return StudiosListCollectionViewController()
		case .showDetailsSegue: return ShowDetailsCollectionViewController()
		case .characterDetailsSegue: return CharacterDetailsCollectionViewController()
		case .episodeDetailsSegue: return EpisodeDetailsCollectionViewController()
		case .gameDetailsSegue: return GameDetailsCollectionViewController()
		case .literatureDetailsSegue: return LiteratureDetailsCollectionViewController()
		case .personDetailsSegue: return PersonDetailsCollectionViewController()
		case .songDetailsSegue: return SongDetailsCollectionViewController()
		case .studioDetailsSegue: return StudioDetailsCollectionViewController()
		}
	}

	override func prepare(for identifier: any SegueIdentifier, destination: UIViewController, sender: Any?) {
		guard let identifier = identifier as? SegueIdentifiers else { return }

		switch identifier {
		case .showsListSegue:
			guard let showsListCollectionViewController = destination as? ShowsListCollectionViewController else { return }
			showsListCollectionViewController.showsListFetchType = .charts
		case .charactersListSegue:
			guard let charactersListCollectionViewController = destination as? CharactersListCollectionViewController else { return }
			charactersListCollectionViewController.charactersListFetchType = .charts
		case .episodesListSegue:
			guard let episodesListCollectionViewController = destination as? EpisodesListCollectionViewController else { return }
			if let seasonIdentity = sender as? SeasonIdentity {
				episodesListCollectionViewController.seasonIdentity = seasonIdentity
				episodesListCollectionViewController.episodesListFetchType = .season
			} else {
				episodesListCollectionViewController.episodesListFetchType = .charts
			}
		case .gamesListSegue:
			guard let gamesListCollectionViewController = destination as? GamesListCollectionViewController else { return }
			gamesListCollectionViewController.gamesListFetchType = .charts
		case .literaturesListSegue:
			guard let literaturesListCollectionViewController = destination as? LiteraturesListCollectionViewController else { return }
			literaturesListCollectionViewController.literaturesListFetchType = .charts
		case .peopleListSegue:
			guard let peopleListCollectionViewController = destination as? PeopleListCollectionViewController else { return }
			peopleListCollectionViewController.peopleListFetchType = .charts
		case .songsListSegue:
			guard let showSongsListCollectionViewController = destination as? ShowSongsListCollectionViewController else { return }
			showSongsListCollectionViewController.songsListFetchType = .charts
		case .studiosListSegue:
			guard let studiosListCollectionViewController = destination as? StudiosListCollectionViewController else { return }
			studiosListCollectionViewController.studiosListFetchType = .charts
		case .showDetailsSegue:
			guard let showDetailsCollectionViewController = destination as? ShowDetailsCollectionViewController else { return }
			if let show = sender as? Show {
				showDetailsCollectionViewController.show = show
			} else if let showIdentity = sender as? ShowIdentity {
				showDetailsCollectionViewController.showIdentity = showIdentity
			}
		case .characterDetailsSegue:
			guard let characterDetailsCollectionViewController = destination as? CharacterDetailsCollectionViewController else { return }
			guard let character = sender as? Character else { return }
			characterDetailsCollectionViewController.character = character
		case .episodeDetailsSegue:
			guard let episodeDetailsCollectionViewController = destination as? EpisodeDetailsCollectionViewController else { return }
			guard let episode = sender as? Episode else { return }
			episodeDetailsCollectionViewController.episode = episode
		case .gameDetailsSegue:
			guard let gameDetailsCollectionViewController = destination as? GameDetailsCollectionViewController else { return }
			guard let game = sender as? Game else { return }
			gameDetailsCollectionViewController.game = game
		case .literatureDetailsSegue:
			guard let literatureDetailsCollectionViewController = destination as? LiteratureDetailsCollectionViewController else { return }
			guard let literature = sender as? Literature else { return }
			literatureDetailsCollectionViewController.literature = literature
		case .personDetailsSegue:
			guard let personDetailsCollectionViewController = destination as? PersonDetailsCollectionViewController else { return }
			guard let person = sender as? Person else { return }
			personDetailsCollectionViewController.person = person
		case .songDetailsSegue:
			guard let songDetailsCollectionViewController = destination as? SongDetailsCollectionViewController else { return }
			guard let song = sender as? Song else { return }
			songDetailsCollectionViewController.song = song
		case .studioDetailsSegue:
			guard let studioDetailsCollectionViewController = destination as? StudioDetailsCollectionViewController else { return }
			guard let studio = sender as? Studio else { return }
			studioDetailsCollectionViewController.studio = studio
		}
	}
}

// MARK: - SectionLayoutKind
extension TopChartsCollectionViewController {
	/// List of available Section Layout Kind types.
	enum SectionLayoutKind: nonisolated Hashable {
		// MARK: - Cases
		/// Indicates a chart section layout type.
		case chart(_: ChartKind)
	}
}

// MARK: - ItemKind
extension TopChartsCollectionViewController {
	/// List of available Item Kind types.
	enum ItemKind: nonisolated Hashable {
		// MARK: - Cases
		/// Indicates the item kind contains a `ShowIdentity` object.
		case showIdentity(_: ShowIdentity)

		/// Indicates the item kind contains a `CharacterIdentity` object.
		case characterIdentity(_: CharacterIdentity)

		/// Indicates the item kind contains an `EpisodeIdentity` object.
		case episodeIdentity(_: EpisodeIdentity)

		/// Indicates the item kind contains a `GameIdentity` object.
		case gameIdentity(_: GameIdentity)

		/// Indicates the item kind contains a `LiteratureIdentity` object.
		case literatureIdentity(_: LiteratureIdentity)

		/// Indicates the item kind contains a `PersonIdentity` object.
		case personIdentity(_: PersonIdentity)

		/// Indicates the item kind contains a `SongIdentity` object.
		case songIdentity(_: SongIdentity)

		/// Indicates the item kind contains a `StudioIdentity` object.
		case studioIdentity(_: StudioIdentity)

		/// Indicates the item kind is a skeleton awaiting the chart's entries.
		case pending(chartKind: ChartKind, index: Int)
	}
}

// MARK: - Measurement
extension TopChartsCollectionViewController {
	func measuredItemWidth(for section: SectionLayoutKind, containerWidth: CGFloat) -> CGFloat? {
		let columns = self.columnCount(forSection: section, width: containerWidth)

		return Layouts.itemWidth(columns: columns, containerWidth: containerWidth, isHorizontal: true)
	}

	func measurableItem(for itemKind: ItemKind, in section: SectionLayoutKind) -> CellHeightMeasurer.Item? {
		let rank = self.chartRanks[itemKind]

		switch section {
		case .chart(let chartKind):
			switch chartKind {
			case .shows:
				return self.showMeasurableItem(for: itemKind, rank: rank)
			case .literatures:
				return self.literatureMeasurableItem(for: itemKind, rank: rank)
			case .games:
				return self.gameMeasurableItem(for: itemKind, rank: rank)
			case .characters:
				return self.characterMeasurableItem(for: itemKind, rank: rank)
			case .people:
				return self.personMeasurableItem(for: itemKind, rank: rank)
			case .episodes:
				return self.episodeMeasurableItem(for: itemKind, rank: rank)
			case .songs:
				return self.songMeasurableItem(for: itemKind, rank: rank)
			case .studios:
				return self.studioMeasurableItem(for: itemKind, rank: rank)
			}
		}
	}

	/// Returns the item that measures the given item's show cell.
	///
	/// - Parameters:
	///    - itemKind: The item whose cell is measured.
	///    - rank: The position the item holds in its chart.
	///
	/// - Returns: The item that measures the cell.
	private func showMeasurableItem(for itemKind: ItemKind, rank: Int?) -> CellHeightMeasurer.Item {
		let show: Show? = self.fetchModel(for: itemKind)

		guard let show = show else {
			return CellHeightMeasurer.Item(cellType: SmallLockupCollectionViewCell.self, isSkeleton: true) { cell in
				cell.configure(using: nil as Show?)
			}
		}

		return SmallLockupCollectionViewCell.measurableItem(for: show, rank: rank)
	}

	/// Returns the item that measures the given item's literature cell.
	///
	/// - Parameters:
	///    - itemKind: The item whose cell is measured.
	///    - rank: The position the item holds in its chart.
	///
	/// - Returns: The item that measures the cell.
	private func literatureMeasurableItem(for itemKind: ItemKind, rank: Int?) -> CellHeightMeasurer.Item {
		let literature: Literature? = self.fetchModel(for: itemKind)

		guard let literature = literature else {
			return CellHeightMeasurer.Item(cellType: SmallLockupCollectionViewCell.self, isSkeleton: true) { cell in
				cell.configure(using: nil as Literature?)
			}
		}

		return SmallLockupCollectionViewCell.measurableItem(for: literature, rank: rank)
	}

	/// Returns the item that measures the given item's game cell.
	///
	/// - Parameters:
	///    - itemKind: The item whose cell is measured.
	///    - rank: The position the item holds in its chart.
	///
	/// - Returns: The item that measures the cell.
	private func gameMeasurableItem(for itemKind: ItemKind, rank: Int?) -> CellHeightMeasurer.Item {
		let game: Game? = self.fetchModel(for: itemKind)

		guard let game = game else {
			return CellHeightMeasurer.Item(cellType: GameLockupCollectionViewCell.self, isSkeleton: true) { cell in
				cell.configure(using: nil as Game?)
			}
		}

		return GameLockupCollectionViewCell.measurableItem(for: game, rank: rank)
	}

	/// Returns the item that measures the given item's character cell.
	///
	/// - Parameters:
	///    - itemKind: The item whose cell is measured.
	///    - rank: The position the item holds in its chart.
	///
	/// - Returns: The item that measures the cell.
	private func characterMeasurableItem(for itemKind: ItemKind, rank: Int?) -> CellHeightMeasurer.Item {
		let character: Character? = self.fetchModel(for: itemKind)

		guard let character = character else {
			return CellHeightMeasurer.Item(cellType: ProfileLockupCollectionViewCell.self, isSkeleton: true) { cell in
				cell.configure(using: nil as Character?)
			}
		}

		return ProfileLockupCollectionViewCell.measurableItem(for: character, rank: rank)
	}

	/// Returns the item that measures the given item's person cell.
	///
	/// - Parameters:
	///    - itemKind: The item whose cell is measured.
	///    - rank: The position the item holds in its chart.
	///
	/// - Returns: The item that measures the cell.
	private func personMeasurableItem(for itemKind: ItemKind, rank: Int?) -> CellHeightMeasurer.Item {
		let person: Person? = self.fetchModel(for: itemKind)

		guard let person = person else {
			return CellHeightMeasurer.Item(cellType: ProfileLockupCollectionViewCell.self, isSkeleton: true) { cell in
				cell.configure(using: nil as Person?)
			}
		}

		return ProfileLockupCollectionViewCell.measurableItem(for: person, rank: rank)
	}

	/// Returns the item that measures the given item's episode cell.
	///
	/// - Parameters:
	///    - itemKind: The item whose cell is measured.
	///    - rank: The position the item holds in its chart.
	///
	/// - Returns: The item that measures the cell.
	private func episodeMeasurableItem(for itemKind: ItemKind, rank: Int?) -> CellHeightMeasurer.Item {
		let episode: Episode? = self.fetchModel(for: itemKind)

		guard let episode = episode else {
			return CellHeightMeasurer.Item(cellType: EpisodeLockupCollectionViewCell.self, isSkeleton: true) { cell in
				cell.configure(using: nil as Episode?)
			}
		}

		return EpisodeLockupCollectionViewCell.measurableItem(for: episode, rank: rank)
	}

	/// Returns the item that measures the given item's song cell.
	///
	/// - Parameters:
	///    - itemKind: The item whose cell is measured.
	///    - rank: The position the item holds in its chart.
	///
	/// - Returns: The item that measures the cell.
	private func songMeasurableItem(for itemKind: ItemKind, rank: Int?) -> CellHeightMeasurer.Item {
		let song: Song? = self.fetchModel(for: itemKind)

		guard let song = song else {
			return CellHeightMeasurer.Item(cellType: MusicLockupCollectionViewCell.self, isSkeleton: true) { cell in
				cell.configure(using: nil as KKSong?, rank: rank)
			}
		}

		return MusicLockupCollectionViewCell.measurableItem(for: song, rank: rank)
	}

	/// Returns the item that measures the given item's studio cell.
	///
	/// - Parameters:
	///    - itemKind: The item whose cell is measured.
	///    - rank: The position the item holds in its chart.
	///
	/// - Returns: The item that measures the cell.
	private func studioMeasurableItem(for itemKind: ItemKind, rank: Int?) -> CellHeightMeasurer.Item {
		let studio: Studio? = self.fetchModel(for: itemKind)

		guard let studio = studio else {
			return CellHeightMeasurer.Item(cellType: StudioLockupCollectionViewCell.self, isSkeleton: true) { cell in
				cell.configure(using: nil as Studio?)
			}
		}

		return StudioLockupCollectionViewCell.measurableItem(for: studio, rank: rank)
	}
}

// MARK: - TitleHeaderCollectionReusableViewDelegate
extension TopChartsCollectionViewController: TitleHeaderCollectionReusableViewDelegate {
	func titleHeaderCollectionReusableView(_ reusableView: TitleHeaderCollectionReusableView, didPress button: UIButton) {
		guard
			let indexPath = self.collectionView.indexPath(forSupplementaryView: reusableView),
			let sectionLayoutKind = self.dataSource.sectionIdentifier(for: indexPath.section)
		else { return }

		switch sectionLayoutKind {
		case .chart(let chartKind):
			self.show(self.listSegueIdentifier(for: chartKind), sender: nil)
		}
	}
}

// MARK: - BaseLockupCollectionViewCellDelegate
extension TopChartsCollectionViewController: BaseLockupCollectionViewCellDelegate {
	func baseLockupCollectionViewCell(_ cell: BaseLockupCollectionViewCell, didPressStatus button: UIButton) async {
		let signedIn = await WorkflowController.shared.isSignedIn(on: self)
		guard signedIn else { return }
		guard
			let indexPath = self.collectionView.indexPath(for: cell),
			let target = self.cachedItem(at: indexPath) as? Libraryable
		else { return }

		let oldLibraryStatus = cell.libraryStatus
		let actionSheetAlertController = UIAlertController.actionSheetWithItems(items: LibraryStatus.alertControllerItems(for: cell.libraryKind), currentSelection: oldLibraryStatus, action: { title, value in
			Task {
				await target.addToLibrary(status: value)
				cell.libraryStatus = value
				button.setTitle("\(title) ▾", for: .normal)
			}
		})

		if cell.libraryStatus != .none {
			actionSheetAlertController.addAction(UIAlertAction(title: L10n.removeFromLibrary, style: .destructive) { _ in
				Task {
					await target.removeFromLibrary()
					cell.libraryStatus = .none
					button.setTitle(L10n.add.uppercased(with: Locale.current), for: .normal)
				}
			})
		}

		if let popoverController = actionSheetAlertController.popoverPresentationController {
			popoverController.sourceView = button
			popoverController.sourceRect = button.bounds
		}

		if (self.navigationController?.visibleViewController as? UIAlertController) == nil {
			self.present(actionSheetAlertController, animated: true, completion: nil)
		}
	}

	func baseLockupCollectionViewCell(_ cell: BaseLockupCollectionViewCell, didPressReminder button: UIButton) async {
		guard
			let indexPath = self.collectionView.indexPath(for: cell),
			let show = self.cachedItem(at: indexPath) as? Show
		else { return }

		await show.toggleReminder(on: self)
		cell.configureReminderButton(for: show.libraryAttributes?.reminderStatus)
	}
}

// MARK: - EpisodeLockupCollectionViewCellDelegate
extension TopChartsCollectionViewController: EpisodeLockupCollectionViewCellDelegate {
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

// MARK: - MusicLockupCollectionViewCellDelegate
extension TopChartsCollectionViewController: MusicLockupCollectionViewCellDelegate {
	func showButtonPressed(_ sender: UIButton, cell: MusicLockupCollectionViewCell) {}

	func musicLockupCollectionViewCellDidTapPlayButton(_ cell: MusicLockupCollectionViewCell) {
		guard let indexPath = self.collectionView.indexPath(for: cell) else { return }
		self.playSongs(startingAt: indexPath)
	}
}
