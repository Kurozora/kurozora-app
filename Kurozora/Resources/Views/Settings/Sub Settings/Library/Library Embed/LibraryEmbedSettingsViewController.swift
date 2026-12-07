//
//  LibraryEmbedSettingsViewController.swift
//  Kurozora
//
//  Created by Khoren Katklian on 09/12/2026.
//  Copyright © 2026 Kurozora. All rights reserved.
//

import KurozoraKit
import UIKit

class LibraryEmbedSettingsViewController: SubSettingsViewController {
	// MARK: - Properties
	/// The embed being edited.
	private var libraryEmbed: LibraryEmbed

	/// The format being previewed and shared.
	private var format: Format = .embed

	/// The website being typed into the add website row.
	private var newWebsite = ""

	/// The cell styles an embed can use.
	private let cellStyles: [LibraryCellStyle] = [.detailed, .compact, .list]

	/// The most websites an embed can be shown on.
	private let maximumWebsites = 10

	/// The most titles an embed shows.
	private let maximumTitles = 24

	/// The most columns the image can have in the grid layout with the embed's cell style.
	private var imageColumnLimit: Int {
		return LibraryCellStyle(rawValue: self.libraryEmbed.attributes.cellStyle) == .compact ? 8 : 4
	}

	/// The number of columns the image has when its columns are automatic.
	private var automaticImageColumnCount: Int {
		return LibraryCellStyle(rawValue: self.libraryEmbed.attributes.cellStyle) == .compact ? 6 : 2
	}

	/// The codes of the format being shared, with the name of each.
	private var codes: [(format: String, code: String)] {
		let attributes = self.libraryEmbed.attributes

		switch self.format {
		case .embed:
			return [
				(L10n.embedCode, attributes.embedCode),
				(L10n.link, attributes.embedURL),
				(L10n.json, attributes.jsonURL)
			]
		case .image:
			return self.libraryEmbed.imageCodes
		}
	}

	// MARK: - Initializers
	init(libraryEmbed: LibraryEmbed) {
		self.libraryEmbed = libraryEmbed
		super.init(style: .insetGrouped)
		self.title = L10n.embed
	}

	@available(*, unavailable)
	required init?(coder: NSCoder) {
		fatalError("init(coder:) has not been implemented")
	}

	// MARK: - View
	override func viewDidLoad() {
		super.viewDidLoad()

		self.tableView.cellLayoutMarginsFollowReadableWidth = true
		self.tableView.keyboardDismissMode = .interactive
		self.tableView.estimatedSectionHeaderHeight = 0
		self.tableView.estimatedSectionFooterHeight = 0
	}

	// MARK: - Functions
	/// Returns the rows of the given section.
	///
	/// - Parameter section: The section whose rows to return.
	///
	/// - Returns: The rows of the section.
	private func rows(for section: Section) -> [Row] {
		let attributes = self.libraryEmbed.attributes

		switch section {
		case .format:
			return [.format, .preview] + self.codes.indices.map { Row.code(self.format, $0) }
		case .list:
			return [.libraryKind, .status, .sort, .titleCount]
		case .display:
			var rows: [Row] = [.layout, .cellStyle]

			if self.format == .image && attributes.layout == .grid {
				rows.append(.imageColumnCount)
			}

			rows += [.showsHeader, .showsFullTitles]

			if attributes.kind == .shows {
				rows.append(.showsProgress)
			}

			return rows + [.showsRating, .hasAutomaticHeight]
		case .appearance:
			return [.themes, .appearance, .hasTransparentBackground]
		case .websites:
			let rows = attributes.websites.map { Row.website($0) }
			return attributes.websites.count < self.maximumWebsites ? rows + [.addWebsite] : rows
		case .removeEmbed:
			return [.removeEmbed]
		}
	}

	/// Returns the footer of the given section.
	///
	/// - Parameter section: The section whose footer to return.
	///
	/// - Returns: The footer of the section.
	private func footer(for section: Section) -> String? {
		let attributes = self.libraryEmbed.attributes

		switch section {
		case .format:
			return self.format == .embed ? "\(L10n.embedFooter) \(L10n.embedJSONFooter)" : L10n.embedImageFooter
		case .list, .removeEmbed:
			return nil
		case .display:
			return L10n.automaticHeightFooter
		case .appearance:
			let origin = self.libraryEmbed.previewBaseURL.flatMap { url -> String? in
				guard let scheme = url.scheme, let host = url.host else { return nil }
				return "\(scheme)://\(host)"
			} ?? ""
			return "\(L10n.embedThemesFooter)\n\n\(L10n.embedAppearanceMessage) iframe.contentWindow.postMessage({ appearance: 'dark' }, '\(origin)')"
		case .websites:
			return attributes.websites.isEmpty ? L10n.addWebsiteFooter : L10n.embedWebsitesFooter
		}
	}

