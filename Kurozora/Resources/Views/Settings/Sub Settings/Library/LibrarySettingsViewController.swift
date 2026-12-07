//
//  LibrarySettingsViewController.swift
//  Kurozora
//
//  Created by Khoren Katklian on 18/04/2025.
//  Copyright © 2025 Kurozora. All rights reserved.
//

import CoreData
import KurozoraKit
import UIKit

class LibrarySettingsViewController: SubSettingsViewController {
	// MARK: - Properties
	private var libraryKind: LibraryKind = UserSettings.libraryKind

	/// The most recent library sync timestamp for the signed-in user.
	private var lastSyncDate: Date?

	/// The signed-in user's library embeds.
	private var libraryEmbeds: [LibraryEmbed] = []

	// MARK: - Initializers
	init() {
		super.init(style: .insetGrouped)
		self.headerImage = .Icons.library
		self.headerTitle = L10n.library
		self.headerDescription = L10n.libraryHeaderDescription
	}

	@available(*, unavailable)
	required init?(coder: NSCoder) {
		fatalError("init(coder:) has not been implemented")
	}

	// MARK: - View
	override func viewDidLoad() {
		super.viewDidLoad()

		self.tableView.cellLayoutMarginsFollowReadableWidth = true
		self.tableView.estimatedSectionHeaderHeight = 0
		self.tableView.estimatedSectionFooterHeight = 0

		self.refreshLastSyncDate()
		NotificationCenter.default.addObserver(self, selector: #selector(self.handleLibrarySyncProgressDidChange), name: .KLibrarySyncProgressDidChange, object: nil)
	}

	override func viewWillAppear(_ animated: Bool) {
		super.viewWillAppear(animated)

		Task { [weak self] in
			guard let self = self else { return }
			await self.fetchLibraryEmbeds()
		}
	}

	// MARK: - Embeds
	/// Fetches the signed-in user's library embeds.
	private func fetchLibraryEmbeds() async {
		guard User.isSignedIn else { return }

		do {
			let libraryEmbeds = try await KService.libraryEmbeds().response().data
			let rowContents: ([LibraryEmbed]) -> [[String]] = { libraryEmbeds in
				libraryEmbeds.map { [$0.id.rawValue, $0.name, $0.websiteSummary] }
			}
			guard rowContents(libraryEmbeds) != rowContents(self.libraryEmbeds) else { return }

			self.libraryEmbeds = libraryEmbeds
			self.tableView.reloadSections(IndexSet([Section.embeds.rawValue + self.headerSectionOffset]), with: .none)
		} catch {
			print("----- Failed fetching library embeds: \(error.localizedDescription)")
		}
	}

	/// Removes the given embed.
	///
	/// - Parameter libraryEmbed: The embed to remove.
	///
	/// - Returns: Whether the embed was removed.
	private func removeEmbed(_ libraryEmbed: LibraryEmbed) async -> Bool {
		do {
			_ = try await KService.deleteLibraryEmbed(libraryEmbed).response()
		} catch let error as APIError {
			self.presentAlertController(title: L10n.error, message: error.message)
			return false
		} catch {
			self.presentAlertController(title: L10n.error, message: error.localizedDescription)
			return false
		}

		guard let index = self.libraryEmbeds.firstIndex(of: libraryEmbed) else { return true }

		self.libraryEmbeds.remove(at: index)
		self.tableView.deleteRows(at: [IndexPath(row: index, section: Section.embeds.rawValue + self.headerSectionOffset)], with: .automatic)
		return true
	}

	/// Adds an embed and opens its settings.
	private func addEmbed() {
		Task { [weak self] in
			guard let self = self else { return }
			guard await WorkflowController.shared.isSignedIn(on: self) else { return }

			do {
				guard let libraryEmbed = try await KService.addLibraryEmbed().response().data.first else { return }
				self.libraryEmbeds.append(libraryEmbed)
				self.tableView.insertRows(at: [IndexPath(row: self.libraryEmbeds.count - 1, section: Section.embeds.rawValue + self.headerSectionOffset)], with: .automatic)
				self.show(LibraryEmbedSettingsViewController(libraryEmbed: libraryEmbed), sender: nil)
			} catch let error as APIError {
				self.presentAlertController(title: L10n.error, message: error.message)
			} catch {
				self.presentAlertController(title: L10n.error, message: error.localizedDescription)
			}
		}
	}

	/// Returns the rows of the given section.
	///
	/// - Parameter section: The section whose rows to return.
	///
	/// - Returns: The rows of the section.
	private func rows(for section: Section) -> [Row] {
		switch section {
		case .sync, .sorting:
			return section.rows
		case .embeds:
			guard User.isSignedIn else { return [] }
			return self.libraryEmbeds.indices.map { Row.libraryEmbed($0) } + [.addEmbed]
		case .libraryData:
			guard User.isSignedIn else { return [] }
			return [.importLibrary, .deleteLibrary]
		}
	}

	// MARK: - Sync
	/// Refreshes the cached last sync date.
	private func refreshLastSyncDate() {
		guard let userSlug = User.current?.attributes.slug else {
			self.lastSyncDate = nil
			return
		}
		self.lastSyncDate = LocalSyncCursor.lastSyncedAt(forUserSlug: userSlug, in: PersistenceController.shared.viewContext)
	}

	/// Returns a sentence describing how recently the library synced.
	private func lastSyncSentence(for lastSyncDate: Date?) -> String {
		return LibrarySyncProgress.lastSyncSentence(for: lastSyncDate)
	}

	/// Reloads the sync section's rows.
	private func reloadSyncSection() {
		self.tableView.reloadSections(IndexSet([Section.sync.rawValue + self.headerSectionOffset]), with: .none)
	}

	/// Refreshes the sync section when sync progress changes.
	@objc private func handleLibrarySyncProgressDidChange() {
		Task { @MainActor [weak self] in
			guard let self = self else { return }
			self.refreshLastSyncDate()
			self.reloadSyncSection()
		}
	}

	/// Starts a library sync for the current user.
	private func syncNow() {
		guard !LibrarySyncProgress.shared.isSyncing, KNetworkManager.isConnected else { return }

		Task { [weak self] in
			guard let self = self else { return }
			guard await WorkflowController.shared.isSignedIn(on: self) else { return }
			guard let userSlug = User.current?.attributes.slug else { return }
			await LibrarySyncEngine.shared.syncAll(forUserSlug: userSlug)
		}
	}

	private func statusTitle(for status: LibraryStatus) -> String {
		return status.stringValue(for: self.libraryKind)
	}

	private func configureSortTypeButton(_ button: UIButton, status: LibraryStatus) {
		button.titleLabel?.numberOfLines = 0
		button.contentHorizontalAlignment = .trailing
		button.showsMenuAsPrimaryAction = true
		button.changesSelectionAsPrimaryAction = true
		self.populateSortActions(button, status: status)
	}

	private func saveSettings(_ dict: [Int: [Int: (Int, Int)]]) {
		let encoder = PropertyListEncoder()

		var rawDict: [Int: [Int: Int]] = [:]
		for (kind, statusMap) in dict {
			var encodedStatusMap: [Int: Int] = [:]

			for (status, (sortType, option)) in statusMap {
				let encoded = (sortType << 8) | option
				encodedStatusMap[status] = encoded
			}

			rawDict[kind] = encodedStatusMap
		}

		if let data = try? encoder.encode(rawDict) {
			UserSettings.set(data, forKey: .librarySortTypes)
		}
	}

	/// Builds and presents the sort types in an action sheet.
	fileprivate func populateSortActions(_ button: UIButton, status: LibraryStatus) {
		var menuItems: [UIMenuElement] = []

		let kind = self.libraryKind
		let currentSortTypeAndOption = UserSettings.librarySortTypes[kind]?[status]

		// Create default action
		let defaultSortingAction = UIAction(title: L10n.default) { [weak self] _ in
			guard let self = self else { return }

			var updated = UserSettings.librarySortTypes
			var statusDict = updated[kind] ?? [:]
			statusDict[status] = (.none, .none)
			updated[kind] = statusDict

			let converted: [Int: [Int: (Int, Int)]] = updated.reduce(into: [:]) { result, pair in
				let (kindKey, statusMap) = pair
				let kindRaw = kindKey.rawValue

				result[kindRaw] = statusMap.reduce(into: [:]) { statusResult, statusPair in
					let (statusKey, tuple) = statusPair
					statusResult[statusKey.rawValue] = (tuple.sortType.rawValue, tuple.sortOption.rawValue)
				}
			}

			self.saveSettings(converted)
		}

		let defaultSortingMenu = UIMenu(title: "", options: .displayInline, children: [defaultSortingAction])
		menuItems.append(defaultSortingMenu)

		// Create sorting action
		LibrarySortType.all.forEach { [weak self] sortType in
			guard let self = self else { return }
			var subMenuItems: [UIAction] = []
			let sortTypeSelected = currentSortTypeAndOption?.sortType == sortType

			for option in sortType.optionValue {
				let sortOptionSelected = currentSortTypeAndOption?.sortOption == option
				let actionIsOn = sortTypeSelected && sortOptionSelected

				let action = UIAction(title: option.stringValue, image: option.imageValue, state: actionIsOn ? .on : .off) { _ in
					var updated = UserSettings.librarySortTypes
					var statusDict = updated[kind] ?? [:]
					statusDict[status] = (sortType, option)
					updated[kind] = statusDict

					let converted: [Int: [Int: (Int, Int)]] = updated.reduce(into: [:]) { result, pair in
						let (kindKey, statusMap) = pair
						let kindRaw = kindKey.rawValue

						result[kindRaw] = statusMap.reduce(into: [:]) { statusResult, statusPair in
							let (statusKey, tuple) = statusPair
							statusResult[statusKey.rawValue] = (tuple.sortType.rawValue, tuple.sortOption.rawValue)
						}
					}

					self.saveSettings(converted)
				}

				subMenuItems.append(action)
			}

			let submenu = UIMenu(title: sortType.stringValue, image: sortType.imageValue, children: subMenuItems)
			menuItems.append(submenu)
		}

		button.menu = UIMenu(title: "", children: menuItems)
	}

	@objc private func libraryKindSegmentedControlDidChange(_ sender: UISegmentedControl) {
		guard let libraryKind = LibraryKind(rawValue: sender.selectedSegmentIndex) else { return }
		self.libraryKind = libraryKind

		self.tableView.reloadData()
	}
}

// MARK: - KTableViewDataSource
extension LibrarySettingsViewController {
	override func registerCells(for tableView: UITableView) -> [UITableViewCell.Type] {
		return super.registerCells(for: tableView) + [
			SettingsCell.self,
			SegmentedControlSettingsCell.self,
			MenuSettingsCell.self
		]
	}
}

// MARK: - UITableViewDataSource
extension LibrarySettingsViewController {
	override func numberOfSections(in tableView: UITableView) -> Int {
		return Section.allCases.count + self.headerSectionOffset
	}

