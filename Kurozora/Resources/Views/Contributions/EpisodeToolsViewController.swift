//
//  EpisodeToolsViewController.swift
//  Kurozora
//
//  Created by Khoren Katklian on 16/12/2026.
//  Copyright © 2026 Kurozora. All rights reserved.
//

import KurozoraKit
import UIKit

/// The screen where staff change many episodes of a season at once.
class EpisodeToolsViewController: SubSettingsViewController {
	// MARK: - Properties
	/// The identifier of the season.
	let seasonID: String

	/// The tools with the chosen tool's inputs and preview.
	private var form: EpisodeToolForm?

	/// The key of the chosen tool.
	private var tool = "add"

	/// The value of each input of the chosen tool.
	private var options: [String: String] = [:]

	/// The reason for the changes.
	private var note = ""

	/// The reload waiting to run.
	private var reloadTask: Task<Void, Never>?

	/// The format of date and time inputs.
	private let dateFormatter: DateFormatter = {
		let dateFormatter = DateFormatter()
		dateFormatter.locale = Locale(identifier: "en_US_POSIX")
		dateFormatter.timeZone = TimeZone(identifier: "Asia/Tokyo")
		dateFormatter.dateFormat = "yyyy-MM-dd'T'HH:mm"
		return dateFormatter
	}()

	// MARK: - Views
	/// The button that runs the tool.
	private var applyBarButtonItem: UIBarButtonItem!

	// MARK: - Initializers
	/// Creates the episode tools of the given season.
	///
	/// - Parameter seasonID: The identifier of the season.
	init(seasonID: String) {
		self.seasonID = seasonID
		super.init(style: .insetGrouped)
		self.title = L10n.episodeTools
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
		self._prefersActivityIndicatorHidden = false

		self.applyBarButtonItem = UIBarButtonItem(title: L10n.applyTool, primaryAction: UIAction { [weak self] _ in
			guard let self = self else { return }
			Task {
				await self.apply()
			}
		})
		self.applyBarButtonItem.style = .done
		self.applyBarButtonItem.isEnabled = false
		self.navigationItem.rightBarButtonItem = self.applyBarButtonItem

		Task { [weak self] in
			guard let self = self else { return }
			await self.loadForm()
		}
	}

	// MARK: - Functions
	/// Loads the chosen tool's inputs and preview.
	private func loadForm() async {
		defer {
			self._prefersActivityIndicatorHidden = true
		}

		do {
			let oldForm = self.form
			let form = try await KService.episodeToolForm(seasonID: self.seasonID, tool: self.tool, options: self.options).response().data
			self.form = form

			let isSameLayout = oldForm?.tool == form.tool
				&& oldForm?.takesNote == form.takesNote
				&& oldForm?.fields.map(\.key) == form.fields.map(\.key)
				&& oldForm?.fields.map(\.kind) == form.fields.map(\.kind)
			var hasStartingValues = false

			if !isSameLayout {
				hasStartingValues = self.fillStartingValues(of: form)
			}

			if isSameLayout, let optionsSection = self.sections.firstIndex(of: .options), let previewSection = self.sections.firstIndex(of: .preview) {
				let changedFieldRows = form.fields.indices.filter { index in
					let oldField = oldForm?.fields[safe: index]
					let field = form.fields[index]
					return oldField?.placeholder != field.placeholder
						|| oldField?.choices?.map(\.value) != field.choices?.map(\.value)
						|| oldField?.choices?.map(\.name) != field.choices?.map(\.name)
				}

				self.tableView.reloadSections([previewSection + self.headerSectionOffset], with: .none)
				self.tableView.reconfigureRows(at: changedFieldRows.map { IndexPath(row: $0, section: optionsSection + self.headerSectionOffset) })
			} else {
				self.tableView.reloadData()
			}

			self.updateApplyButtonState()

			if hasStartingValues {
				await self.loadForm()
			}
		} catch let error as APIError {
			self.presentAlertController(title: L10n.error, message: error.message)
		} catch {
			self.presentAlertController(title: L10n.error, message: error.localizedDescription)
		}
	}