	/// Shows the given embed and updates the rows that changed.
	///
	/// - Parameter libraryEmbed: The embed to show.
	private func setLibraryEmbed(_ libraryEmbed: LibraryEmbed) {
		let previousRows = Section.allCases.map { self.rows(for: $0) }
		self.libraryEmbed = libraryEmbed
		self.applyRowChanges(from: previousRows)
	}

	/// Shows the given format and updates the rows that changed.
	///
	/// - Parameter format: The format to show.
	private func setFormat(_ format: Format) {
		guard format != self.format else { return }

		let previousRows = Section.allCases.map { self.rows(for: $0) }
		self.format = format
		self.applyRowChanges(from: previousRows)
	}

	/// Inserts, deletes and reconfigures the rows that differ from the given rows.
	///
	/// - Parameter previousRows: The rows of each section before the change.
	private func applyRowChanges(from previousRows: [[Row]]) {
		var deletedIndexPaths: [IndexPath] = []
		var insertedIndexPaths: [IndexPath] = []
		var keptIndexPaths: [IndexPath] = []

		for section in Section.allCases {
			let rows = self.rows(for: section)
			let sectionPreviousRows = previousRows[section.rawValue]

			for change in rows.difference(from: sectionPreviousRows) {
				switch change {
				case .remove(let offset, _, _):
					deletedIndexPaths.append(IndexPath(row: offset, section: section.rawValue))
				case .insert(let offset, _, _):
					insertedIndexPaths.append(IndexPath(row: offset, section: section.rawValue))
				}
			}

			for (rowIndex, row) in rows.enumerated() where sectionPreviousRows.contains(row) {
				keptIndexPaths.append(IndexPath(row: rowIndex, section: section.rawValue))
			}
		}

		self.tableView.performBatchUpdates {
			self.tableView.deleteRows(at: deletedIndexPaths, with: .fade)
			self.tableView.insertRows(at: insertedIndexPaths, with: .fade)
		}
		self.tableView.reconfigureRows(at: keptIndexPaths)

		for section in Section.allCases {
			guard let footerView = self.tableView.footerView(forSection: section.rawValue) else { continue }
			footerView.textLabel?.text = self.footer(for: section)
			footerView.setNeedsLayout()
		}
		self.tableView.performBatchUpdates(nil)
	}

	/// Saves the options set on the given request.
	///
	/// - Parameter makeRequest: The closure that sets the options on the update request.
	///
	/// - Returns: Whether the options were saved.
	@discardableResult
	private func update(_ makeRequest: (UpdateLibraryEmbedRequest) -> UpdateLibraryEmbedRequest) async -> Bool {
		do {
			let response = try await makeRequest(KService.updateLibraryEmbed(self.libraryEmbed)).response()

			if let libraryEmbed = response.data.first {
				self.setLibraryEmbed(libraryEmbed)
			}

			return true
		} catch let error as APIError {
			self.presentAlertController(title: L10n.error, message: error.message)
		} catch {
			self.presentAlertController(title: L10n.error, message: error.localizedDescription)
		}

		self.tableView.reconfigureRows(at: self.tableView.indexPathsForVisibleRows ?? [])
		return false
	}

	/// Adds the typed website to the embed's websites.
	private func addWebsite() {
		let website = self.newWebsite.trimmingCharacters(in: .whitespacesAndNewlines)
		guard !website.isEmpty else { return }

		let websites = self.libraryEmbed.attributes.websites + [website]

		Task { [weak self] in
			guard let self = self else { return }
			guard await self.update({ $0.websites(websites) }) else { return }

			self.newWebsite = ""

			if let indexPath = self.indexPath(of: .addWebsite) {
				self.tableView.reconfigureRows(at: [indexPath])
			}
		}
	}

