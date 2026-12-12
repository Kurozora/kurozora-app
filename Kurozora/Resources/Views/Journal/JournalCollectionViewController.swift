//
//  JournalCollectionViewController.swift
//  Kurozora
//
//  Created by Khoren Katklian on 22/11/2026.
//  Copyright © 2026 Kurozora. All rights reserved.
//

import KurozoraKit
import UIKit

/// The episodes the user watched.
class JournalCollectionViewController: KCollectionViewController {
	// MARK: - Properties
	/// The space between the Journal's content and the screen edges.
	static let horizontalInset: CGFloat = 20

	/// The viewings the Journal shows.
	var scope: Scope = .all

	/// The view mode the viewings are presented in.
	private(set) var viewMode = UserSettings.journalViewMode

	/// The loaded viewings, newest first.
	private var viewings: [JournalViewing] = []

	/// The fetched episodes by identifier.
	private var episodes: [KurozoraItemID: Episode] = [:]

	/// The first viewing of each episode by episode identifier.
	private var firstViewingIDs: [KurozoraItemID: KurozoraItemID] = [:]

	/// The cursor of the next page of viewings.
	private var nextPageCursor: PageCursor?

	/// The request of the next page of viewings.
	private var nextPageTask: Task<ResourceCollection<EpisodeViewing>, Error>?

	/// Whether the first page of viewings has been fetched.
	private var hasFetchedFirstPage = false

	/// Whether a page of viewings is being fetched.
	private var isFetchingPage = false

	/// The viewings arranged by day, month, session, and anime.
	private(set) var arrangement = JournalArrangement(viewings: [], hasMoreViewings: false, libraryEntries: [:], colorCount: 1)

	/// The index of each graph row.
	private(set) var graphRowIndices: [JournalGraphRow: Int] = [:]

	/// The lane colors of the current theme.
	private(set) var palette = JournalLanePalette.current

	/// The first day of the month the calendar shows.
	var calendarMonth = Calendar.current.date(from: Calendar.current.dateComponents([.year, .month], from: Date())) ?? Date()

	/// The day the calendar lists.
	var selectedDay = Calendar.current.startOfDay(for: Date())

	/// The identifiers of the entries and graph sessions showing their episodes.
	var expandedIDs: Set<String> = []

	/// Whether the calendar was moved to the latest day with viewings.
	private var hasPlacedCalendar = false

	/// Whether the calendar selects the latest day of its month once the month loads.
	private var isAwaitingMonthSelection = false

	/// Whether the calendar scrolls to its month once the months are shown.
	var needsCalendarPlacement = true

	/// Whether the months changed while the calendar was scrolling.
	var hasPendingCalendarMonths = false

	/// Whether the calendar shows posters beside a column of the selected day's entries.
	var isCalendarWide = false

	/// The constraints placing the day's entries below the month.
	var narrowCalendarConstraints: [NSLayoutConstraint] = []

	/// The constraints placing the day's entries in a column beside the month.
	var wideCalendarConstraints: [NSLayoutConstraint] = []

	/// The width of the column of the day's entries.
	private(set) lazy var dayColumnWidthConstraint = self.dayListContainerView.widthAnchor.constraint(equalToConstant: 0)

	/// The largest number of viewings the timeline loads.
	private static let timelineViewingLimit = 500

	/// The rows of the timeline, latest start first.
	var timelineRows: [JournalTimelineRow] = []

	/// The rows of the timeline by anime identifier.
	var timelineRowsByShowID: [String: JournalTimelineRow] = [:]

	/// The days of the timeline mapped to horizontal positions.
	var timelineScale: JournalTimelineScale?

	/// The horizontal position shared by the rows of the timeline.
	var timelineOffset: CGFloat = 0

	/// Whether the timeline was moved to today.
	var hasPlacedTimeline = false

	/// Whether the timeline slides to the visible rows once they are laid out.
	var needsTimelineReveal = false

	/// The vertical position of the content when the user last swiped the timeline sideways.
	var timelineManualScrollTop: CGFloat?

	/// Observes library changes to the ratings, favorites, and reviews shown in entries.
	private var libraryObserver: LocalLibraryEntryObserver?

	/// The weekday names kept above the calendar.
	let calendarWeekdaysView = JournalCalendarWeekdaysView()

	/// The panel of the selected day's entries above the calendar.
	let dayListContainerView = UIView()

	/// The line along the top of the day's entries.
	let dayListSeparatorView = UIView()