	override func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int {
		guard let contentSection = self.contentSection(for: section),
			  let section = Section(rawValue: contentSection) else { return 1 }
		return self.rows(for: section).count
	}

	override func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
		if let headerCell = self.settingsHeaderCell(for: tableView, at: indexPath) {
			return headerCell
		}

		guard
			let contentSection = self.contentSection(for: indexPath.section),
			let section = Section(rawValue: contentSection),
			let row = self.rows(for: section)[safe: indexPath.row]
		else {
			return UITableViewCell()
		}

		switch row {
		case .libraryEmbed(let index):
			guard let cell = tableView.dequeueReusableCell(withIdentifier: SettingsCell.self, for: indexPath) else {
				fatalError("Cannot dequeue reusable cell with identifier \(SettingsCell.reuseID)")
			}
			let libraryEmbed = self.libraryEmbeds[safe: index]
			cell.configure(title: libraryEmbed?.name, detail: libraryEmbed?.websiteSummary)
			cell.chevronImageView?.isHidden = false
			return cell
		case .addEmbed:
			guard let cell = tableView.dequeueReusableCell(withIdentifier: SettingsCell.self, for: indexPath) else {
				fatalError("Cannot dequeue reusable cell with identifier \(SettingsCell.reuseID)")
			}
			cell.configure(title: L10n.addEmbed, isEnabled: KNetworkManager.isConnected)
			cell.isTitleTinted = true
			cell.chevronImageView?.isHidden = true
			return cell
		case .lastSyncDate:
			guard let cell = tableView.dequeueReusableCell(withIdentifier: SettingsCell.self, for: indexPath) else {
				fatalError("Cannot dequeue reusable cell with identifier \(SettingsCell.reuseID)")
			}
			cell.configure(title: self.lastSyncSentence(for: self.lastSyncDate))
			cell.primaryLabel?.theme_textColor = KThemePicker.textColor.rawValue
			cell.chevronImageView?.isHidden = true
			cell.contentView.alpha = 1.0
			return cell
		case .syncNow:
			guard let cell = tableView.dequeueReusableCell(withIdentifier: SettingsCell.self, for: indexPath) else {
				fatalError("Cannot dequeue reusable cell with identifier \(SettingsCell.reuseID)")
			}
			let isSyncing = LibrarySyncProgress.shared.isSyncing
			let isEnabled = !isSyncing && KNetworkManager.isConnected
			cell.configure(title: L10n.syncNow, detail: isSyncing ? L10n.syncingNow : nil)
			cell.isTitleTinted = true
			cell.chevronImageView?.isHidden = true
			cell.contentView.alpha = isEnabled ? 1.0 : 0.5
			return cell
		case .libraryKind:
			guard let cell = tableView.dequeueReusableCell(withIdentifier: SegmentedControlSettingsCell.self, for: indexPath) else {
				fatalError("Cannot dequeue reusable cell with identifier \(SegmentedControlSettingsCell.reuseID)")
			}
			let action = UIAction { [weak self] action in
				guard
					let self = self,
					let segmentedControl = action.sender as? UISegmentedControl
				else { return }
				self.libraryKindSegmentedControlDidChange(segmentedControl)
			}
			cell.configure(title: L10n.libraryType, segmentTitles: LibraryKind.allString, selectedSegmentIndex: self.libraryKind.rawValue, action: action)
			cell.separatorInset = UITableViewCell.hiddenSeparatorInset
			return cell
		case .status(let status):
			guard let cell = tableView.dequeueReusableCell(withIdentifier: MenuSettingsCell.self, for: indexPath) else {
				fatalError("Cannot dequeue reusable cell with identifier \(MenuSettingsCell.reuseID)")
			}
			cell.configure(title: self.statusTitle(for: status))
			self.configureSortTypeButton(cell.menuActionButton, status: status)
			return cell
		case .importLibrary, .deleteLibrary:
			guard let cell = tableView.dequeueReusableCell(withIdentifier: SettingsCell.self, for: indexPath) else {
				fatalError("Cannot dequeue reusable cell with identifier \(SettingsCell.reuseID)")
			}
			cell.configure(
				title: row == .importLibrary ? L10n.importLibrary : L10n.deleteLibrary,
				icon: row == .importLibrary ? .Icons.libraryArrowDownDocument : .Icons.libraryTrash,
				isEnabled: KNetworkManager.isConnected
			)
			cell.chevronImageView?.isHidden = false
			return cell
		}
	}