	/// Removes the given website from the embed's websites.
	///
	/// - Parameter website: The website to remove.
	///
	/// - Returns: Whether the website was removed.
	private func removeWebsite(_ website: String) async -> Bool {
		let websites = self.libraryEmbed.attributes.websites.filter { $0 != website }
		return await self.update { $0.websites(websites) }
	}

	/// Removes the embed.
	private func removeEmbed() {
		Task { [weak self] in
			guard let self = self else { return }
			guard await self.presentDestructiveConfirmation(title: L10n.removeEmbedTitle, message: L10n.removeEmbedMessage, destructiveActionTitle: L10n.remove) else { return }

			do {
				_ = try await KService.deleteLibraryEmbed(self.libraryEmbed).response()
				self.navigationController?.popViewController(animated: true)
			} catch let error as APIError {
				self.presentAlertController(title: L10n.error, message: error.message)
			} catch {
				self.presentAlertController(title: L10n.error, message: error.localizedDescription)
			}
		}
	}

	/// Opens the Theme Store to pick the theme of the given appearance.
	///
	/// - Parameter appearance: The appearance whose theme to pick.
	private func showThemeStore(for appearance: LibraryEmbedAppearance) {
		let attributes = self.libraryEmbed.attributes
		let theme = appearance == .dark ? attributes.darkTheme : attributes.lightTheme

		let manageThemesCollectionViewController = ManageThemesCollectionViewController()
		manageThemesCollectionViewController.libraryEmbedThemeIdentifier = theme.appThemeIdentifier
		manageThemesCollectionViewController.saveLibraryEmbedTheme = { [weak self] themeIdentifier in
			guard let self = self else { return false }

			return await self.update { request in
				appearance == .dark ? request.darkTheme(themeIdentifier) : request.lightTheme(themeIdentifier)
			}
		}
		self.show(manageThemesCollectionViewController, sender: nil)
	}

	/// Returns the index path of the given row.
	///
	/// - Parameter row: The row whose index path to return.
	///
	/// - Returns: The index path of the row.
	private func indexPath(of row: Row) -> IndexPath? {
		for section in Section.allCases {
			if let rowIndex = self.rows(for: section).firstIndex(of: row) {
				return IndexPath(row: rowIndex, section: section.rawValue)
			}
		}

		return nil
	}

	/// Returns a single-selection menu of the given options.
	///
	/// - Parameters:
	///    - options: The options of the menu.
	///    - selectedOption: The selected option.
	///    - title: The closure that returns the title of an option.
	///    - makeRequest: The closure that sets the picked option on the update request.
	///
	/// - Returns: The menu of the options.
	private func menu<Option: Equatable>(options: [Option], selectedOption: Option, title: (Option) -> String, makeRequest: @escaping (UpdateLibraryEmbedRequest, Option) -> UpdateLibraryEmbedRequest) -> UIMenu {
		return UIMenu(options: .singleSelection, children: options.map { option in
			UIAction(title: title(option), state: option == selectedOption ? .on : .off) { [weak self] _ in
				guard let self = self, option != selectedOption else { return }

				Task {
					await self.update { makeRequest($0, option) }
				}
			}
		})
	}

	/// Returns the menu of the orders the embed can show titles in.
	///
	/// - Returns: The menu of the sort orders.
	private func sortMenu() -> UIMenu {
		let attributes = self.libraryEmbed.attributes
		let defaultAction = UIAction(title: L10n.default, state: attributes.sortType == .none ? .on : .off) { [weak self] _ in
			guard let self = self else { return }

			Task {
				await self.update { $0.sort(.none, option: .none) }
			}
		}

		let sortTypeMenus = LibrarySortType.all.map { sortType in
			UIMenu(title: sortType.stringValue, image: sortType.imageValue, children: sortType.optionValue.map { sortOption in
				let isSelected = attributes.sortType == sortType && attributes.sortOption == sortOption

				return UIAction(title: sortOption.stringValue, image: sortOption.imageValue, state: isSelected ? .on : .off) { [weak self] _ in
					guard let self = self else { return }

					Task {
						await self.update { $0.sort(sortType, option: sortOption) }
					}
				}
			})
		}

		return UIMenu(children: [UIMenu(options: .displayInline, children: [defaultAction])] + sortTypeMenus)
	}