	/// The entries of the day selected in the calendar.
	private(set) lazy var dayListCollectionView: UICollectionView = {
		let layout = UICollectionViewCompositionalLayout { [weak self] sectionIndex, _ in
			self?.dayListSection(at: sectionIndex)
		}
		let collectionView = UICollectionView(frame: .zero, collectionViewLayout: layout)
		collectionView.backgroundColor = .clear
		collectionView.contentInsetAdjustmentBehavior = .never
		collectionView.automaticallyAdjustsScrollIndicatorInsets = false
		collectionView.alwaysBounceVertical = true
		collectionView.delegate = self
		collectionView.translatesAutoresizingMaskIntoConstraints = false
		return collectionView
	}()

	/// The message of a day without viewings.
	let dayListEmptyLabel = KSecondaryLabel()

	/// The distance of the day's entries from the top of the screen.
	private(set) lazy var dayListTopConstraint = self.dayListContainerView.topAnchor.constraint(equalTo: self.view.topAnchor)

	/// The month axis of the timeline.
	let timelineAxisView = JournalTimelineAxisView()

	var dataSource: UICollectionViewDiffableDataSource<SectionLayoutKind, ItemKind>!

	/// The entries of the day selected in the calendar.
	var dayListDataSource: UICollectionViewDiffableDataSource<SectionLayoutKind, ItemKind>!

	private var _prefersActivityIndicatorHidden = false {
		didSet {
			self.setNeedsActivityIndicatorAppearanceUpdate()
		}
	}

	override var prefersActivityIndicatorHidden: Bool {
		return self._prefersActivityIndicatorHidden
	}

	override var prefersRefreshControlDisabled: Bool {
		return self.viewMode == .calendar
	}

	// MARK: - View
	override func viewDidLoad() {
		super.viewDidLoad()

		switch self.scope {
		case .all:
			self.title = L10n.journal
			self.configureViewModeBarButtonItem()
		case .undated:
			self.title = L10n.journalLoggedWithoutDate
			self.viewMode = .list
		}

		self.configureOverlays()
		self.configureDataSource()
		self.observeLibraryChanges()
		self.updateOverlays()

		NotificationCenter.default.addObserver(self, selector: #selector(self.handleEpisodeWatchStatusDidSync(_:)), name: .KEpisodeWatchStatusDidSync, object: nil)

		Task { [weak self] in
			await self?.fetchNextPage()
		}
	}

	override func viewDidLayoutSubviews() {
		super.viewDidLayoutSubviews()

		// Keeps the overlays above newly added cells.
		for overlayView in [self.dayListContainerView, self.calendarWeekdaysView, self.timelineAxisView] where !overlayView.isHidden {
			self.view.bringSubviewToFront(overlayView)
		}

		if self.viewMode == .calendar {
			self.layoutCalendarInsets()
		}

		if self.viewMode == .timeline, let timelineScale = self.timelineScale, timelineScale != self.makeTimelineScale(for: self.timelineRows) {
			self.updateDataSource(animated: false)
		}
	}

	override func layoutContainerWidthDidChange() {
		super.layoutContainerWidthDidChange()
		self.updateCalendarWidth()
	}

	override func viewWillTransition(to size: CGSize, with coordinator: any UIViewControllerTransitionCoordinator) {
		super.viewWillTransition(to: size, with: coordinator)

		coordinator.animate(alongsideTransition: { [weak self] _ in
			self?.placeCalendarAfterResize()
		})
	}

	override func themeWillReload() {
		super.themeWillReload()

		self.palette = JournalLanePalette.current
		self.calendarWeekdaysView.applyTheme()
		self.dayListSeparatorView.backgroundColor = KThemePicker.separatorColorLight.colorValue
		self.rebuildTimeline()
		self.reconfigureVisibleItems()
	}

	// MARK: - Functions
	/// Shows the view mode menu in the navigation bar.
	private func configureViewModeBarButtonItem() {
		let actions = JournalViewMode.allCases.map { viewMode in
			UIAction(title: viewMode.title, image: viewMode.image, state: viewMode == self.viewMode ? .on : .off) { [weak self] _ in
				self?.setViewMode(viewMode)
			}
		}
		let undatedAction = UIAction(title: L10n.journalLoggedWithoutDate, image: UIImage(systemName: "clock.badge.questionmark")) { [weak self] _ in
			self?.showUndatedViewings()
		}
		let menu = UIMenu(title: L10n.journalView, children: [
			UIMenu(options: [.displayInline, .singleSelection], children: actions),
			UIMenu(options: .displayInline, children: [undatedAction])
		])

		self.navigationItem.rightBarButtonItem = UIBarButtonItem(title: L10n.journalView, image: self.viewMode.image, menu: menu)
	}

	/// Presents the viewings in the given view mode and remembers it.
	///
	/// - Parameter viewMode: The view mode to present the viewings in.
	private func setViewMode(_ viewMode: JournalViewMode) {
		guard viewMode != self.viewMode else { return }

		self.viewMode = viewMode
		UserSettings.set(viewMode.rawValue, forKey: .journalViewMode)
		self.configureViewModeBarButtonItem()
		self.setNeedsRefreshControlAppearanceUpdate()
		self.needsCalendarPlacement = true
		self.needsTimelineReveal = viewMode == .timeline
		self.updateOverlays()
		self.updateDataSource(animated: false)
		self.toggleEmptyDataView()

		if viewMode != .calendar {
			self.scrollToTop()
		}

		self.fetchForCurrentViewModeIfNeeded()
	}

	/// Adds the calendar overlays and the timeline axis above the content.
	private func configureOverlays() {
		self.configureCalendarOverlays()
		self.timelineAxisView.translatesAutoresizingMaskIntoConstraints = false
		self.timelineAxisView.layer.zPosition = 100
		self.view.addSubview(self.timelineAxisView)

		if #available(iOS 26.0, macOS 26.0, tvOS 26.0, visionOS 26.0, watchOS 26.0, *) {
			let interaction = UIScrollEdgeElementContainerInteraction()
			interaction.scrollView = self.collectionView
			interaction.edge = .top
			self.timelineAxisView.addInteraction(interaction)
		}

		NSLayoutConstraint.activate([
			self.timelineAxisView.topAnchor.constraint(equalTo: self.view.safeAreaLayoutGuide.topAnchor),
			self.timelineAxisView.leadingAnchor.constraint(equalTo: self.view.leadingAnchor),
			self.timelineAxisView.trailingAnchor.constraint(equalTo: self.view.trailingAnchor),
			self.timelineAxisView.heightAnchor.constraint(equalToConstant: JournalTimelineAxisView.height)
		])
	}