	override func tableView(_ tableView: UITableView, titleForHeaderInSection section: Int) -> String? {
		guard let contentSection = self.contentSection(for: section),
			  let section = Section(rawValue: contentSection) else { return nil }

		switch section {
		case .sync:
			return L10n.sync
		case .sorting:
			return L10n.defaultSorting
		case .embeds:
			return User.isSignedIn ? L10n.embeds : nil
		case .libraryData:
			return nil
		}
	}

	override func tableView(_ tableView: UITableView, titleForFooterInSection section: Int) -> String? {
		guard let contentSection = self.contentSection(for: section),
			  let section = Section(rawValue: contentSection) else { return nil }

		switch section {
		case .sync:
			return L10n.librarySyncFooterMessage
		case .sorting:
			return nil
		case .embeds:
			return User.isSignedIn ? L10n.libraryEmbedsFooter : nil
		case .libraryData:
			return nil
		}
	}
}

// MARK: - UITableViewDelegate
extension LibrarySettingsViewController {
	override func tableView(_ tableView: UITableView, didSelectRowAt indexPath: IndexPath) {
		tableView.deselectRow(at: indexPath, animated: true)

		guard
			let contentSection = self.contentSection(for: indexPath.section),
			let section = Section(rawValue: contentSection),
			let row = self.rows(for: section)[safe: indexPath.row]
		else { return }

		switch row {
		case .lastSyncDate, .libraryKind, .status:
			return
		case .syncNow:
			self.syncNow()
		case .libraryEmbed(let index):
			guard let libraryEmbed = self.libraryEmbeds[safe: index] else { return }
			self.show(LibraryEmbedSettingsViewController(libraryEmbed: libraryEmbed), sender: nil)
		case .addEmbed:
			guard KNetworkManager.isConnected else { return }
			self.addEmbed()
		case .importLibrary:
			guard KNetworkManager.isConnected else { return }
			self.show(LibraryImportTableViewController(), sender: nil)
		case .deleteLibrary:
			guard KNetworkManager.isConnected else { return }
			self.show(LibraryDeleteTableViewController(), sender: nil)
		}
	}

