//
//  JournalArrangement.swift
//  Kurozora
//
//  Created by Khoren Katklian on 22/11/2026.
//  Copyright © 2026 Kurozora. All rights reserved.
//

import KurozoraKit
import UIKit

/// A viewing of an episode as shown in the Journal.
nonisolated struct JournalViewing: Hashable {
	/// The identifier of the viewing.
	let id: KurozoraItemID

	/// The watched episode.
	let episode: Episode

	/// The identifier of the episode's anime.
	let showID: String

	/// The date the episode was watched.
	let watchedAt: Date?

	/// The date a viewing without a known date was logged.
	let loggedAt: Date?

	/// Whether the episode was watched before this viewing.
	let isRewatch: Bool

	/// The source of the viewing as shown to the user.
	let sourceString: String?

	static func == (lhs: JournalViewing, rhs: JournalViewing) -> Bool {
		lhs.id == rhs.id
	}

	func hash(into hasher: inout Hasher) {
		hasher.combine(self.id)
	}
}

/// The library details of an anime shown in the Journal.
struct JournalLibraryEntry {
	/// The title of the anime.
	let title: String?

	/// The address of the anime's poster.
	let posterURL: String?

	/// The background color of the anime's poster.
	let posterBackgroundColor: String?

	/// The anime's status in the user's library.
	let status: LibraryStatus

	/// The date the user started the anime.
	let startedAt: Date?

	/// The date the user finished the anime.
	let endedAt: Date?

	/// The duration of an episode in seconds.
	let episodeDuration: Int?

	/// The user's rating of the anime.
	let rating: Double?

	/// Whether the user favorited the anime.
	let isFavorited: Bool

	/// Whether the user wrote a review of the anime.
	let hasReview: Bool
}

/// Consecutive viewings of one anime.
nonisolated struct JournalSession: Hashable {
	/// The identifier of the session.
	let id: String

	/// The identifier of the anime.
	let showID: String

	/// The viewings of the session, oldest first.
	let viewings: [JournalViewing]

	/// Whether the viewings were marked together.
	let isBatch: Bool

	/// Whether the user started the anime in this session.
	var isStarted = false

	/// Whether the user finished the anime in this session.
	var isCompleted = false

	/// The date the session started.
	var startDate: Date {
		self.viewings.first?.watchedAt ?? .distantPast
	}

	/// Whether the session's viewings have a date.
	var isDated: Bool {
		self.viewings.first?.watchedAt != nil
	}

	/// Whether every viewing of the session is a rewatch.
	var isRewatch: Bool {
		self.viewings.allSatisfy(\.isRewatch)
	}

	static func == (lhs: JournalSession, rhs: JournalSession) -> Bool {
		lhs.id == rhs.id && lhs.isStarted == rhs.isStarted && lhs.isCompleted == rhs.isCompleted && lhs.viewings.count == rhs.viewings.count
	}

	func hash(into hasher: inout Hasher) {
		hasher.combine(self.id)
	}
}

/// The viewings of one anime on one day.
nonisolated struct JournalEntry: Hashable {
	/// The identifier of the entry.
	let id: String

	/// The identifier of the anime.
	let showID: String

	/// The viewings of the entry, oldest first.
	let viewings: [JournalViewing]

	/// Whether the viewings were marked together.
	let isBatch: Bool

	/// Whether the user started the anime on this day.
	let isStarted: Bool

	/// Whether the user finished the anime on this day.
	let isCompleted: Bool

	/// Whether every viewing of the entry is a rewatch.
	var isRewatch: Bool {
		self.viewings.allSatisfy(\.isRewatch)
	}

	static func == (lhs: JournalEntry, rhs: JournalEntry) -> Bool {
		lhs.id == rhs.id && lhs.isStarted == rhs.isStarted && lhs.isCompleted == rhs.isCompleted && lhs.viewings.count == rhs.viewings.count
	}

	func hash(into hasher: inout Hasher) {
		hasher.combine(self.id)
	}
}