	/// Shows the overlays of the current view mode and keeps the content below them.
	private func updateOverlays() {
		let isCalendar = self.viewMode == .calendar
		let topInset: CGFloat

		switch self.viewMode {
		case .calendar:
			topInset = JournalCalendarWeekdaysView.height
		case .timeline:
			topInset = JournalTimelineAxisView.height
		case .list, .graph:
			topInset = 0
		}

		self.calendarWeekdaysView.isHidden = !isCalendar
		self.dayListContainerView.isHidden = !isCalendar
		self.timelineAxisView.isHidden = self.viewMode != .timeline
		self.collectionView.contentInset.top = topInset
		self.collectionView.contentInset.bottom = 0
		self.collectionView.verticalScrollIndicatorInsets.top = topInset
		self.collectionView.showsVerticalScrollIndicator = !isCalendar
		self.collectionView.scrollsToTop = !isCalendar
		self.dayListCollectionView.scrollsToTop = isCalendar

		if isCalendar {
			self.layoutCalendarInsets()
		}

		self.updateTimelineAxis()
	}

	/// Scrolls the content back to its start.
	private func scrollToTop() {
		self.collectionView.setContentOffset(CGPoint(x: 0, y: -self.collectionView.adjustedContentInset.top), animated: false)
	}

	override func configureEmptyDataView() {
		switch self.scope {
		case .all:
			self.emptyBackgroundView.configureImageView(image: UIImage(systemName: "book.closed") ?? UIImage())
			self.emptyBackgroundView.configureLabels(title: L10n.noJournalEntries, detail: L10n.noJournalEntriesDetail)
		case .undated:
			self.emptyBackgroundView.configureImageView(image: UIImage(systemName: "clock.badge.questionmark") ?? UIImage())
			self.emptyBackgroundView.configureLabels(title: L10n.noUndatedViewings, detail: L10n.noUndatedViewingsDetail)
		}

		self.collectionView.backgroundView?.alpha = 0
	}

	/// Fades the empty data view in or out according to the number of viewings.
	private func toggleEmptyDataView() {
		if self.hasFetchedFirstPage, self.viewings.isEmpty, self.viewMode != .calendar {
			self.collectionView.backgroundView?.animateFadeIn()
		} else {
			self.collectionView.backgroundView?.animateFadeOut()
		}
	}

	override func handleRefreshControl() {
		Task { [weak self] in
			await self?.reload()
			#if !targetEnvironment(macCatalyst)
			self?.refreshControl?.endRefreshing()
			#endif
		}
	}

	/// Fetches the viewings again from the first page.
	private func reload() async {
		self.viewings = []
		self.firstViewingIDs = [:]
		self.nextPageCursor = nil
		self.nextPageTask?.cancel()
		self.nextPageTask = nil
		self.hasFetchedFirstPage = false
		await self.fetchNextPage()
	}

	/// Returns a task fetching the page of viewings at the given cursor.
	///
	/// - Parameters:
	///    - cursor: The cursor of the page.
	///    - scope: The viewings the Journal shows.
	///
	/// - Returns: The task fetching the page.
	private static func viewingsPageTask(cursor: PageCursor?, scope: Scope) -> Task<ResourceCollection<EpisodeViewing>, Error> {
		Task {
			try await KService.episodeViewings().datePrecision(scope == .undated ? .unknown : nil).limit(100).cursor(cursor).response()
		}
	}