	/// Returns the action that saves the value of a switch.
	///
	/// - Parameter makeRequest: The closure that sets the switch's value on the update request.
	///
	/// - Returns: The action of the switch.
	private func switchAction(_ makeRequest: @escaping (UpdateLibraryEmbedRequest, Bool) -> UpdateLibraryEmbedRequest) -> UIAction {
		return UIAction { [weak self] action in
			guard
				let self = self,
				let toggleSwitch = action.sender as? KSwitch
			else { return }
			let isOn = toggleSwitch.isOn

			Task {
				await self.update { makeRequest($0, isOn) }
			}
		}
	}

	/// Shows the preview of the format being shared in the given cell.
	///
	/// - Parameter cell: The cell that shows the preview.
	private func configurePreview(_ cell: LibraryEmbedPreviewCell) {
		cell.configure(
			html: self.format == .embed ? self.libraryEmbed.embedPreviewHTML : self.libraryEmbed.imagePreviewHTML,
			baseURL: self.libraryEmbed.previewBaseURL,
			initialHeight: CGFloat(self.libraryEmbed.attributes.height)
		)
	}

	@objc private func newWebsiteDidChange(_ textField: UITextField) {
		self.newWebsite = textField.text ?? ""
	}
}

// MARK: - KTableViewDataSource
extension LibraryEmbedSettingsViewController {
	override func registerCells(for tableView: UITableView) -> [UITableViewCell.Type] {
		return super.registerCells(for: tableView) + [
			SettingsCell.self,
			SegmentedControlSettingsCell.self,
			MenuSettingsCell.self,
			SwitchSettingsCell.self,
			DestructiveSettingsCell.self,
			TextFieldSettingsCell.self,
			LibraryEmbedPreviewCell.self,
			LibraryEmbedCodeCell.self,
			LibraryEmbedThemesCell.self
		]
	}
}

// MARK: - UITableViewDataSource
extension LibraryEmbedSettingsViewController {
	override func numberOfSections(in tableView: UITableView) -> Int {
		return Section.allCases.count
	}

	override func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int {
		guard let section = Section(rawValue: section) else { return 0 }
		return self.rows(for: section).count
	}

	override func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
		guard
			let section = Section(rawValue: indexPath.section),
			let row = self.rows(for: section)[safe: indexPath.row]
		else {
			return UITableViewCell()
		}

		let attributes = self.libraryEmbed.attributes