	/// Gives the inputs without a usable value the value they start with.
	///
	/// - Parameter form: The loaded form.
	///
	/// - Returns: Whether any input changed.
	private func fillStartingValues(of form: EpisodeToolForm) -> Bool {
		var hasChanges = false

		for field in form.fields {
			guard let value = field.value, value != self.options[field.key] else { continue }
			let currentValue = self.options[field.key]
			let isUnknownChoice = field.kind == "choice" && !(field.choices ?? []).contains { $0.value == currentValue }

			if currentValue == nil || isUnknownChoice {
				self.options[field.key] = value
				hasChanges = true
			}
		}

		return hasChanges
	}

	/// Reloads the preview after the inputs settle.
	private func scheduleReload() {
		self.reloadTask?.cancel()
		self.reloadTask = Task { [weak self] in
			try? await Task.sleep(nanoseconds: 400_000_000)
			guard let self = self, !Task.isCancelled else { return }
			await self.loadForm()
		}
	}

	/// Updates the apply button's enabled state.
	private func updateApplyButtonState() {
		let hasNote = !self.note.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
		self.applyBarButtonItem.isEnabled = self.form?.canApply == true && (self.form?.takesNote != true || hasNote)
	}

	/// Runs the chosen tool.
	private func apply() async {
		self.view.endEditing(true)
		self.applyBarButtonItem.isEnabled = false

		do {
			let note = self.note.trimmingCharacters(in: .whitespacesAndNewlines)
			_ = try await KService.useEpisodeTool(seasonID: self.seasonID, tool: self.tool, options: self.options, note: note).response()
			self.navigationController?.popViewController(animated: true)
		} catch let error as APIError {
			self.updateApplyButtonState()
			self.presentAlertController(title: L10n.error, message: error.message)
		} catch {
			self.updateApplyButtonState()
			self.presentAlertController(title: L10n.error, message: error.localizedDescription)
		}
	}

	/// The sections the form shows.
	private var sections: [Section] {
		return self.form?.takesNote == true ? Section.allCases : Section.allCases.filter { $0 != .note }
	}

	/// The section at the given index of the table.
	///
	/// - Parameter section: The index of the section.
	///
	/// - Returns: The section.
	private func section(at section: Int) -> Section? {
		guard let contentSection = self.contentSection(for: section) else { return nil }
		return self.sections[safe: contentSection]
	}

	/// The menu of the tools.
	///
	/// - Returns: The menu.
	private func toolMenu() -> UIMenu {
		return UIMenu(children: (self.form?.tools ?? []).map { tool in
			UIAction(title: tool.name, state: tool.key == self.tool ? .on : .off) { [weak self] _ in
				guard let self = self, tool.key != self.tool else { return }
				self.tool = tool.key
				self.options = [:]
				Task {
					await self.loadForm()
				}
			}
		})
	}

	/// The placeholder of the note of the chosen tool.
	private var notePlaceholder: String {
		switch self.tool {
		case "move":
			return L10n.moveEpisodesNotePlaceholder
		case "move_season":
			return L10n.moveSeasonNotePlaceholder
		default:
			return L10n.episodeToolNotePlaceholder
		}
	}

	/// Opens the search of a search input.
	///
	/// - Parameter field: The input.
	private func openPicker(for field: EpisodeToolForm.Field) {
		let pickerViewController = CatalogEditorPickerViewController(kind: .season, entryID: self.seasonID, fieldKey: field.source ?? field.key, columnKey: nil, title: field.name)
		pickerViewController.delegate = self
		self.navigationController?.pushViewController(pickerViewController, animated: true)
	}

	/// Shows the current value of an input.
	///
	/// - Parameter field: The input.
	private func reconfigureRow(of field: EpisodeToolForm.Field) {
		guard let optionsSection = self.sections.firstIndex(of: .options), let row = self.form?.fields.firstIndex(where: { $0.key == field.key }) else { return }
		self.tableView.reconfigureRows(at: [IndexPath(row: row, section: optionsSection + self.headerSectionOffset)])
	}

	/// The menu of a choice input.
	///
	/// - Parameter field: The input.
	///
	/// - Returns: The menu.
	private func choiceMenu(for field: EpisodeToolForm.Field) -> UIMenu {
		return UIMenu(children: (field.choices ?? []).map { choice in
			UIAction(title: choice.name, state: self.options[field.key] == choice.value ? .on : .off) { [weak self] _ in
				guard let self = self else { return }
				self.options[field.key] = choice.value
				self.reconfigureRow(of: field)
				self.scheduleReload()
			}
		})
	}
}