	/// The number of days, or anime in the undated scope, the loaded viewings fill.
	private var loadedGroupCount: Int {
		self.scope == .undated ? self.arrangement.undatedEntries.count : self.arrangement.days.count
	}

	/// Fetches the next page of viewings with their episodes.
	func fetchNextPage() async {
		guard !self.isFetchingPage, !self.hasFetchedFirstPage || self.nextPageCursor != nil else { return }
		self.isFetchingPage = true

		let previousGroupCount = self.loadedGroupCount
		var didFetchPage = false

		do {
			let pageTask = self.nextPageTask ?? Self.viewingsPageTask(cursor: self.nextPageCursor, scope: self.scope)
			self.nextPageTask = nil

			let response = try await pageTask.value
			let episodeIDs = Array(Set(response.data.compactMap { $0.relationships.episodes.data.first?.id }))
			let scope = self.scope
			self.nextPageTask = response.nextCursor.map { Self.viewingsPageTask(cursor: $0, scope: scope) }

			let missingEpisodeIDs = episodeIDs.filter { self.episodes[$0] == nil }

			// Undated viewings are never a first viewing.
			let firstViewingEpisodeIDs = self.scope == .undated ? [] : episodeIDs.filter { self.firstViewingIDs[$0] == nil }

			async let episodesFetch: Void = self.fetchEpisodes(missingEpisodeIDs)
			async let firstViewingsFetch: Void = self.fetchFirstViewings(of: firstViewingEpisodeIDs)
			_ = try await (episodesFetch, firstViewingsFetch)

			Task { [weak self] in
				await self?.fetchWatchStatuses(of: episodeIDs)
			}

			self.viewings.append(contentsOf: response.data.compactMap { self.makeViewing(from: $0) })
			self.nextPageCursor = response.nextCursor
			self.hasFetchedFirstPage = true
			didFetchPage = true
		} catch {
			self.nextPageTask?.cancel()
			self.nextPageTask = nil
			print(error.localizedDescription)
		}

		self.isFetchingPage = false
		self.rebuildTimeline()

		// The page only added viewings to groups already shown.
		if didFetchPage, self.nextPageCursor != nil, self.loadedGroupCount == previousGroupCount {
			await self.fetchNextPage()
			return
		}

		self._prefersActivityIndicatorHidden = true

		self.fetchForCurrentViewModeIfNeeded()
	}

	/// Fetches more viewings when the current view mode needs them.
	func fetchForCurrentViewModeIfNeeded() {
		guard self.hasFetchedFirstPage, self.nextPageCursor != nil, !self.isFetchingPage else { return }

		let needsMoreViewings: Bool
		switch self.viewMode {
		case .list, .graph:
			needsMoreViewings = false
		case .timeline:
			needsMoreViewings = self.viewings.count < Self.timelineViewingLimit
		case .calendar:
			needsMoreViewings = !self.isFullyLoaded(since: self.calendarMonth)
		}

		guard needsMoreViewings else { return }

		Task { [weak self] in
			await self?.fetchNextPage()
		}
	}

	/// Fetches the given episodes in concurrent batches.
	private func fetchEpisodes(_ episodeIDs: [KurozoraItemID]) async throws {
		let episodes = try await withThrowingTaskGroup(of: [Episode].self) { taskGroup in
			for batch in episodeIDs.chunked(into: 25) {
				taskGroup.addTask {
					try await KService.details(batch.map { EpisodeIdentity(id: $0) }).response().data
				}
			}

			var episodes: [Episode] = []
			for try await batchEpisodes in taskGroup {
				episodes.append(contentsOf: batchEpisodes)
			}
			return episodes
		}

		for episode in episodes {
			self.episodes[episode.id] = episode
		}
	}

	/// Fetches the watch status of the given episodes for their menus.
	private func fetchWatchStatuses(of episodeIDs: [KurozoraItemID]) async {
		guard let userID = User.current?.id else { return }
		let userIdentity = UserIdentity(id: userID)

		for batchIDs in episodeIDs.chunked(into: WatchedOverlayRequest.maximumEpisodeCount) {
			let requestedIDs = batchIDs.map(\.rawValue)

			do {
				let overlayResult = try await KService
					.watchedOverlay(forUser: userIdentity, episodes: batchIDs)
					.response(ifNoneMatch: WatchedStore.shared.etag(forRequestedIDs: requestedIDs))

				if case .modified(let response, let etag) = overlayResult {
					WatchedStore.shared.apply(response.data, requestedIDs: requestedIDs)
					WatchedStore.shared.setETag(etag, forRequestedIDs: requestedIDs)
				}
			} catch {
				print("watchedOverlay fetch failed: \(error.localizedDescription)")
			}
		}
	}