/// An anime the user watched.
struct JournalSeries {
	/// The identifier of the anime.
	let showID: String

	/// The title of the anime.
	let title: String

	/// The address of the anime's poster.
	let posterURL: String?

	/// The background color of the anime's poster.
	let posterBackgroundColor: String?

	/// The date the user started the anime.
	let startDate: Date

	/// The date the user finished the anime.
	let endDate: Date?

	/// The date of the user's latest viewing of the anime.
	let lastActivity: Date

	/// Whether the user finished the anime.
	let isCompleted: Bool

	/// Whether the user is still watching the anime.
	let isOngoing: Bool

	/// The number of episodes watched for the first time.
	let firstWatchEpisodeCount: Int

	/// The lane of the anime in the graph.
	var lane = 0

	/// The index of the anime's lane color.
	var colorIndex = 0
}

/// A day of the user's Journal.
nonisolated struct JournalDay: Hashable {
	/// The start of the day.
	let date: Date

	/// The sessions of the day, newest first.
	let sessions: [JournalSession]

	/// The entries of the day.
	let entries: [JournalEntry]

	/// The number of episodes listed on the day.
	var episodeCount: Int {
		self.entries.reduce(0) { $0 + $1.viewings.count }
	}
}

/// A row of the Journal graph.
nonisolated enum JournalGraphRow: Hashable {
	/// The heading of a day.
	case day(Date)

	/// A session of a day.
	case session(JournalSession)
}

/// A lane passing through a graph row.
nonisolated struct JournalLaneSegment: Hashable {
	/// The style of a lane segment.
	enum Style: Hashable {
		/// A solid line.
		case solid

		/// A dashed line.
		case dashed
	}

	/// The lane of the segment.
	let lane: Int

	/// The index of the lane color.
	let colorIndex: Int

	/// The style of the upper half of the row.
	let top: Style?

	/// The style of the lower half of the row.
	let bottom: Style?
}

/// A node marking a session on its lane.
nonisolated struct JournalLaneNode: Hashable {
	/// The kind of a lane node.
	enum Kind: Hashable {
		/// A session of the anime.
		case watched

		/// The session the user started the anime in.
		case started

		/// The session the user finished the anime in.
		case completed

		/// A rewatch after finishing the anime.
		case rewatch
	}

	/// The lane of the node.
	let lane: Int

	/// The index of the lane color.
	let colorIndex: Int

	/// The kind of the node.
	let kind: Kind
}

/// The user's viewings arranged by day, month, session, and anime.
struct JournalArrangement {
	// MARK: - Properties
	/// The days with viewings, newest first.
	private(set) var days: [JournalDay] = []

	/// The undated viewings, one entry per anime, latest logged first.
	private(set) var undatedEntries: [JournalEntry] = []

	/// The anime with dated viewings by identifier.
	private(set) var series: [String: JournalSeries] = [:]

	/// The rows of the graph, newest first.
	private(set) var graphRows: [JournalGraphRow] = []

	/// The number of lanes in the graph.
	private(set) var laneCount = 0

	/// Whether older viewings remain to be loaded.
	let hasMoreViewings: Bool

	/// The time without viewings after which an unfinished anime stops counting as ongoing.
	private static let ongoingInterval: TimeInterval = 30 * 24 * 60 * 60

	/// The library details of each anime by identifier.
	private let libraryEntries: [String: JournalLibraryEntry]

	/// The lane spans of each anime in graph row indices.
	private var laneSpans: [String: LaneSpan] = [:]

