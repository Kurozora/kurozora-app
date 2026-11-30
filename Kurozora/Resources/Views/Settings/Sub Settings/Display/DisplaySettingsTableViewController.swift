//
//  DisplaySettingsTableViewController.swift
//  Kurozora
//
//  Created by Khoren Katklian on 24/06/2019.
//  Copyright © 2019 Kurozora. All rights reserved.
//

import UIKit

class DisplaySettingsTableViewController: SubSettingsViewController, TypedSegueHandling {
	// MARK: - Segue Identifiers
	enum SegueIdentifiers: String, SegueIdentifier {
		case appearanceOptionsSegue
	}

	// MARK: - Properties
	private var displayedAppAppearanceOption: AppAppearanceOption = AppAppearanceOption(rawValue: UserSettings.appearanceOption) ?? .light

	/// The stages of the dynamic schedule with their themes and today's start times.
	private var stageOptions: [DisplaySettingsCell.Option] {
		let schedule = ThemeStage.dynamicSchedule
		return ThemeStage.dynamicCases.map { stage in
			let startTime = schedule?.stageStarts[stage]?.formatted(date: .omitted, time: .shortened)
			let themeIdentifier = stage.themeIdentifier
			return DisplaySettingsCell.Option(
				identifier: stage.rawValue,
				stageTitle: [stage.titleValue, startTime].compactMap { $0 }.joined(separator: "\n"),
				themeIdentifier: themeIdentifier,
				themeName: KThemeStyle.displayName(forThemeIdentifier: themeIdentifier)
			)
		}
	}

	/// The light and dark options with the themes of their stages.
	private var appearanceOptions: [DisplaySettingsCell.Option] {
		return [
			self.appearanceOption(.light, stage: .light, stageTitle: L10n.light),
			self.appearanceOption(.dark, stage: .dark, stageTitle: L10n.dark)
		]
	}

	// MARK: - Initializers
	init() {
		super.init(style: .insetGrouped)
	}

	@available(*, unavailable)
	required init?(coder: NSCoder) {
		fatalError("init(coder:) has not been implemented")
	}