	/// Fetches every viewing of the given episodes to find which viewing came first.
	private func fetchFirstViewings(of episodeIDs: [KurozoraItemID]) async throws {
		guard !episodeIDs.isEmpty else { return }

		var viewings: [EpisodeViewing] = []
		var cursor: PageCursor?

		repeat {
			let response = try await KService.episodeViewings(for: episodeIDs).limit(100).cursor(cursor).response()
			viewings.append(contentsOf: response.data)
			cursor = response.nextCursor
		} while cursor != nil

		let viewingsByEpisode = Dictionary(grouping: viewings) { $0.relationships.episodes.data.first?.id }

		for episodeID in episodeIDs {
			let episodeViewings = viewingsByEpisode[episodeID] ?? []

			guard !episodeViewings.contains(where: { $0.attributes.datePrecision == .unknown }) else { continue }

			if let firstViewing = episodeViewings.min(by: { ($0.attributes.watchedAt ?? .distantFuture) < ($1.attributes.watchedAt ?? .distantFuture) }) {
				self.firstViewingIDs[episodeID] = firstViewing.id
			}
		}
	}

	/// Returns the Journal viewing of the given viewing.
	private func makeViewing(from viewing: EpisodeViewing) -> JournalViewing? {
		guard
			let episodeID = viewing.relationships.episodes.data.first?.id,
			let episode = self.episodes[episodeID],
			let showID = episode.relationships?.shows?.data.first?.id.rawValue
		else { return nil }

		let firstViewingID = self.firstViewingIDs[episodeID]

		return JournalViewing(
			id: viewing.id,
			episode: episode,
			showID: showID,
			watchedAt: viewing.attributes.datePrecision == .unknown ? nil : viewing.attributes.watchedAt,
			loggedAt: viewing.attributes.datePrecision == .unknown ? viewing.attributes.loggedAt : nil,
			isRewatch: firstViewingID != nil && firstViewingID != viewing.id,
			sourceString: viewing.sourceString
		)
	}

	/// Arranges the loaded viewings and shows them.
	private func rebuildTimeline() {
		self.arrangement = JournalArrangement(
			viewings: self.viewings,
			hasMoreViewings: self.nextPageCursor != nil,
			libraryEntries: self.libraryEntries(for: Set(self.viewings.map(\.showID))),
			colorCount: self.palette.colors.count
		)
		self.graphRowIndices = Dictionary(uniqueKeysWithValues: self.arrangement.graphRows.enumerated().map { ($1, $0) })

		if !self.hasPlacedCalendar, let latestDay = self.arrangement.days.first?.date {
			let calendar = Calendar.current
			self.calendarMonth = calendar.date(from: calendar.dateComponents([.year, .month], from: latestDay)) ?? latestDay
			self.selectedDay = latestDay
			self.hasPlacedCalendar = true
			self.needsCalendarPlacement = true
		}

		if self.isAwaitingMonthSelection, self.isFullyLoaded(since: self.calendarMonth) {
			self.isAwaitingMonthSelection = false
			self.selectedDay = self.latestDay(of: self.calendarMonth)
		}

		self.updateDataSource(animated: false)
		self.toggleEmptyDataView()
	}

	/// Returns the library details of the given anime.
	private func libraryEntries(for showIDs: Set<String>) -> [String: JournalLibraryEntry] {
		guard let userSlug = User.current?.attributes.slug else { return [:] }

		var libraryEntries: [String: JournalLibraryEntry] = [:]
		for showID in showIDs {
			guard let entry = LibraryStore.shared.entry(forTrackableID: showID, userSlug: userSlug, kind: .shows) else { continue }

			let reviewText = entry.review?.text?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
			libraryEntries[showID] = JournalLibraryEntry(
				title: entry.trackable?.title,
				posterURL: entry.trackable?.poster?.url,
				posterBackgroundColor: entry.trackable?.poster?.backgroundColor,
				status: entry.libraryStatus,
				startedAt: entry.startedAt,
				endedAt: entry.endedAt,
				episodeDuration: entry.trackable?.durationCount?.intValue,
				rating: entry.review?.score?.doubleValue,
				isFavorited: entry.isFavorited,
				hasReview: !reviewText.isEmpty
			)
		}

		return libraryEntries
	}

	/// Keeps the ratings, favorites, and reviews of the entries current.
	private func observeLibraryChanges() {
		guard let userSlug = User.current?.attributes.slug else { return }

		self.libraryObserver = LocalLibraryEntryObserver(
			matching: LocalLibraryEntryObserver.matches(userSlug: userSlug, kind: .shows),
			onChange: { [weak self] _ in
				self?.handleLibraryChange()
			},
			onRemove: { [weak self] _ in
				self?.handleLibraryChange()
			}
		)
	}