	// MARK: - Initializers
	/// Creates the arrangement of the given viewings.
	///
	/// - Parameters:
	///    - viewings: The loaded viewings, newest first.
	///    - hasMoreViewings: Whether older viewings remain to be loaded.
	///    - libraryEntries: The library details of each anime by identifier.
	///    - colorCount: The number of lane colors.
	///    - calendar: The calendar that defines days.
	init(viewings: [JournalViewing], hasMoreViewings: Bool, libraryEntries: [String: JournalLibraryEntry], colorCount: Int, calendar: Calendar = .current) {
		self.libraryEntries = libraryEntries
		self.hasMoreViewings = hasMoreViewings

		let datedViewings = viewings.filter { $0.watchedAt != nil }.sorted(by: Self.isWatchedBefore)
		let undatedViewings = viewings.filter { $0.watchedAt == nil }
		var sessions = Self.sessions(from: datedViewings, calendar: calendar)
		var loggedViewings = undatedViewings.filter { $0.loggedAt != nil }

		// The next page can add viewings to the oldest day.
		if hasMoreViewings, let oldestDate = viewings.compactMap({ $0.watchedAt ?? $0.loggedAt }).min() {
			let oldestDay = calendar.startOfDay(for: oldestDate)
			sessions.removeAll { calendar.startOfDay(for: $0.startDate) == oldestDay }
			loggedViewings.removeAll { $0.loggedAt.map { calendar.startOfDay(for: $0) } == oldestDay }
		}

		let oldestLoadedDate = sessions.first?.startDate ?? .distantFuture

		self.series = self.makeSeries(from: sessions, oldestLoadedDate: oldestLoadedDate, hasMoreViewings: hasMoreViewings, sessions: &sessions)

		let sessionsByDay = Dictionary(grouping: sessions) { calendar.startOfDay(for: $0.startDate) }
		let loggedViewingsByDay = Dictionary(grouping: loggedViewings) { calendar.startOfDay(for: $0.loggedAt ?? .distantPast) }

		self.days = Set(sessionsByDay.keys).union(loggedViewingsByDay.keys)
			.map { date in
				let daySessions = (sessionsByDay[date] ?? []).sorted { $0.startDate > $1.startDate }
				let loggedEntries = Self.undatedEntries(from: loggedViewingsByDay[date] ?? [], idPrefix: "undated-\(Int(date.timeIntervalSince1970))")
				return JournalDay(date: date, sessions: daySessions, entries: Self.entries(from: daySessions, on: date) + loggedEntries)
			}
			.sorted { $0.date > $1.date }
		self.undatedEntries = Self.undatedEntries(from: undatedViewings, idPrefix: "undated")
		self.graphRows = self.days.filter { !$0.sessions.isEmpty }.flatMap { day in
			[.day(day.date)] + day.sessions.map { .session($0) }
		}

		self.measureLaneSpans()
		self.assignLanes()
		self.assignColors(colorCount: colorCount)
	}

	// MARK: - Functions
	/// Returns the sessions of the given day.
	///
	/// - Parameter date: The start of the day.
	///
	/// - Returns: The sessions of the day, newest first.
	func sessions(on date: Date) -> [JournalSession] {
		self.days.first { $0.date == date }?.sessions ?? []
	}

	/// Returns the entries of the given day.
	///
	/// - Parameter date: The start of the day.
	///
	/// - Returns: The entries of the day, latest viewing first.
	func entries(on date: Date) -> [JournalEntry] {
		self.days.first { $0.date == date }?.entries ?? []
	}

	/// Returns the library details of the given anime.
	///
	/// - Parameter showID: The identifier of the anime.
	///
	/// - Returns: The library details of the anime.
	func libraryEntry(for showID: String) -> JournalLibraryEntry? {
		self.libraryEntries[showID]
	}

	/// Returns the total watch time of the given viewings.
	///
	/// - Parameter viewings: The viewings to total.
	///
	/// - Returns: The total watch time of the viewings.
	func duration(of viewings: [JournalViewing]) -> TimeInterval {
		viewings.reduce(0) { total, viewing in
			total + TimeInterval(self.libraryEntries[viewing.showID]?.episodeDuration ?? 0)
		}
	}