	// MARK: - View
	override func viewDidLoad() {
		super.viewDidLoad()

		NotificationCenter.default.addObserver(self, selector: #selector(self.handleAutomaticDarkThemeDidChange), name: .KSAutomaticDarkThemeDidChange, object: nil)
		NotificationCenter.default.addObserver(self, selector: #selector(self.handleAppAppearanceDidChange(_:)), name: .KSAppAppearanceDidChange, object: nil)

		self.title = L10n.displayBlindness

		self.configureView()
	}

	override func viewWillAppear(_ animated: Bool) {
		super.viewWillAppear(animated)
		self.tableView.reloadData()
	}

	// MARK: - Functions
	private func configureView() {
		self.tableView.cellLayoutMarginsFollowReadableWidth = true
		self.tableView.estimatedSectionHeaderHeight = 0
	}

	private func configureSwitchCell(_ cell: SwitchSettingsCell, title: String, isOn: Bool, switchType: SwitchType) {
		cell.configure(title: title, isOn: isOn, tag: switchType.rawValue, action: UIAction { [weak self] action in
			guard
				let self = self,
				let sender = action.sender as? KSwitch
			else { return }
			self.switchTapped(sender)
		})
	}

	private func row(at indexPath: IndexPath) -> Row? {
		guard let section = Section(rawValue: indexPath.section) else { return nil }
		let rows = section.rows
		guard indexPath.row < rows.count else { return nil }
		return rows[indexPath.row]
	}

	private func automaticDarkThemeOptionsValueText() -> String {
		switch DarkThemeOption.current {
		case .system:
			return DarkThemeOption.system.titleValue
		case .automatic:
			return KThemeStyle.isSolarNighttime ? L10n.darkUntilSunrise : L10n.lightUntilSunset
		case .custom:
			if KThemeStyle.isCustomNighttime {
				let startDate = UserSettings.darkThemeOptionStart.convertToAMPM()
				return L10n.darkUntil(startDate)
			}

			let endDate = UserSettings.darkThemeOptionEnd.convertToAMPM()
			return L10n.lightUntil(endDate)
		}
	}

	private func switchAppearanceIfNeeded(using option: AppAppearanceOption) {
		guard !ThemeStage.isScheduled else { return }

		switch option {
		case .light:
			KThemeStyle.apply(stage: .light)
		case .dark:
			KThemeStyle.apply(stage: .dark)
		}
	}

	/// Returns the option of the given appearance with the theme of its stage.
	///
	/// - Parameters:
	///    - option: The appearance option.
	///    - stage: The stage of the appearance option.
	///    - stageTitle: The title shown under the theme name.
	///
	/// - Returns: the option shown in the appearance section.
	private func appearanceOption(_ option: AppAppearanceOption, stage: ThemeStage, stageTitle: String) -> DisplaySettingsCell.Option {
		let themeIdentifier = stage.themeIdentifier
		return DisplaySettingsCell.Option(
			identifier: option.rawValue,
			stageTitle: stageTitle,
			themeIdentifier: themeIdentifier,
			themeName: KThemeStyle.displayName(forThemeIdentifier: themeIdentifier)
		)
	}

	/// Opens the Theme Store to pick the theme of the given stage.
	///
	/// - Parameter stage: The stage whose theme to pick.
	private func showThemeStore(for stage: ThemeStage) {
		let manageThemesCollectionViewController = ManageThemesCollectionViewController()
		manageThemesCollectionViewController.stage = stage
		self.show(manageThemesCollectionViewController, sender: nil)
	}

	/// Animates the appearance section from the given rows to the rows it shows now.
	///
	/// - Parameters:
	///    - previousRows: The rows the section showed before the change.
	///    - completion: The closure called once the rows finish animating.
	private func animateAppearanceRows(from previousRows: [Row], completion: @escaping () -> Void) {
		let section = Section.appearance.rawValue
		let rows = Section.appearance.rows
		let deletedIndexPaths = previousRows.indices.filter { !rows.contains(previousRows[$0]) }.map { IndexPath(row: $0, section: section) }
		let insertedIndexPaths = rows.indices.filter { !previousRows.contains(rows[$0]) }.map { IndexPath(row: $0, section: section) }

		self.tableView.performBatchUpdates {
			self.tableView.deleteRows(at: deletedIndexPaths, with: .fade)
			self.tableView.insertRows(at: insertedIndexPaths, with: .fade)
			self.tableView.footerView(forSection: section)?.textLabel?.text = self.tableView(self.tableView, titleForFooterInSection: section)
		} completion: { _ in
			completion()
		}
	}

	@objc private func switchTapped(_ sender: KSwitch) {
		guard let switchType = SwitchType(rawValue: sender.tag) else { return }

		switch switchType {
		case .automaticDarkTheme:
			let previousRows = Section.appearance.rows
			KThemeStyle.stopAutomaticDarkThemeSchedule()
			UserSettings.set(sender.isOn, forKey: .automaticDarkTheme)

			if
				let row = previousRows.firstIndex(of: .appAppearance),
				let cell = self.tableView.cellForRow(at: IndexPath(row: row, section: Section.appearance.rawValue)) as? DisplaySettingsCell {
				UIView.animate(withDuration: 0.3) {
					cell.setOptionsEnabled(!sender.isOn)
				}
			}

			self.animateAppearanceRows(from: previousRows) {
				KThemeStyle.startAutomaticDarkThemeSchedule(true)
			}
		case .dynamicTheme:
			let previousRows = Section.appearance.rows
			KThemeStyle.stopAutomaticDarkThemeSchedule()
			UserSettings.set(sender.isOn, forKey: .dynamicTheme)

			self.animateAppearanceRows(from: previousRows) { [weak self] in
				guard let self = self else { return }

				KThemeStyle.startAutomaticDarkThemeSchedule(true)
				self.switchAppearanceIfNeeded(using: self.displayedAppAppearanceOption)

				if UserSettings.dynamicTheme {
					SolarLocationManager.shared.requestAuthorization()
				}
			}
		case .trueBlack:
			UserSettings.set(sender.isOn, forKey: .trueBlackEnabled)

			NotificationCenter.default.post(name: .KSTrueBlackDidChange, object: nil)

			if UserSettings.currentTheme.lowercased() == "night" || UserSettings.currentTheme.lowercased() == "black" {
				KThemeStyle.switchTo(style: .night)
			}
		case .largeTitles:
			UserSettings.set(sender.isOn, forKey: .largeTitlesEnabled)
			NotificationCenter.default.post(name: .KSPrefersLargeTitlesDidChange, object: nil)
		}
	}

	private func makeScrollEdgeEffectPicker() -> SettingsPickerTableViewController {
		let picker = SettingsPickerTableViewController(
			items: SettingsPickerTableViewController.items(for: ScrollEdgeEffectStyleOption.allCases) { $0.titleValue },
			selectedKey: String(ScrollEdgeEffectStyleOption.current.rawValue),
			footerText: L10n.scrollEdgeEffectStyleFooter
		)
		picker.title = L10n.scrollEdgeEffectStyle
		picker.selectionHandler = { [weak self] key in
			guard let rawValue = Int(key) else { return }

			UserSettings.set(rawValue, forKey: .scrollEdgeEffectStyle)
			UIScrollView.restyleScrollEdgeEffects()
			self?.tableView.reloadData()
		}
		return picker
	}

	// MARK: - Segue
	override func makeDestination(for identifier: any SegueIdentifier) -> UIViewController? {
		guard let identifier = identifier as? SegueIdentifiers else { return nil }

		switch identifier {
		case .appearanceOptionsSegue:
			return AppearanceOptionsViewController()
		}
	}

	override func prepare(for identifier: any SegueIdentifier, destination: UIViewController, sender: Any?) {
		guard let identifier = identifier as? SegueIdentifiers else { return }

		switch identifier {
		case .appearanceOptionsSegue: break
		}
	}

	// MARK: - Observers
	@objc private func handleAutomaticDarkThemeDidChange() {
		let section = Section.appearance.rawValue
		let rows = Section.appearance.rows

		if
			let row = rows.firstIndex(of: .stageLineup),
			let cell = self.tableView.cellForRow(at: IndexPath(row: row, section: section)) as? ThemeStageLineupCell {
			cell.update(options: self.stageOptions, selectedIdentifier: ThemeStage.active.rawValue)
		}

		if
			let row = rows.firstIndex(of: .automaticDarkThemeOptions),
			let cell = self.tableView.cellForRow(at: IndexPath(row: row, section: section)) as? SettingsCell {
			cell.detailLabel?.text = self.automaticDarkThemeOptionsValueText()
		}

		let footerText = self.tableView(self.tableView, titleForFooterInSection: section)
		guard
			let footerView = self.tableView.footerView(forSection: section),
			footerView.textLabel?.text != footerText
		else { return }

		self.tableView.performBatchUpdates {
			footerView.textLabel?.text = footerText
		}
	}

	@objc private func handleAppAppearanceDidChange(_ notification: NSNotification) {
		if let option = notification.userInfo?["option"] as? Int, let appAppearanceOption = AppAppearanceOption(rawValue: option) {
			self.displayedAppAppearanceOption = appAppearanceOption
		}

		self.tableView.reloadData()
	}
}

// MARK: - KTableViewDataSource
extension DisplaySettingsTableViewController {
	override func registerCells(for tableView: UITableView) -> [UITableViewCell.Type] {
		return [
			DisplaySettingsCell.self,
			ThemeStageLineupCell.self,
			SwitchSettingsCell.self,
			SettingsCell.self
		]
	}
}

// MARK: - UITableViewDataSource
extension DisplaySettingsTableViewController {
	override func numberOfSections(in tableView: UITableView) -> Int {
		return Section.allCases.count
	}

	override func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int {
		guard let section = Section(rawValue: section) else { return 0 }
		return section.rows.count
	}

	override func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
		guard let row = self.row(at: indexPath) else { return UITableViewCell() }

		switch row {
		case .stageLineup:
			guard let cell = tableView.dequeueReusableCell(withIdentifier: ThemeStageLineupCell.self, for: indexPath) else {
				fatalError("Cannot dequeue reusable cell with identifier \(ThemeStageLineupCell.reuseID)")
			}
			cell.configure(options: self.stageOptions, selectedIdentifier: ThemeStage.active.rawValue)
			cell.didTapTheme = { [weak self] stage in
				self?.showThemeStore(for: stage)
			}
			return cell
		case .appAppearance:
			guard let cell = tableView.dequeueReusableCell(withIdentifier: DisplaySettingsCell.self, for: indexPath) else {
				fatalError("Cannot dequeue reusable cell with identifier \(DisplaySettingsCell.reuseID)")
			}
			cell.delegate = self
			cell.configure(options: self.appearanceOptions, selectedIdentifier: self.displayedAppAppearanceOption.rawValue, isEnabled: !UserSettings.automaticDarkTheme)
			return cell
		case .dynamicTheme:
			guard let cell = tableView.dequeueReusableCell(withIdentifier: SwitchSettingsCell.self, for: indexPath) else {
				fatalError("Cannot dequeue reusable cell with identifier \(SwitchSettingsCell.reuseID)")
			}
			self.configureSwitchCell(cell, title: L10n.dynamic, isOn: UserSettings.dynamicTheme, switchType: .dynamicTheme)
			return cell
		case .automaticDarkTheme:
			guard let cell = tableView.dequeueReusableCell(withIdentifier: SwitchSettingsCell.self, for: indexPath) else {
				fatalError("Cannot dequeue reusable cell with identifier \(SwitchSettingsCell.reuseID)")
			}
			self.configureSwitchCell(cell, title: L10n.automatic, isOn: UserSettings.automaticDarkTheme, switchType: .automaticDarkTheme)
			return cell
		case .automaticDarkThemeOptions:
			guard let cell = tableView.dequeueReusableCell(withIdentifier: SettingsCell.self, for: indexPath) else {
				fatalError("Cannot dequeue reusable cell with identifier \(SettingsCell.reuseID)")
			}
			cell.configure(title: L10n.options, detail: self.automaticDarkThemeOptionsValueText())
			cell.chevronImageView?.isHidden = false
			cell.detailLabel?.isHidden = false
			return cell
		case .trueBlack:
			guard let cell = tableView.dequeueReusableCell(withIdentifier: SwitchSettingsCell.self, for: indexPath) else {
				fatalError("Cannot dequeue reusable cell with identifier \(SwitchSettingsCell.reuseID)")
			}
			self.configureSwitchCell(cell, title: L10n.trueBlack, isOn: UserSettings.trueBlackEnabled, switchType: .trueBlack)
			return cell
		case .largeTitles:
			guard let cell = tableView.dequeueReusableCell(withIdentifier: SwitchSettingsCell.self, for: indexPath) else {
				fatalError("Cannot dequeue reusable cell with identifier \(SwitchSettingsCell.reuseID)")
			}
			self.configureSwitchCell(cell, title: L10n.largeTitles, isOn: UserSettings.largeTitlesEnabled, switchType: .largeTitles)
			return cell
		case .scrollEdgeEffect:
			guard let cell = tableView.dequeueReusableCell(withIdentifier: SettingsCell.self, for: indexPath) else {
				fatalError("Cannot dequeue reusable cell with identifier \(SettingsCell.reuseID)")
			}
			cell.configure(title: L10n.scrollEdgeEffectStyle, detail: ScrollEdgeEffectStyleOption.current.titleValue)
			cell.detailLabel?.isHidden = false
			cell.chevronImageView?.isHidden = false
			return cell
		}
	}

	override func tableView(_ tableView: UITableView, titleForHeaderInSection section: Int) -> String? {
		guard let section = Section(rawValue: section) else { return nil }

		switch section {
		case .appearance:
			return L10n.appearance
		case .blindness:
			return L10n.blindness
		case .navigationBar, .scrollEdgeEffect:
			return nil
		}
	}

	override func tableView(_ tableView: UITableView, titleForFooterInSection section: Int) -> String? {
		guard let section = Section(rawValue: section) else { return nil }

		switch section {
		case .appearance:
			guard UserSettings.dynamicTheme, !SolarLocationManager.shared.isAuthorized else { return L10n.dynamicThemeFooter }
			return [L10n.dynamicThemeFooter, L10n.sunsetToSunriseApproximateFooter].joined(separator: "\n")
		case .blindness:
			return L10n.trueBlackFooter
		case .navigationBar:
			return L10n.largeTitlesFooter
		case .scrollEdgeEffect:
			guard !section.rows.isEmpty else { return nil }
			return L10n.scrollEdgeEffectStyleFooter
		}
	}
}

// MARK: - UITableViewDelegate
extension DisplaySettingsTableViewController {
	override func tableView(_ tableView: UITableView, didSelectRowAt indexPath: IndexPath) {
		guard let row = self.row(at: indexPath) else { return }

		switch row {
		case .automaticDarkThemeOptions:
			self.show(.appearanceOptionsSegue, sender: nil)
		case .scrollEdgeEffect:
			self.show(self.makeScrollEdgeEffectPicker(), sender: nil)
		case .stageLineup, .appAppearance, .dynamicTheme, .automaticDarkTheme, .trueBlack, .largeTitles:
			break
		}
	}
}

// MARK: - DisplaySettingsCellDelegate
extension DisplaySettingsTableViewController: DisplaySettingsCellDelegate {
	func displaySettingsCell(_ cell: DisplaySettingsCell, didSelectOptionWithIdentifier identifier: Int) {
		guard let option = AppAppearanceOption(rawValue: identifier) else { return }

		UserSettings.set(identifier, forKey: .appearanceOption)
		self.displayedAppAppearanceOption = option
		cell.updateSelectedOption(identifier: identifier)
		self.switchAppearanceIfNeeded(using: option)
	}