	/// Shows the latest library details in the entries.
	private func handleLibraryChange() {
		self.rebuildTimeline()
		self.reconfigureVisibleItems()
	}

	/// Shows the latest data in the visible cells.
	private func reconfigureVisibleItems() {
		let pairs: [(UICollectionView, UICollectionViewDiffableDataSource<SectionLayoutKind, ItemKind>?)] = [
			(self.collectionView, self.dataSource),
			(self.dayListCollectionView, self.dayListDataSource)
		]

		for (collectionView, dataSource) in pairs {
			guard let dataSource else { continue }

			let visibleItems = collectionView.indexPathsForVisibleItems.compactMap { dataSource.itemIdentifier(for: $0) }
			guard !visibleItems.isEmpty else { continue }

			var snapshot = dataSource.snapshot()
			snapshot.reconfigureItems(visibleItems)
			dataSource.apply(snapshot, animatingDifferences: false)
		}
	}

	// MARK: - Calendar
	/// Returns the first days of the months the calendar scrolls through, oldest first.
	func calendarMonths() -> [Date] {
		let calendar = Calendar.current
		let startOfMonth = { (date: Date) -> Date in
			calendar.date(from: calendar.dateComponents([.year, .month], from: date)) ?? date
		}
		let currentMonth = startOfMonth(Date())
		var oldestMonth = min(startOfMonth(self.arrangement.days.last?.date ?? Date()), self.calendarMonth)

		if self.arrangement.hasMoreViewings, let previousMonth = calendar.date(byAdding: .month, value: -1, to: oldestMonth) {
			oldestMonth = previousMonth
		}

		var months: [Date] = []
		var month = oldestMonth
		while month <= currentMonth {
			months.append(month)
			month = calendar.date(byAdding: .month, value: 1, to: month) ?? currentMonth.addingTimeInterval(1)
		}

		return months
	}

	/// Returns the days of the calendar grid of the given month.
	///
	/// - Parameter month: The first day of the month.
	///
	/// - Returns: The days of the grid in weeks.
	func calendarDays(of month: Date) -> [JournalCalendarDay] {
		let calendar = Calendar.current
		let leadingDayCount = (calendar.component(.weekday, from: month) - calendar.firstWeekday + 7) % 7
		let dayCount = JournalCalendarMonthCollectionViewCell.weekCount * 7
		guard let gridStart = calendar.date(byAdding: .day, value: -leadingDayCount, to: month) else { return [] }

		return (0 ..< dayCount).compactMap { offset in
			guard let date = calendar.date(byAdding: .day, value: offset, to: gridStart) else { return nil }

			let day = calendar.startOfDay(for: date)
			let journalDay = self.arrangement.days.first { $0.date == day }

			return JournalCalendarDay(
				date: day,
				isInMonth: calendar.isDate(day, equalTo: month, toGranularity: .month),
				episodeCount: journalDay?.episodeCount ?? 0,
				posters: self.isCalendarWide ? self.posters(of: journalDay?.entries ?? []) : []
			)
		}
	}

	/// Returns the posters of the anime of the given entries.
	///
	/// - Parameter entries: The entries of a day.
	///
	/// - Returns: The posters of the entries.
	private func posters(of entries: [JournalEntry]) -> [JournalCalendarPoster] {
		entries.map { entry in
			let presentation = self.presentation(ofShowID: entry.showID, viewings: entry.viewings)
			return JournalCalendarPoster(url: presentation.posterURL, backgroundColor: presentation.posterBackgroundColor)
		}
	}

	/// Returns the number of episodes and the watch time of the given month once it is fully loaded.
	func monthSummary(of month: Date) -> String {
		guard self.isFullyLoaded(since: month) else { return "" }

		let viewings = self.arrangement.days
			.filter { Calendar.current.isDate($0.date, equalTo: month, toGranularity: .month) }
			.flatMap(\.entries)
			.flatMap(\.viewings)

		return self.summary(of: viewings)
	}

	/// Returns whether every viewing since the given date is loaded.
	///
	/// - Parameter date: The earliest date of the viewings.
	///
	/// - Returns: Whether the viewings since the date are loaded.
	func isFullyLoaded(since date: Date) -> Bool {
		guard self.arrangement.hasMoreViewings else { return true }
		return self.viewings.compactMap { $0.watchedAt ?? $0.loggedAt }.min().map { $0 < date } ?? false
	}