	/// Returns the lanes passing through the graph row at the given index.
	///
	/// - Parameter index: The index of the graph row.
	///
	/// - Returns: The lanes passing through the row.
	func laneSegments(at index: Int) -> [JournalLaneSegment] {
		self.laneSpans.compactMap { showID, span in
			guard let series = self.series[showID], span.top <= index, index <= span.bottom else { return nil }

			let isDashedAbove = span.dashedTop != nil && index <= span.solidTop
			let isDashedBelow = span.dashedTop != nil && index < span.solidTop
			let top: JournalLaneSegment.Style? = span.top < index ? (isDashedAbove ? .dashed : .solid) : nil
			let bottom: JournalLaneSegment.Style? = index < span.bottom ? (isDashedBelow ? .dashed : .solid) : nil

			guard top != nil || bottom != nil else { return nil }

			return JournalLaneSegment(lane: series.lane, colorIndex: series.colorIndex, top: top, bottom: bottom)
		}
	}

	/// Returns the node of the graph row at the given index.
	///
	/// - Parameter index: The index of the graph row.
	///
	/// - Returns: The node of the row.
	func node(at index: Int) -> JournalLaneNode? {
		guard case .session(let session) = self.graphRows[safe: index], let series = self.series[session.showID] else { return nil }

		let kind: JournalLaneNode.Kind
		if session.isCompleted {
			kind = .completed
		} else if session.isStarted {
			kind = .started
		} else if session.isRewatch, series.isCompleted {
			kind = .rewatch
		} else {
			kind = .watched
		}

		return JournalLaneNode(lane: series.lane, colorIndex: series.colorIndex, kind: kind)
	}

	/// Returns whether the first viewing comes before the second in watch order.
	private static func isWatchedBefore(_ first: JournalViewing, _ second: JournalViewing) -> Bool {
		let firstDate = first.watchedAt ?? .distantPast
		let secondDate = second.watchedAt ?? .distantPast

		if firstDate != secondDate {
			return firstDate < secondDate
		}

		if first.showID != second.showID {
			return first.showID < second.showID
		}

		let firstAttributes = first.episode.attributes
		let secondAttributes = second.episode.attributes
		return (firstAttributes.seasonNumber, firstAttributes.number) < (secondAttributes.seasonNumber, secondAttributes.number)
	}

	/// Groups consecutive viewings of the same anime on the same day into sessions.
	private static func sessions(from viewings: [JournalViewing], calendar: Calendar) -> [JournalSession] {
		var groups: [[JournalViewing]] = []

		for viewing in viewings {
			if let previous = groups.last?.last, previous.showID == viewing.showID, let previousDate = previous.watchedAt, let date = viewing.watchedAt, calendar.isDate(previousDate, inSameDayAs: date) {
				groups[groups.count - 1].append(viewing)
			} else {
				groups.append([viewing])
			}
		}

		return groups.map { viewings in
			let isBatch = viewings.count > 1 && Set(viewings.compactMap(\.watchedAt)).count == 1
			return JournalSession(id: "session-\(viewings[0].id.rawValue)", showID: viewings[0].showID, viewings: viewings, isBatch: isBatch)
		}
	}

	/// Groups the sessions of a day by anime.
	private static func entries(from sessions: [JournalSession], on date: Date) -> [JournalEntry] {
		var showIDs: [String] = []
		var sessionsByShow: [String: [JournalSession]] = [:]

		for session in sessions {
			if sessionsByShow[session.showID] == nil {
				showIDs.append(session.showID)
			}
			sessionsByShow[session.showID, default: []].append(session)
		}

		return showIDs.map { showID in
			let showSessions = (sessionsByShow[showID] ?? []).sorted { $0.startDate < $1.startDate }
			let viewings = showSessions.flatMap(\.viewings)

			return JournalEntry(
				id: "entry-\(Int(date.timeIntervalSince1970))-\(showID)",
				showID: showID,
				viewings: viewings,
				isBatch: viewings.count > 1 && Set(viewings.compactMap(\.watchedAt)).count == 1,
				isStarted: showSessions.contains(where: \.isStarted),
				isCompleted: showSessions.contains(where: \.isCompleted)
			)
		}
	}