// MARK: - KTableViewDataSource
extension EpisodeToolsViewController {
	override func registerCells(for tableView: UITableView) -> [UITableViewCell.Type] {
		return super.registerCells(for: tableView) + [
			CatalogEditorFieldCell.self,
			CatalogEditorTextFieldCell.self,
			CatalogEditorTextViewCell.self
		]
	}
}

// MARK: - UITableViewDataSource
extension EpisodeToolsViewController {
	override func numberOfSections(in tableView: UITableView) -> Int {
		return self.form == nil ? 0 : self.sections.count + self.headerSectionOffset
	}

	override func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int {
		switch self.section(at: section) {
		case .tool, .note:
			return 1
		case .options:
			return self.form?.fields.count ?? 0
		case .preview:
			return self.form?.blockers.isEmpty == false ? (self.form?.blockers.count ?? 0) : (self.form?.rows.count ?? 0)
		case .none:
			return 0
		}
	}

	override func tableView(_ tableView: UITableView, titleForHeaderInSection section: Int) -> String? {
		switch self.section(at: section) {
		case .preview:
			return self.form?.summary
		default:
			return nil
		}
	}

	override func tableView(_ tableView: UITableView, titleForFooterInSection section: Int) -> String? {
		switch self.section(at: section) {
		case .tool:
			return self.form?.description
		default:
			return nil
		}
	}

	override func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
		switch self.section(at: indexPath.section) {
		case .tool:
			let cell = tableView.dequeueReusableCell(withIdentifier: CatalogEditorFieldCell.self, for: indexPath)
			let toolName = self.form?.tools.first { $0.key == self.tool }?.name ?? ""
			cell?.configure(title: L10n.episodeTool, help: nil)
			cell?.showMenu(title: toolName, menu: self.toolMenu())
			return cell ?? UITableViewCell()
		case .options:
			guard let field = self.form?.fields[safe: indexPath.row] else { return UITableViewCell() }

			switch field.kind {
			case "choice":
				let cell = tableView.dequeueReusableCell(withIdentifier: CatalogEditorFieldCell.self, for: indexPath)
				let choiceName = field.choices?.first { $0.value == self.options[field.key] }?.name ?? L10n.noValue
				cell?.configure(title: field.name, help: nil)
				cell?.showMenu(title: choiceName, menu: self.choiceMenu(for: field))
				return cell ?? UITableViewCell()
			case "search":
				let cell = tableView.dequeueReusableCell(withIdentifier: CatalogEditorFieldCell.self, for: indexPath)
				cell?.configure(title: field.name, help: nil, isSelectable: true)
				cell?.showDetail(field.choices?.first?.name ?? L10n.noValue)
				return cell ?? UITableViewCell()
			case "dateTime":
				let cell = tableView.dequeueReusableCell(withIdentifier: CatalogEditorFieldCell.self, for: indexPath)
				cell?.delegate = self

				guard let date = self.options[field.key].flatMap({ self.dateFormatter.date(from: $0) }) else {
					cell?.configure(title: field.name, help: nil)
					cell?.selectionStyle = .default
					cell?.showDetail(L10n.noValue)
					return cell ?? UITableViewCell()
				}

				cell?.configure(title: field.name, help: nil)
				cell?.showDatePicker(date: date, mode: .dateAndTime)
				cell?.datePicker.timeZone = self.dateFormatter.timeZone
				return cell ?? UITableViewCell()
			default:
				let cell = tableView.dequeueReusableCell(withIdentifier: CatalogEditorTextFieldCell.self, for: indexPath)
				cell?.delegate = self
				cell?.configure(title: field.name, help: nil, text: self.options[field.key] ?? "", placeholder: field.placeholder ?? field.name, keyboardType: .numbersAndPunctuation)
				return cell ?? UITableViewCell()
			}
		case .preview:
			let cell = tableView.dequeueReusableCell(withIdentifier: CatalogEditorFieldCell.self, for: indexPath)

			if let blocker = self.form?.blockers[safe: indexPath.row] {
				cell?.configure(title: blocker, help: nil)
			} else {
				let row = self.form?.rows[safe: indexPath.row]
				cell?.configure(title: row?.title, help: row?.detail)
			}

			return cell ?? UITableViewCell()
		case .note:
			let cell = tableView.dequeueReusableCell(withIdentifier: CatalogEditorTextViewCell.self, for: indexPath)
			cell?.delegate = self
			cell?.configure(title: L10n.contributionNote, help: nil, text: self.note, placeholder: self.notePlaceholder)
			return cell ?? UITableViewCell()
		case .none:
			return UITableViewCell()
		}
	}
}