		switch row {
		case .format:
			guard let cell = tableView.dequeueReusableCell(withIdentifier: SegmentedControlSettingsCell.self, for: indexPath) else {
				fatalError("Cannot dequeue reusable cell with identifier \(SegmentedControlSettingsCell.reuseID)")
			}
			let action = UIAction { [weak self] action in
				guard
					let self = self,
					let segmentedControl = action.sender as? UISegmentedControl,
					let format = Format(rawValue: segmentedControl.selectedSegmentIndex)
				else { return }
				self.setFormat(format)
			}
			cell.configure(title: nil, segmentTitles: Format.allCases.map { $0.title }, selectedSegmentIndex: self.format.rawValue, action: action)
			cell.primaryLabel?.isHidden = true
			cell.selectionStyle = .none
			cell.separatorInset = UITableViewCell.hiddenSeparatorInset
			return cell
		case .preview:
			guard let cell = tableView.dequeueReusableCell(withIdentifier: LibraryEmbedPreviewCell.self, for: indexPath) else {
				fatalError("Cannot dequeue reusable cell with identifier \(LibraryEmbedPreviewCell.reuseID)")
			}
			cell.delegate = self
			cell.separatorInset = UITableViewCell.hiddenSeparatorInset

			if tableView.indexPathsForVisibleRows?.contains(indexPath) == true {
				self.configurePreview(cell)
			}

			return cell
		case .code(_, let codeIndex):
			guard let cell = tableView.dequeueReusableCell(withIdentifier: LibraryEmbedCodeCell.self, for: indexPath) else {
				fatalError("Cannot dequeue reusable cell with identifier \(LibraryEmbedCodeCell.reuseID)")
			}
			let code = self.codes[safe: codeIndex] ?? (format: "", code: "")
			cell.configure(title: code.format, code: code.code, copyAction: UIAction { _ in
				UIPasteboard.general.string = code.code
			})
			return cell
		case .libraryKind:
			guard let cell = tableView.dequeueReusableCell(withIdentifier: MenuSettingsCell.self, for: indexPath) else {
				fatalError("Cannot dequeue reusable cell with identifier \(MenuSettingsCell.reuseID)")
			}
			cell.configure(title: L10n.libraryType, buttonTitle: attributes.kind.localizedName)
			cell.menuActionButton.menu = self.menu(options: LibraryKind.allCases, selectedOption: attributes.kind, title: { $0.localizedName }) { $0.kind($1) }
			return cell
		case .status:
			guard let cell = tableView.dequeueReusableCell(withIdentifier: MenuSettingsCell.self, for: indexPath) else {
				fatalError("Cannot dequeue reusable cell with identifier \(MenuSettingsCell.reuseID)")
			}
			let statuses = LibraryStatus.all.filter { $0 != .ignored }
			cell.configure(title: L10n.status, buttonTitle: attributes.status.stringValue(for: attributes.kind))
			cell.menuActionButton.menu = self.menu(options: statuses, selectedOption: attributes.status, title: { $0.stringValue(for: attributes.kind) }) { $0.status($1) }
			return cell
		case .sort:
			guard let cell = tableView.dequeueReusableCell(withIdentifier: MenuSettingsCell.self, for: indexPath) else {
				fatalError("Cannot dequeue reusable cell with identifier \(MenuSettingsCell.reuseID)")
			}
			cell.configure(title: L10n.sort, buttonTitle: self.libraryEmbed.sortDescription)
			cell.menuActionButton.menu = self.sortMenu()
			return cell
		case .titleCount:
			guard let cell = tableView.dequeueReusableCell(withIdentifier: MenuSettingsCell.self, for: indexPath) else {
				fatalError("Cannot dequeue reusable cell with identifier \(MenuSettingsCell.reuseID)")
			}
			cell.configure(title: L10n.titles, buttonTitle: attributes.titleCount.formatted())
			cell.menuActionButton.menu = self.menu(options: Array(1...self.maximumTitles), selectedOption: attributes.titleCount, title: { $0.formatted() }) { $0.titleCount($1) }
			return cell
		case .layout:
			guard let cell = tableView.dequeueReusableCell(withIdentifier: MenuSettingsCell.self, for: indexPath) else {
				fatalError("Cannot dequeue reusable cell with identifier \(MenuSettingsCell.reuseID)")
			}
			cell.configure(title: L10n.layout, buttonTitle: attributes.layout.stringValue)
			cell.menuActionButton.menu = self.menu(options: LibraryEmbedLayout.allCases, selectedOption: attributes.layout, title: { $0.stringValue }) { $0.layout($1) }
			return cell
		case .cellStyle:
			guard let cell = tableView.dequeueReusableCell(withIdentifier: MenuSettingsCell.self, for: indexPath) else {
				fatalError("Cannot dequeue reusable cell with identifier \(MenuSettingsCell.reuseID)")
			}
			let cellStyle = LibraryCellStyle(rawValue: attributes.cellStyle) ?? .list
			cell.configure(title: L10n.style, buttonTitle: cellStyle.stringValue)
			cell.menuActionButton.menu = self.menu(options: self.cellStyles, selectedOption: cellStyle, title: { $0.stringValue }) { $0.cellStyle($1.rawValue) }
			return cell
		case .imageColumnCount:
			guard let cell = tableView.dequeueReusableCell(withIdentifier: MenuSettingsCell.self, for: indexPath) else {
				fatalError("Cannot dequeue reusable cell with identifier \(MenuSettingsCell.reuseID)")
			}
			let automaticTitle = L10n.automaticColumnCount(self.automaticImageColumnCount)
			let title: (Int) -> String = { $0 == 0 ? automaticTitle : $0.formatted() }
			cell.configure(title: L10n.columns, buttonTitle: title(attributes.imageColumnCount))
			cell.menuActionButton.menu = self.menu(options: Array(0...self.imageColumnLimit), selectedOption: attributes.imageColumnCount, title: title) { $0.imageColumnCount($1) }
			return cell
		case .appearance:
			guard let cell = tableView.dequeueReusableCell(withIdentifier: MenuSettingsCell.self, for: indexPath) else {
				fatalError("Cannot dequeue reusable cell with identifier \(MenuSettingsCell.reuseID)")
			}
			cell.configure(title: L10n.appearance, buttonTitle: attributes.appearance.stringValue)
			cell.menuActionButton.menu = self.menu(options: LibraryEmbedAppearance.allCases, selectedOption: attributes.appearance, title: { $0.stringValue }) { $0.appearance($1) }
			return cell
		case .showsHeader, .showsFullTitles, .showsProgress, .showsRating, .hasAutomaticHeight, .hasTransparentBackground:
			guard let cell = tableView.dequeueReusableCell(withIdentifier: SwitchSettingsCell.self, for: indexPath) else {
				fatalError("Cannot dequeue reusable cell with identifier \(SwitchSettingsCell.reuseID)")
			}
			switch row {
			case .showsHeader:
				cell.configure(title: L10n.header, isOn: attributes.showsHeader, tag: 0, action: self.switchAction { $0.showsHeader($1) })
			case .showsFullTitles:
				cell.configure(title: L10n.fullTitles, isOn: attributes.showsFullTitles, tag: 0, action: self.switchAction { $0.showsFullTitles($1) })
			case .showsProgress:
				cell.configure(title: L10n.progress, isOn: attributes.showsProgress, tag: 0, action: self.switchAction { $0.showsProgress($1) })
			case .showsRating:
				cell.configure(title: L10n.myRating, isOn: attributes.showsRating, tag: 0, action: self.switchAction { $0.showsRating($1) })
			case .hasAutomaticHeight:
				cell.configure(title: L10n.automaticHeight, isOn: attributes.hasAutomaticHeight, tag: 0, action: self.switchAction { $0.hasAutomaticHeight($1) })
			default:
				cell.configure(title: L10n.transparentBackground, isOn: attributes.hasTransparentBackground, tag: 0, action: self.switchAction { $0.hasTransparentBackground($1) })
			}
			cell.selectionStyle = .none
			return cell
		case .themes:
			guard let cell = tableView.dequeueReusableCell(withIdentifier: LibraryEmbedThemesCell.self, for: indexPath) else {
				fatalError("Cannot dequeue reusable cell with identifier \(LibraryEmbedThemesCell.reuseID)")
			}
			cell.configure(lightTheme: attributes.lightTheme, darkTheme: attributes.darkTheme, isEnabled: attributes.appearance != .default)
			cell.separatorInset = UITableViewCell.hiddenSeparatorInset
			cell.didTapTheme = { [weak self] appearance in
				self?.showThemeStore(for: appearance)
			}
			return cell
		case .website(let website):
			guard let cell = tableView.dequeueReusableCell(withIdentifier: SettingsCell.self, for: indexPath) else {
				fatalError("Cannot dequeue reusable cell with identifier \(SettingsCell.reuseID)")
			}
			cell.configure(title: website)
			cell.chevronImageView?.isHidden = true
			cell.selectionStyle = .none
			return cell
		case .addWebsite:
			guard let cell = tableView.dequeueReusableCell(withIdentifier: TextFieldSettingsCell.self, for: indexPath) else {
				fatalError("Cannot dequeue reusable cell with identifier \(TextFieldSettingsCell.reuseID)")
			}
			cell.configure(placeholder: L10n.addWebsite, text: self.newWebsite)
			cell.textField.delegate = self
			cell.textField.keyboardType = .URL
			cell.textField.textContentType = .URL
			cell.textField.autocapitalizationType = .none
			cell.textField.autocorrectionType = .no
			cell.textField.spellCheckingType = .no
			cell.textField.returnKeyType = .done
			cell.textField.clearButtonMode = .never
			cell.textField.removeTarget(self, action: #selector(self.newWebsiteDidChange(_:)), for: .editingChanged)
			cell.textField.addTarget(self, action: #selector(self.newWebsiteDidChange(_:)), for: .editingChanged)

			if cell.textField.rightView == nil {
				var configuration = UIButton.Configuration.plain()
				configuration.title = L10n.add
				configuration.contentInsets = NSDirectionalEdgeInsets(top: 4, leading: 8, bottom: 4, trailing: 0)
				configuration.titleTextAttributesTransformer = UIConfigurationTextAttributesTransformer { attributes in
					var attributes = attributes
					attributes.font = UIFont.systemFont(ofSize: UIFont.preferredFont(forTextStyle: .body).pointSize, weight: .semibold)
					return attributes
				}
				let addButton = UIButton(configuration: configuration, primaryAction: UIAction { [weak self] _ in
					self?.addWebsite()
				})
				addButton.theme_tintColor = KThemePicker.tintColor.rawValue
				cell.textField.rightView = addButton
				cell.textField.rightViewMode = .always
			}

			return cell
		case .removeEmbed:
			guard let cell = tableView.dequeueReusableCell(withIdentifier: DestructiveSettingsCell.self, for: indexPath) else {
				fatalError("Cannot dequeue reusable cell with identifier \(DestructiveSettingsCell.reuseID)")
			}
			cell.configure(title: L10n.removeEmbed)
			return cell
		}
	}

	override func tableView(_ tableView: UITableView, titleForHeaderInSection section: Int) -> String? {
		guard let section = Section(rawValue: section) else { return nil }

		switch section {
		case .format, .removeEmbed:
			return nil
		case .list:
			return L10n.listHeader
		case .display:
			return L10n.display
		case .appearance:
			return L10n.appearance
		case .websites:
			return L10n.websites
		}
	}

	override func tableView(_ tableView: UITableView, titleForFooterInSection section: Int) -> String? {
		guard let section = Section(rawValue: section) else { return nil }
		return self.footer(for: section)
	}
}

// MARK: - UITableViewDelegate
extension LibraryEmbedSettingsViewController {
	override func tableView(_ tableView: UITableView, willDisplay cell: UITableViewCell, forRowAt indexPath: IndexPath) {
		guard let previewCell = cell as? LibraryEmbedPreviewCell else { return }
		self.configurePreview(previewCell)
	}