	/// Groups undated viewings by anime, latest logged first.
	private static func undatedEntries(from viewings: [JournalViewing], idPrefix: String) -> [JournalEntry] {
		Dictionary(grouping: viewings, by: \.showID)
			.map { showID, viewings in
				let latestLoggedAt = viewings.compactMap(\.loggedAt).max() ?? .distantPast
				let viewings = viewings.sorted { $0.episode.attributes.numberTotal < $1.episode.attributes.numberTotal }
				let entry = JournalEntry(id: "\(idPrefix)-\(showID)", showID: showID, viewings: viewings, isBatch: false, isStarted: false, isCompleted: false)
				return (latestLoggedAt: latestLoggedAt, entry: entry)
			}
			.sorted { ($1.latestLoggedAt, $0.entry.showID) < ($0.latestLoggedAt, $1.entry.showID) }
			.map(\.entry)
	}

	/// Builds the anime of the given sessions and marks the sessions that start and finish each.
	private func makeSeries(from sessions: [JournalSession], oldestLoadedDate: Date, hasMoreViewings: Bool, sessions markedSessions: inout [JournalSession]) -> [String: JournalSeries] {
		var series: [String: JournalSeries] = [:]

		for (showID, showSessions) in Dictionary(grouping: sessions, by: \.showID) {
			let firstWatchSessions = showSessions.filter { !$0.isRewatch }.sorted { $0.startDate < $1.startDate }
			let libraryEntry = self.libraryEntries[showID]
			let firstViewing = showSessions.first?.viewings.first
			let isCompleted = libraryEntry?.status == .completed
			let earliestFirstWatch = firstWatchSessions.first?.startDate ?? showSessions.map(\.startDate).min() ?? oldestLoadedDate
			let latestFirstWatch = firstWatchSessions.last?.startDate
			let isStartLoaded = !hasMoreViewings || (libraryEntry?.startedAt.map { $0 >= oldestLoadedDate } ?? false)
			let lastActivity = showSessions.map(\.startDate).max() ?? earliestFirstWatch
			let isOngoing = !isCompleted && lastActivity >= Date().addingTimeInterval(-Self.ongoingInterval)

			if isStartLoaded, let startSession = firstWatchSessions.first, let index = markedSessions.firstIndex(where: { $0.id == startSession.id }) {
				markedSessions[index].isStarted = true
			}

			if isCompleted, let completionSession = firstWatchSessions.last, let index = markedSessions.firstIndex(where: { $0.id == completionSession.id }) {
				markedSessions[index].isCompleted = true
			}

			series[showID] = JournalSeries(
				showID: showID,
				title: libraryEntry?.title.flatMap { $0.isEmpty ? nil : $0 } ?? firstViewing?.episode.attributes.showTitle ?? "",
				posterURL: libraryEntry?.posterURL ?? firstViewing?.episode.attributes.poster?.url,
				posterBackgroundColor: libraryEntry?.posterBackgroundColor ?? firstViewing?.episode.attributes.poster?.backgroundColor,
				startDate: min(libraryEntry?.startedAt ?? earliestFirstWatch, earliestFirstWatch),
				endDate: isCompleted ? (latestFirstWatch ?? libraryEntry?.endedAt) : (isOngoing ? nil : lastActivity),
				lastActivity: lastActivity,
				isCompleted: isCompleted,
				isOngoing: isOngoing,
				firstWatchEpisodeCount: firstWatchSessions.reduce(0) { $0 + $1.viewings.count }
			)
		}

		return series
	}