	/// Lists the latest day with viewings of the month the calendar settled on.
	///
	/// - Parameter month: The first day of the month.
	func showCalendarMonth(_ month: Date) {
		self.calendarMonth = month
		self.selectedDay = self.latestDay(of: month)
		self.isAwaitingMonthSelection = !self.isFullyLoaded(since: month)

		self.reconfigureVisibleCalendarMonths()
		self.updateDayList()
		self.scrollDayListToTop()
		self.fetchForCurrentViewModeIfNeeded()
	}

	/// Returns the latest day with viewings of the given month.
	///
	/// - Parameter month: The first day of the month.
	///
	/// - Returns: The latest day with viewings, today, or the first day of the month.
	private func latestDay(of month: Date) -> Date {
		let calendar = Calendar.current

		if let latestDay = self.arrangement.days.first(where: { calendar.isDate($0.date, equalTo: month, toGranularity: .month) })?.date {
			return latestDay
		}

		return calendar.isDate(month, equalTo: Date(), toGranularity: .month) ? calendar.startOfDay(for: Date()) : month
	}

	/// Lists the entries of the given day under the calendar.
	///
	/// - Parameter day: The day to list.
	func selectCalendarDay(_ day: Date) {
		self.isAwaitingMonthSelection = false
		self.selectedDay = Calendar.current.startOfDay(for: day)
		self.reconfigureVisibleCalendarMonths()
		self.updateDayList()
		self.scrollDayListToTop()
	}

	/// Shows the first entries of the newly listed day.
	private func scrollDayListToTop() {
		self.dayListCollectionView.setContentOffset(CGPoint(x: 0, y: -self.dayListCollectionView.adjustedContentInset.top), animated: false)
	}

	// MARK: - Navigation
	/// Shows the details of the given anime.
	///
	/// - Parameter showID: The identifier of the anime.
	func showDetails(forShowID showID: String) {
		let showDetailsCollectionViewController = ShowDetailsCollectionViewController()(with: KurozoraItemID(showID))
		self.show(showDetailsCollectionViewController, sender: nil)
	}

	/// Shows the viewings logged without a date.
	private func showUndatedViewings() {
		let journalCollectionViewController = JournalCollectionViewController()
		journalCollectionViewController.scope = .undated
		self.show(journalCollectionViewController, sender: nil)
	}

	/// Returns the context menu of the given anime.
	///
	/// - Parameters:
	///    - showID: The identifier of the anime.
	///    - indexPath: The index path of the item the menu belongs to.
	///    - sourceView: The view presenting the menu's sheets.
	///
	/// - Returns: The context menu of the anime.
	func contextMenuConfiguration(forShowID showID: String, at indexPath: IndexPath?, sourceView: UIView?) -> UIContextMenuConfiguration? {
		let userInfo: [AnyHashable: Any]? = indexPath.map { ["indexPath": $0] }

		if let userSlug = User.current?.attributes.slug, let entry = LibraryStore.shared.entry(forTrackableID: showID, userSlug: userSlug, kind: .shows) {
			return entry.contextMenuConfiguration(in: self, userInfo: userInfo, sourceView: sourceView, barButtonItem: nil)
		}

		return UIContextMenuConfiguration(identifier: indexPath as NSCopying?, previewProvider: {
			ShowDetailsCollectionViewController()(with: KurozoraItemID(showID))
		}, actionProvider: nil)
	}

	// MARK: - Formatting
	/// Returns the name of the given day.
	///
	/// - Parameter date: The start of the day.
	///
	/// - Returns: The name of the day.
	func dayTitle(for date: Date) -> String {
		let calendar = Calendar.current

		if calendar.isDateInToday(date) || calendar.isDateInYesterday(date) {
			return Self.relativeDayFormatter.string(from: date)
		}

		if calendar.isDate(date, equalTo: Date(), toGranularity: .year) {
			return date.formatted(.dateTime.weekday(.wide).month(.wide).day())
		}

		return date.formatted(date: .complete, time: .omitted)
	}

	/// Returns the number of episodes and the watch time of the given viewings.
	///
	/// - Parameter viewings: The viewings to total.
	///
	/// - Returns: The totals of the viewings.
	func summary(of viewings: [JournalViewing]) -> String {
		var parts = [L10n.episodeCount(viewings.count)]

		let duration = self.arrangement.duration(of: viewings)
		if duration > 0, let durationString = Self.durationFormatter.string(from: duration) {
			parts.append(durationString)
		}

		return parts.joined(separator: " · ")
	}

	/// Returns the badges of the given session.
	///
	/// - Parameter session: The session to describe.
	///
	/// - Returns: The badges of the session.
	func badges(for session: JournalSession) -> [String] {
		self.badges(isStarted: session.isStarted, isCompleted: session.isCompleted, isRewatch: session.isRewatch)
	}