	override func tableView(_ tableView: UITableView, heightForHeaderInSection section: Int) -> CGFloat {
		guard
			let contentSection = self.contentSection(for: section),
			let section = Section(rawValue: contentSection),
			self.rows(for: section).isEmpty
		else { return super.tableView(tableView, heightForHeaderInSection: section) }

		return .leastNormalMagnitude
	}

	override func tableView(_ tableView: UITableView, heightForFooterInSection section: Int) -> CGFloat {
		guard
			let contentSection = self.contentSection(for: section),
			let librarySection = Section(rawValue: contentSection)
		else { return super.tableView(tableView, heightForFooterInSection: section) }

		if self.rows(for: librarySection).isEmpty {
			return .leastNormalMagnitude
		}
		if self.tableView(tableView, titleForFooterInSection: section) != nil {
			return UITableView.automaticDimension
		}

		return super.tableView(tableView, heightForFooterInSection: section)
	}

	override func tableView(_ tableView: UITableView, trailingSwipeActionsConfigurationForRowAt indexPath: IndexPath) -> UISwipeActionsConfiguration? {
		guard
			KNetworkManager.isConnected,
			let contentSection = self.contentSection(for: indexPath.section),
			let section = Section(rawValue: contentSection),
			let row = self.rows(for: section)[safe: indexPath.row]
		else { return nil }

		switch row {
		case .libraryEmbed(let index):
			guard let libraryEmbed = self.libraryEmbeds[safe: index] else { return nil }

			let removeAction = UIContextualAction(style: .destructive, title: L10n.remove) { [weak self] _, _, completionHandler in
				guard let self = self else {
					completionHandler(false)
					return
				}

				Task {
					completionHandler(await self.removeEmbed(libraryEmbed))
				}
			}

			return UISwipeActionsConfiguration(actions: [removeAction])
		case .lastSyncDate, .syncNow, .libraryKind, .status, .addEmbed, .importLibrary, .deleteLibrary:
			return nil
		}
	}
}

// MARK: - Sections and Rows
private extension LibrarySettingsViewController {
	enum Section: Int, CaseIterable {
		case libraryData = 0
		case sync = 1
		case sorting = 2
		case embeds = 3

		var rows: [Row] {
			switch self {
			case .embeds, .libraryData:
				return []
			case .sync:
				return [.lastSyncDate, .syncNow]
			case .sorting:
				return [
					.libraryKind,
					.status(.inProgress),
					.status(.planning),
					.status(.completed),
					.status(.onHold),
					.status(.dropped),
					.status(.interested),
					.status(.ignored)
				]
			}
		}
	}

	enum Row: Equatable {
		case lastSyncDate
		case syncNow
		case libraryKind
		case status(LibraryStatus)
		case libraryEmbed(Int)
		case addEmbed
		case importLibrary
		case deleteLibrary
	}
}