	/// Gives each anime the lowest lane free for its rows, from the top of the graph down.
	private mutating func assignLanes() {
		let ordered = self.laneSpans.sorted { ($0.value.top, $0.value.bottom, $0.key) < ($1.value.top, $1.value.bottom, $1.key) }
		var laneBottoms: [Int] = []

		for (showID, span) in ordered {
			let lane = laneBottoms.firstIndex { $0 < span.top } ?? laneBottoms.count

			if lane == laneBottoms.count {
				laneBottoms.append(span.bottom)
			} else {
				laneBottoms[lane] = span.bottom
			}

			self.series[showID]?.lane = lane
		}

		self.laneCount = laneBottoms.count
	}

	/// Gives each anime the first color unused by anime within 30 days of it, newest first.
	private mutating func assignColors(colorCount: Int) {
		let padding: TimeInterval = 30 * 24 * 60 * 60
		let ordered = self.series.values.sorted { ($1.lastActivity, $0.showID) < ($0.lastActivity, $1.showID) }
		var colored: [JournalSeries] = []

		for series in ordered {
			let end = self.laneEnd(of: series).addingTimeInterval(padding)
			let takenColors = Set(colored.filter { other in
				other.startDate.addingTimeInterval(-padding) <= end && series.startDate.addingTimeInterval(-padding) <= self.laneEnd(of: other)
			}.map(\.colorIndex))
			let colorIndex = (0 ..< max(colorCount, 1)).first { !takenColors.contains($0) } ?? colored.count % max(colorCount, 1)

			self.series[series.showID]?.colorIndex = colorIndex
			var coloredSeries = series
			coloredSeries.colorIndex = colorIndex
			colored.append(coloredSeries)
		}
	}

	/// Returns the date the lane of the given anime ends.
	private func laneEnd(of series: JournalSeries) -> Date {
		series.isOngoing ? .distantFuture : series.lastActivity
	}

	/// Measures where each anime's lane starts and ends in the graph rows.
	private mutating func measureLaneSpans() {
		let lastIndex = self.graphRows.count
		var rowIndices: [String: [(index: Int, isRewatch: Bool)]] = [:]

		for (index, row) in self.graphRows.enumerated() {
			guard case .session(let session) = row else { continue }
			rowIndices[session.showID, default: []].append((index, session.isRewatch))
		}

		for (showID, rows) in rowIndices {
			guard let series = self.series[showID] else { continue }

			let rowIndexes = rows.map(\.index)
			let firstWatchRows = rows.filter { !$0.isRewatch }.map(\.index)
			let startRow = self.graphRows.firstIndex { row in
				guard case .session(let session) = row else { return false }
				return session.showID == showID && session.isStarted
			}
			let bottom = startRow ?? rowIndexes.max() ?? lastIndex
			let span: LaneSpan

			if series.isCompleted {
				let solidTop = firstWatchRows.min() ?? lastIndex
				let rewatchTop = rows.filter { $0.isRewatch && $0.index < solidTop }.map(\.index).min()
				span = LaneSpan(top: rewatchTop ?? solidTop, solidTop: solidTop, dashedTop: rewatchTop, bottom: max(bottom, rewatchTop ?? solidTop))
			} else {
				let top = series.isOngoing ? -1 : (rowIndexes.min() ?? lastIndex)
				span = LaneSpan(top: top, solidTop: top, dashedTop: nil, bottom: max(bottom, top))
			}

			self.laneSpans[showID] = span
		}
	}
}

// MARK: - LaneSpan
private extension JournalArrangement {
	/// The rows an anime's lane spans in the graph.
	struct LaneSpan {
		/// The index of the row the lane starts at.
		let top: Int

		/// The index of the row the solid part of the lane starts at.
		let solidTop: Int

		/// The index of the row the dashed rewatch part starts at.
		let dashedTop: Int?

		/// The index of the row the lane ends at.
		let bottom: Int
	}
}