// MARK: - UITableViewDelegate
extension EpisodeToolsViewController {
	override func tableView(_ tableView: UITableView, didSelectRowAt indexPath: IndexPath) {
		tableView.deselectRow(at: indexPath, animated: true)

		switch self.section(at: indexPath.section) {
		case .options:
			guard let field = self.form?.fields[safe: indexPath.row] else { return }

			switch field.kind {
			case "search":
				self.openPicker(for: field)
			case "dateTime" where self.options[field.key] == nil:
				self.options[field.key] = self.dateFormatter.string(from: Date())
				self.tableView.reloadRows(at: [indexPath], with: .automatic)
				self.scheduleReload()
			default:
				let cell = tableView.cellForRow(at: indexPath) as? CatalogEditorTextFieldCell
				cell?.textView.becomeFirstResponder()
			}
		default:
			break
		}
	}
}

// MARK: - CatalogEditorTextFieldCellDelegate
extension EpisodeToolsViewController: CatalogEditorTextFieldCellDelegate {
	func catalogEditorTextFieldCell(_ cell: CatalogEditorTextFieldCell, didChangeText text: String) {
		guard
			let indexPath = self.tableView.indexPath(for: cell),
			let field = self.form?.fields[safe: indexPath.row]
		else { return }

		let text = text.trimmingCharacters(in: .whitespacesAndNewlines)
		self.options[field.key] = text.isEmpty ? nil : text
		self.scheduleReload()
	}

	func catalogEditorTextFieldCellDidChangeHeight(_ cell: CatalogEditorTextFieldCell) {
		self.tableView.performBatchUpdates(nil)
	}

	func catalogEditorTextFieldCellDidReturn(_ cell: CatalogEditorTextFieldCell) {
		cell.textView.resignFirstResponder()
	}
}

// MARK: - CatalogEditorFieldCellDelegate
extension EpisodeToolsViewController: CatalogEditorFieldCellDelegate {
	func catalogEditorFieldCell(_ cell: CatalogEditorFieldCell, didChangeDate date: Date) {
		guard
			let indexPath = self.tableView.indexPath(for: cell),
			let field = self.form?.fields[safe: indexPath.row]
		else { return }

		self.options[field.key] = self.dateFormatter.string(from: date)
		self.scheduleReload()
	}
}

// MARK: - CatalogEditorPickerViewControllerDelegate
extension EpisodeToolsViewController: CatalogEditorPickerViewControllerDelegate {
	func catalogEditorPickerViewController(_ viewController: CatalogEditorPickerViewController, didPick match: EditableMatch) {
		guard let field = self.form?.fields.first(where: { ($0.source ?? $0.key) == viewController.fieldKey }) else { return }

		self.options[field.key] = match.value.stringValue

		// The choices of the other inputs follow the picked record.
		for choiceField in self.form?.fields ?? [] where choiceField.kind == "choice" {
			self.options[choiceField.key] = choiceField.value
		}

		self.navigationController?.popViewController(animated: true)

		Task {
			await self.loadForm()
		}
	}
}

// MARK: - CatalogEditorTextViewCellDelegate
extension EpisodeToolsViewController: CatalogEditorTextViewCellDelegate {
	func catalogEditorTextViewCell(_ cell: CatalogEditorTextViewCell, didChangeText text: String) {
		self.note = text
		self.updateApplyButtonState()
		self.tableView.performBatchUpdates(nil)
	}
}

// MARK: - Section
private extension EpisodeToolsViewController {
	enum Section: CaseIterable {
		/// The tool picker.
		case tool

		/// The tool's inputs.
		case options

		/// What the tool would change.
		case preview

		/// The note.
		case note
	}
}