	func displaySettingsCell(_ cell: DisplaySettingsCell, didTapThemeOfOptionWithIdentifier identifier: Int) {
		guard let option = AppAppearanceOption(rawValue: identifier) else { return }
		self.showThemeStore(for: option == .light ? .light : .dark)
	}
}

// MARK: - Enums
private extension DisplaySettingsTableViewController {
	enum Section: Int, CaseIterable {
		case appearance = 0
		case blindness
		case navigationBar
		case scrollEdgeEffect

		var rows: [Row] {
			switch self {
			case .appearance:
				guard !UserSettings.dynamicTheme else { return [.stageLineup, .dynamicTheme] }

				var rows: [Row] = [.appAppearance, .dynamicTheme, .automaticDarkTheme]
				if UserSettings.automaticDarkTheme {
					rows.append(.automaticDarkThemeOptions)
				}
				return rows
			case .blindness:
				return [.trueBlack]
			case .navigationBar:
				return [.largeTitles]
			case .scrollEdgeEffect:
				#if targetEnvironment(macCatalyst)
				return []
				#else
				guard #available(iOS 27.0, *) else { return [] }
				return [.scrollEdgeEffect]
				#endif
			}
		}
	}

	enum Row {
		case stageLineup
		case appAppearance
		case dynamicTheme
		case automaticDarkTheme
		case automaticDarkThemeOptions
		case trueBlack
		case largeTitles
		case scrollEdgeEffect
	}

	enum SwitchType: Int {
		case automaticDarkTheme = 0
		case trueBlack
		case largeTitles
		case dynamicTheme
	}
}