	/// Returns the badges of the given entry.
	///
	/// - Parameter entry: The entry to describe.
	///
	/// - Returns: The badges of the entry.
	func badges(for entry: JournalEntry) -> [String] {
		self.badges(isStarted: entry.isStarted, isCompleted: entry.isCompleted, isRewatch: entry.isRewatch)
	}

	/// Returns the badges of the given milestones.
	private func badges(isStarted: Bool, isCompleted: Bool, isRewatch: Bool) -> [String] {
		var badges: [String] = []
		if isStarted { badges.append(L10n.journalStarted) }
		if isCompleted { badges.append(L10n.journalCompleted) }
		if isRewatch { badges.append(L10n.viewingRewatch) }
		return badges
	}

	/// Returns the episode and title of the given viewing.
	///
	/// - Parameter viewing: The viewing to describe.
	///
	/// - Returns: The episode and title of the viewing.
	func episodeString(for viewing: JournalViewing) -> String {
		let attributes = viewing.episode.attributes
		return attributes.title.isEmpty ? attributes.seasonEpisodeString : "\(attributes.seasonEpisodeString) · \(attributes.title)"
	}

	/// Returns the time, source, and order of the given viewing.
	///
	/// - Parameter viewing: The viewing to describe.
	///
	/// - Returns: The time, source, and order of the viewing.
	func detailsString(for viewing: JournalViewing) -> String {
		var details: [String] = []
		if let watchedAt = viewing.watchedAt {
			details.append(watchedAt.formatted(date: .omitted, time: .shortened))
		} else if self.scope == .all {
			details.append(L10n.dateUnknown)
		}
		if let sourceString = viewing.sourceString {
			details.append(sourceString)
		}
		if viewing.isRewatch {
			details.append(L10n.viewingRewatch)
		}
		return details.joined(separator: " · ")
	}

	/// The formatter naming today and yesterday.
	private static let relativeDayFormatter: DateFormatter = {
		let formatter = DateFormatter()
		formatter.dateStyle = .full
		formatter.timeStyle = .none
		formatter.doesRelativeDateFormatting = true
		return formatter
	}()

	/// The formatter of watch time totals.
	private static let durationFormatter: DateComponentsFormatter = {
		let formatter = DateComponentsFormatter()
		formatter.allowedUnits = [.hour, .minute]
		formatter.unitsStyle = .short
		return formatter
	}()

	// MARK: - Notifications
	/// Fetches the viewings again once a watch status change reaches the server.
	@objc private func handleEpisodeWatchStatusDidSync(_ notification: NSNotification) {
		Task { [weak self] in
			await self?.reload()
		}
	}
}

// MARK: - Scope
extension JournalCollectionViewController {
	/// The sets of viewings a Journal can show.
	enum Scope {
		/// Every viewing.
		case all

		/// The viewings logged without a date.
		case undated
	}
}

// MARK: - SectionLayoutKind
extension JournalCollectionViewController {
	/// The set of available sections.
	enum SectionLayoutKind: nonisolated Hashable {
		/// A part of the entries of a day.
		case day(Date, part: Int)

		/// A part of the anime logged without a date.
		case undated(part: Int)

		/// A part of the rows of the graph.
		case graph(part: Int)

		/// The episodes of an expanded entry, graph session, or timeline row.
		case episodes(String)

		/// A part of the rows of the timeline.
		case timeline(part: Int)

		/// A month of the calendar.
		case calendarMonth(Date)

		/// A part of the entries of the day selected in the calendar.
		case calendarDay(part: Int)

		// MARK: - Properties
		/// The position of the section among the parts split by expanded episodes.
		var part: Int? {
			switch self {
			case .day(_, let part), .undated(let part), .graph(let part), .timeline(let part), .calendarDay(let part):
				return part
			case .episodes, .calendarMonth:
				return nil
			}
		}
	}
}

// MARK: - ItemKind
extension JournalCollectionViewController {
	/// The set of available items.
	enum ItemKind: nonisolated Hashable {
		/// The viewings of one anime on one day.
		case entry(JournalEntry)

		/// A viewing of an expanded entry.
		case episode(JournalViewing)

		/// A row of the graph.
		case graphRow(JournalGraphRow)

		/// A viewing of an expanded graph session.
		case graphEpisode(JournalViewing, session: JournalGraphRow)

		/// The row of an anime in the timeline by anime identifier.
		case timelineRow(String)

		/// A viewing of an expanded timeline row.
		case timelineEpisode(JournalViewing)

		/// The days of a month of the calendar.
		case calendarMonth(Date)
	}
}

// MARK: - ExpandableRow
extension JournalCollectionViewController {
	/// A row and the episodes it shows while expanded.
	struct ExpandableRow {
		/// The item of the row.
		let item: ItemKind

		/// The identifier of the row and the items of its shown episodes.
		let episodes: (id: String, items: [ItemKind])?
	}
}