	override func tableView(_ tableView: UITableView, didSelectRowAt indexPath: IndexPath) {
		tableView.deselectRow(at: indexPath, animated: true)

		guard
			let section = Section(rawValue: indexPath.section),
			let row = self.rows(for: section)[safe: indexPath.row]
		else { return }

		switch row {
		case .addWebsite:
			(tableView.cellForRow(at: indexPath) as? TextFieldSettingsCell)?.textField.becomeFirstResponder()
		case .removeEmbed:
			self.removeEmbed()
		default:
			return
		}
	}

	override func tableView(_ tableView: UITableView, trailingSwipeActionsConfigurationForRowAt indexPath: IndexPath) -> UISwipeActionsConfiguration? {
		guard
			let section = Section(rawValue: indexPath.section),
			let row = self.rows(for: section)[safe: indexPath.row]
		else { return nil }

		switch row {
		case .website(let website):
			let removeAction = UIContextualAction(style: .destructive, title: L10n.remove) { [weak self] _, _, completionHandler in
				guard let self = self else {
					completionHandler(false)
					return
				}

				Task {
					completionHandler(await self.removeWebsite(website))
				}
			}

			return UISwipeActionsConfiguration(actions: [removeAction])
		default:
			return nil
		}
	}
}

// MARK: - UITextFieldDelegate
extension LibraryEmbedSettingsViewController: UITextFieldDelegate {
	func textFieldShouldReturn(_ textField: UITextField) -> Bool {
		self.addWebsite()
		return true
	}
}

// MARK: - LibraryEmbedPreviewCellDelegate
extension LibraryEmbedSettingsViewController: LibraryEmbedPreviewCellDelegate {
	func libraryEmbedPreviewCellDidChangeHeight(_ cell: LibraryEmbedPreviewCell) {
		self.tableView.performBatchUpdates(nil)
	}
}

// MARK: - Sections and Rows
private extension LibraryEmbedSettingsViewController {
	enum Section: Int, CaseIterable {
		case format = 0
		case list
		case display
		case appearance
		case websites
		case removeEmbed
	}

	enum Row: Hashable {
		case format
		case preview
		case code(Format, Int)
		case libraryKind
		case status
		case sort
		case titleCount
		case layout
		case cellStyle
		case imageColumnCount
		case showsHeader
		case showsFullTitles
		case showsProgress
		case showsRating
		case hasAutomaticHeight
		case appearance
		case themes
		case hasTransparentBackground
		case website(String)
		case addWebsite
		case removeEmbed
	}

	enum Format: Int, CaseIterable {
		case embed = 0
		case image

		/// The title of the format.
		var title: String {
			switch self {
			case .embed:
				return L10n.embed
			case .image:
				return L10n.image
			}
		}
	}
}
