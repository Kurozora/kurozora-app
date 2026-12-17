//
//  CatalogEditorViewController+TableView.swift
//  Kurozora
//
//  Created by Khoren Katklian on 16/12/2026.
//  Copyright © 2026 Kurozora. All rights reserved.
//

import KurozoraKit
import UIKit

// MARK: - Rows
extension CatalogEditorViewController {
	/// The rows of a section of the table.
	///
	/// - Parameter section: The section of the table.
	///
	/// - Returns: The rows of the section.
	func rows(inSection section: Int) -> [CatalogEditorRow] {
		guard
			let contentSection = self.contentSection(for: section),
			self.cards.indices.contains(contentSection)
		else { return [] }

		let card = self.cards[contentSection]

		if card.isTranslationCard {
			return self.translationRows(of: card)
		}

		return card.fieldKeys.flatMap { self.rows(of: $0) }
	}

	/// The rows of a field.
	///
	/// - Parameter key: The key of the field.
	///
	/// - Returns: The rows of the field.
	func rows(of key: String) -> [CatalogEditorRow] {
		guard let field = self.fields[key] else { return [] }

		switch field.kind {
		case .list:
			let count = self.values[key]?.arrayValue?.count ?? 0
			return (0 ..< count).map { .listItem(key, $0) } + [.addListItem(key)]
		case .relations:
			let count = self.values[key]?.arrayValue?.count ?? 0
			let isCollapsed = count > self.relationPreviewCount && !self.expandedRelationKeys.contains(key)
			let moreRows: [CatalogEditorRow] = isCollapsed ? [.moreRelations(key)] : []
			let addRows: [CatalogEditorRow] = self.entryID == nil ? [] : [.addRelation(key)]
			return (0 ..< (isCollapsed ? self.relationPreviewCount : count)).map { .relation(key, $0) } + moreRows + addRows
		case .rows:
			var rows: [CatalogEditorRow] = self.shownRows(of: key).indices.map { .row(key, $0) }

			if (self.loadedRows[key]?.count ?? 0) < (field.rowCount ?? 0) {
				rows.append(.moreRows(key))
			}

			rows.append(.addRow(key))
			return rows
		case .images:
			let uploadRows: [CatalogEditorRow] = (self.imageUploads[key] ?? []).map { .imageUpload(key, $0.id) }
			let addRows: [CatalogEditorRow] = self.entryID == nil ? [] : [.addImage(key)]
			return self.listedImageUUIDs(of: key).map { .image(key, $0) } + uploadRows + addRows
		case .imageOrder, .unknown, .none:
			return []
		default:
			return [.field(key)]
		}
	}

	/// The row at the given index path.
	///
	/// - Parameter indexPath: The index path of the row.
	///
	/// - Returns: The row and its field.
	func row(at indexPath: IndexPath) -> (row: CatalogEditorRow, field: EditableField)? {
		let rows = self.rows(inSection: indexPath.section)

		guard
			rows.indices.contains(indexPath.row),
			let field = self.fields[rows[indexPath.row].fieldKey]
		else { return nil }

		return (row: rows[indexPath.row], field: field)
	}

	/// Updates the table after the rows of a section changed.
	///
	/// - Parameters:
	///    - section: The section of the table.
	///    - oldRows: The rows the section had.
	func updateRows(inSection section: Int, from oldRows: [CatalogEditorRow]) {
		let newRows = self.rows(inSection: section)
		var deletedIndexPaths: [IndexPath] = []
		var insertedIndexPaths: [IndexPath] = []

		for change in newRows.difference(from: oldRows) {
			switch change {
			case .remove(let offset, _, _):
				deletedIndexPaths.append(IndexPath(row: offset, section: section))
			case .insert(let offset, _, _):
				insertedIndexPaths.append(IndexPath(row: offset, section: section))
			}
		}

		self.tableView.performBatchUpdates {
			self.tableView.deleteRows(at: deletedIndexPaths, with: .fade)
			self.tableView.insertRows(at: insertedIndexPaths, with: .fade)
		} completion: { _ in
			let shownIndexPaths = newRows.indices
				.map { IndexPath(row: $0, section: section) }
				.filter { !insertedIndexPaths.contains($0) }
			self.tableView.reconfigureRows(at: shownIndexPaths)
		}

		self.updateReviewButtonState()
	}

	/// Shows a section's new rows in the cells already on screen.
	///
	/// - Parameters:
	///    - section: The section of the table.
	///    - oldRows: The rows the section had.
	func replaceRows(inSection section: Int, from oldRows: [CatalogEditorRow]) {
		let newRows = self.rows(inSection: section)
		let keptCount = min(oldRows.count, newRows.count)
		let indexPaths = { (rows: Range<Int>) in
			rows.map { IndexPath(row: $0, section: section) }
		}

		self.tableView.performBatchUpdates {
			self.tableView.reconfigureRows(at: indexPaths(0 ..< keptCount))
			self.tableView.deleteRows(at: indexPaths(keptCount ..< oldRows.count), with: .fade)
			self.tableView.insertRows(at: indexPaths(keptCount ..< newRows.count), with: .fade)
		}

		self.updateReviewButtonState()
	}

	/// The section of the table holding a field.
	///
	/// - Parameter key: The key of the field.
	///
	/// - Returns: The section of the table.
	func section(of key: String) -> Int? {
		guard let contentSection = self.cards.firstIndex(where: { $0.fieldKeys.contains(key) }) else { return nil }
		return contentSection + self.headerSectionOffset
	}

	/// Changes a field's value and updates its rows.
	///
	/// - Parameters:
	///    - key: The key of the field.
	///    - change: The change to make.
	func changeRows(of key: String, _ change: () -> Void) {
		guard let section = self.section(of: key) else {
			change()
			return
		}

		let oldRows = self.rows(inSection: section)
		change()
		self.updateRows(inSection: section, from: oldRows)
	}

	/// Changes a field's value and shows its rows in the cells already on screen.
	///
	/// - Parameters:
	///    - key: The key of the field.
	///    - change: The change to make.
	func changeRowsInPlace(of key: String, _ change: () -> Void) {
		guard let section = self.section(of: key) else {
			change()
			return
		}

		let oldRows = self.rows(inSection: section)
		change()
		self.replaceRows(inSection: section, from: oldRows)
	}

	/// The format of a date field's values.
	///
	/// - Parameter kind: The kind of the field.
	///
	/// - Returns: The formatter of the field's values.
	func dateFormatter(for kind: EditableField.Kind?) -> DateFormatter {
		let dateFormatter = DateFormatter()
		dateFormatter.locale = Locale(identifier: "en_US_POSIX")
		dateFormatter.timeZone = TimeZone(identifier: "UTC")

		switch kind {
		case .time:
			dateFormatter.dateFormat = "HH:mm:ss"
		case .dateTime:
			dateFormatter.dateFormat = "yyyy-MM-dd HH:mm:ss"
		default:
			dateFormatter.dateFormat = "yyyy-MM-dd"
		}

		return dateFormatter
	}

	/// The value a text input holds.
	///
	/// - Parameters:
	///    - text: The text of the input.
	///    - kind: The kind of the field.
	///
	/// - Returns: The value of the text.
	func value(ofText text: String, kind: EditableField.Kind?) -> ContributionValue {
		let text = text.trimmingCharacters(in: .whitespacesAndNewlines)

		guard !text.isEmpty else { return .null }

		switch kind {
		case .number:
			return Int(text).map { .int($0) } ?? .string(text)
		case .decimal:
			return Double(text).map { .double($0) } ?? .string(text)
		default:
			return .string(text)
		}
	}

	/// Opens the search of the records a field can pick.
	///
	/// - Parameter field: The field to pick for.
	func openPicker(for field: EditableField) {
		guard let entryID = self.entryID else { return }

		let pickerViewController = CatalogEditorPickerViewController(kind: self.kind, entryID: entryID, fieldKey: field.field, columnKey: nil, title: field.name)
		pickerViewController.delegate = self
		self.navigationController?.pushViewController(pickerViewController, animated: true)
	}

	/// Opens the editor of a row of a row list.
	///
	/// - Parameters:
	///    - field: The row list.
	///    - index: The index of the shown row to edit.
	func openRowEditor(for field: EditableField, at index: Int?) {
		guard let entryID = self.entryID else { return }

		let shownRow = index.flatMap { index in self.shownRows(of: field.field).indices.contains(index) ? self.shownRows(of: field.field)[index] : nil }
		let rowEditorViewController = CatalogEditorRowEditorViewController(
			kind: self.kind,
			entryID: entryID,
			field: field,
			rowValue: shownRow?.value,
			rowDescription: shownRow?.description
		)
		rowEditorViewController.delegate = self
		self.navigationController?.pushViewController(rowEditorViewController, animated: true)
	}

	/// Removes a shown row of a row list.
	///
	/// - Parameters:
	///    - key: The key of the row list.
	///    - index: The index of the shown row.
	func removeRow(of key: String, at index: Int) {
		let shownRows = self.shownRows(of: key)

		guard shownRows.indices.contains(index) else { return }

		let shownRow = shownRows[index]

		if shownRow.isAdded, let addedIndex = self.addedRows[key]?.firstIndex(of: shownRow.value) {
			self.addedRows[key]?.remove(at: addedIndex)
			self.addedRowDescriptions[key]?.remove(at: addedIndex)
		} else {
			self.removedRows[key, default: []].append(shownRow.value)
		}
	}
}

// MARK: - KTableViewDataSource
extension CatalogEditorViewController {
	override func registerCells(for tableView: UITableView) -> [UITableViewCell.Type] {
		return super.registerCells(for: tableView) + [
			CatalogEditorFieldCell.self,
			CatalogEditorImageCell.self,
			CatalogEditorTextFieldCell.self,
			CatalogEditorTextViewCell.self
		]
	}
}

// MARK: - UITableViewDataSource
extension CatalogEditorViewController {
	override func numberOfSections(in tableView: UITableView) -> Int {
		return self.cards.count + self.headerSectionOffset
	}

	override func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int {
		return self.rows(inSection: section).count
	}

	override func tableView(_ tableView: UITableView, titleForHeaderInSection section: Int) -> String? {
		guard
			let contentSection = self.contentSection(for: section),
			self.cards.indices.contains(contentSection)
		else { return nil }

		return self.cards[contentSection].name
	}

	override func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
		guard let (row, field) = self.row(at: indexPath) else { return UITableViewCell() }

		switch row {
		case .field:
			return self.fieldCell(for: field, at: indexPath)
		case .listItem(let key, let index):
			let cell = self.tableView.dequeueReusableCell(withIdentifier: CatalogEditorFieldCell.self, for: indexPath)
			cell?.configure(title: self.values[key]?.arrayValue?[safe: index]?.stringValue, help: nil)
			return cell ?? UITableViewCell()
		case .addListItem:
			let cell = self.tableView.dequeueReusableCell(withIdentifier: CatalogEditorTextFieldCell.self, for: indexPath)
			cell?.delegate = self
			cell?.configure(title: nil, help: nil, text: "", placeholder: L10n.addToList(field.name), keyboardType: field.field.hasSuffix("_urls") ? .URL : .default)
			return cell ?? UITableViewCell()
		case .relation(let key, let index):
			let cell = self.tableView.dequeueReusableCell(withIdentifier: CatalogEditorFieldCell.self, for: indexPath)
			let value = self.values[key]?.arrayValue?[safe: index]
			cell?.configure(title: value.flatMap { self.entryNames[key]?[$0] } ?? value?.stringValue, help: nil)
			return cell ?? UITableViewCell()
		case .row(let key, let index):
			let cell = self.tableView.dequeueReusableCell(withIdentifier: CatalogEditorFieldCell.self, for: indexPath)
			let shownRow = self.shownRows(of: key)[safe: index]
			cell?.configure(title: shownRow?.description.text, help: shownRow?.description.detail, isSelectable: true)
			return cell ?? UITableViewCell()
		case .moreRows, .moreRelations:
			let cell = self.tableView.dequeueReusableCell(withIdentifier: CatalogEditorFieldCell.self, for: indexPath)
			cell?.configureAction(title: L10n.showMoreRows)
			return cell ?? UITableViewCell()
		case .addRelation, .addRow:
			let cell = self.tableView.dequeueReusableCell(withIdentifier: CatalogEditorFieldCell.self, for: indexPath)
			cell?.configureAction(title: L10n.addToList(field.name))
			return cell ?? UITableViewCell()
		case .image(let key, let uuid):
			let cell = self.tableView.dequeueReusableCell(withIdentifier: CatalogEditorImageCell.self, for: indexPath)
			let image = self.imageDetails[key]?[uuid]
			let isStaged = (self.stagedImageUUIDs[key] ?? []).contains(uuid)
			let isRemoved = (self.removedImageUUIDs[key] ?? []).contains(uuid)
			let isEdited = self.editedImageProperties[key]?[uuid] != nil
			let detail: String?

			if isStaged {
				detail = L10n.new
			} else if isRemoved {
				detail = L10n.imageRemoved
			} else {
				detail = isEdited ? L10n.imageEdited : nil
			}

			cell?.configure(imageURL: image?.thumbnailURL ?? image?.url, placeholder: self.uploadedImageThumbnails[uuid], aspectRatio: self.imageAspectRatio(of: uuid, in: key), title: self.imageTitle(of: uuid, in: key), detail: detail, isRemoved: isRemoved)
			cell?.selectionStyle = isStaged || isRemoved ? .none : .default
			return cell ?? UITableViewCell()
		case .imageUpload(let key, let id):
			let cell = self.tableView.dequeueReusableCell(withIdentifier: CatalogEditorImageCell.self, for: indexPath)

			if let upload = self.imageUploads[key]?.first(where: { $0.id == id }) {
				let title = "\(Int(upload.pixelSize.width)) × \(Int(upload.pixelSize.height))"
				cell?.configure(image: upload.thumbnail, aspectRatio: upload.aspectRatio, title: title, detail: L10n.uploadingImage, progress: Float(upload.progress))
			}

			cell?.selectionStyle = .none
			return cell ?? UITableViewCell()
		case .addImage(let key):
			let canUpload = !self.isUploadingImages(to: key) && (self.stagedImageUUIDs[key] ?? []).count < self.imageUploadLimit
			let cell = self.tableView.dequeueReusableCell(withIdentifier: CatalogEditorFieldCell.self, for: indexPath)
			cell?.configureAction(title: L10n.addToList(field.name), isEnabled: canUpload)
			return cell ?? UITableViewCell()
		case .language:
			let cell = self.tableView.dequeueReusableCell(withIdentifier: CatalogEditorFieldCell.self, for: indexPath)
			cell?.configure(title: L10n.titleLanguage, help: nil)
			cell?.showMenu(title: self.shownLocale.map { self.languageName(of: $0) } ?? L10n.noValue, menu: self.languageMenu())
			return cell ?? UITableViewCell()
		case .removeLanguage(let key):
			let cell = self.tableView.dequeueReusableCell(withIdentifier: CatalogEditorFieldCell.self, for: indexPath)
			let locale = CatalogEditorTranslationKey(key: key)?.locale ?? ""
			cell?.configureAction(title: L10n.removeLanguage(self.languageName(of: locale)), isDestructive: true)
			return cell ?? UITableViewCell()
		}
	}

	/// The cell of a field's input.
	///
	/// - Parameters:
	///    - field: The field.
	///    - indexPath: The index path of the cell.
	///
	/// - Returns: The cell.
	private func fieldCell(for field: EditableField, at indexPath: IndexPath) -> UITableViewCell {
		let value = self.values[field.field] ?? .null

		switch field.kind {
		case .longText:
			let cell = self.tableView.dequeueReusableCell(withIdentifier: CatalogEditorTextViewCell.self, for: indexPath)
			cell?.delegate = self
			cell?.configure(title: self.rowTitle(of: field), help: field.help, text: value.stringValue ?? "", placeholder: self.placeholder(of: field))
			return cell ?? UITableViewCell()
		case .choice:
			let cell = self.tableView.dequeueReusableCell(withIdentifier: CatalogEditorFieldCell.self, for: indexPath)
			cell?.configure(title: field.name, help: field.help)
			cell?.showMenu(title: self.displayText(of: value, for: field) ?? L10n.noValue, menu: self.choiceMenu(for: field, value: value))
			return cell ?? UITableViewCell()
		case .switch:
			let cell = self.tableView.dequeueReusableCell(withIdentifier: CatalogEditorFieldCell.self, for: indexPath)
			cell?.delegate = self
			cell?.configure(title: field.name, help: field.help)
			cell?.showSwitch(isOn: value.boolValue ?? false)
			return cell ?? UITableViewCell()
		case .color:
			let hexString = value.stringValue
			let cell = self.tableView.dequeueReusableCell(withIdentifier: CatalogEditorFieldCell.self, for: indexPath)
			cell?.delegate = self
			cell?.configure(title: field.name, help: field.help)
			cell?.showDetail(hexString ?? L10n.noValue)
			cell?.showColorWell(color: hexString.flatMap { UIColor(hexString: $0) }, title: field.name)
			return cell ?? UITableViewCell()
		case .date, .dateTime, .time:
			let cell = self.tableView.dequeueReusableCell(withIdentifier: CatalogEditorFieldCell.self, for: indexPath)
			cell?.delegate = self

			guard let date = value.stringValue.flatMap({ self.dateFormatter(for: field.kind).date(from: $0) }) else {
				cell?.configure(title: field.name, help: field.help, isSelectable: false)
				cell?.selectionStyle = .default
				cell?.showDetail(L10n.noValue)
				return cell ?? UITableViewCell()
			}

			cell?.configure(title: field.name, help: field.help)
			cell?.showDatePicker(date: date, mode: field.kind == .time ? .time : field.kind == .dateTime ? .dateAndTime : .date)
			return cell ?? UITableViewCell()
		case .entry:
			let cell = self.tableView.dequeueReusableCell(withIdentifier: CatalogEditorFieldCell.self, for: indexPath)
			cell?.configure(title: field.name, help: field.help, isSelectable: self.entryID != nil)
			cell?.showDetail(self.displayText(of: value, for: field) ?? L10n.noValue)
			return cell ?? UITableViewCell()
		default:
			let cell = self.tableView.dequeueReusableCell(withIdentifier: CatalogEditorTextFieldCell.self, for: indexPath)
			let keyboardType: UIKeyboardType

			switch field.kind {
			case .number:
				keyboardType = .numberPad
			case .decimal:
				keyboardType = .decimalPad
			default:
				keyboardType = field.field.hasSuffix("url") ? .URL : .default
			}

			cell?.delegate = self
			cell?.configure(title: self.rowTitle(of: field), help: field.help, text: value.stringValue ?? "", placeholder: self.placeholder(of: field), prefix: field.prefix, keyboardType: keyboardType)
			return cell ?? UITableViewCell()
		}
	}

	/// The name a field's row shows.
	///
	/// - Parameter field: The field.
	///
	/// - Returns: The name of the field.
	func rowTitle(of field: EditableField) -> String {
		guard CatalogEditorTranslationKey(key: field.field) != nil else { return field.name }
		return field.name.replacingOccurrences(of: #"\s*\([^()]*\)$"#, with: "", options: .regularExpression)
	}

	/// The placeholder of a field's input.
	///
	/// - Parameter field: The field.
	///
	/// - Returns: The placeholder text.
	func placeholder(of field: EditableField) -> String {
		let savedText = self.seenValues[field.field]?.stringValue ?? ""
		return savedText.isEmpty ? self.rowTitle(of: field) : savedText
	}

	/// The menu of a choice field.
	///
	/// - Parameters:
	///    - field: The field.
	///    - value: The value the field holds.
	///
	/// - Returns: The menu.
	private func choiceMenu(for field: EditableField, value: ContributionValue) -> UIMenu {
		var actions: [UIAction] = []

		if !field.isRequired {
			actions.append(UIAction(title: L10n.noValue, state: value.isEmpty ? .on : .off) { [weak self] _ in
				guard let self = self else { return }
				self.setChoice(.null, for: field)
			})
		}

		for choice in field.choices ?? [] {
			actions.append(UIAction(title: choice.name, state: choice.value == value ? .on : .off) { [weak self] _ in
				guard let self = self else { return }
				self.setChoice(choice.value, for: field)
			})
		}

		return UIMenu(children: actions)
	}

	/// Sets the value of a choice field and shows it.
	///
	/// - Parameters:
	///    - value: The new value.
	///    - field: The field.
	private func setChoice(_ value: ContributionValue, for field: EditableField) {
		self.setValue(value, for: field.field)

		guard let section = self.section(of: field.field), let row = self.rows(inSection: section).firstIndex(of: .field(field.field)) else { return }
		self.tableView.reconfigureRows(at: [IndexPath(row: row, section: section)])
	}
}

// MARK: - UITableViewDelegate
extension CatalogEditorViewController {
	override func tableView(_ tableView: UITableView, didSelectRowAt indexPath: IndexPath) {
		tableView.deselectRow(at: indexPath, animated: true)

		guard let (row, field) = self.row(at: indexPath) else { return }

		switch row {
		case .field(let key):
			switch field.kind {
			case .date, .dateTime, .time:
				guard self.values[key]?.isEmpty ?? true else { return }
				self.setValue(.string(self.dateFormatter(for: field.kind).string(from: Date())), for: key)
				self.tableView.reloadRows(at: [indexPath], with: .automatic)
			case .entry:
				self.openPicker(for: field)
			default:
				let cell = self.tableView.cellForRow(at: indexPath) as? CatalogEditorTextFieldCell
				cell?.textView.becomeFirstResponder()
			}
		case .addRelation:
			self.openPicker(for: field)
		case .row(_, let index):
			self.openRowEditor(for: field, at: index)
		case .addRow:
			self.openRowEditor(for: field, at: nil)
		case .moreRows(let key):
			Task { [weak self] in
				guard let self = self else { return }
				let oldRows = self.rows(inSection: indexPath.section)
				await self.loadMoreRows(of: key)
				self.updateRows(inSection: indexPath.section, from: oldRows)
			}
		case .moreRelations(let key):
			self.changeRows(of: key) {
				self.expandedRelationKeys.insert(key)
			}
		case .addImage(let key):
			guard
				!self.isUploadingImages(to: key),
				(self.stagedImageUUIDs[key] ?? []).count < self.imageUploadLimit
			else { return }
			self.openPhotoPicker(for: key)
		case .image(let key, let uuid):
			guard
				!(self.stagedImageUUIDs[key] ?? []).contains(uuid),
				!(self.removedImageUUIDs[key] ?? []).contains(uuid),
				let image = self.imageDetails[key]?[uuid],
				let properties = self.editedImageProperties[key]?[uuid] ?? self.savedImageProperties(of: uuid, in: key)
			else { return }

			let imageDetailsViewController = CatalogEditorImageDetailsViewController(fieldKey: key, image: image, properties: properties)
			imageDetailsViewController.delegate = self
			self.navigationController?.pushViewController(imageDetailsViewController, animated: true)
		case .removeLanguage(let key):
			guard let locale = CatalogEditorTranslationKey(key: key)?.locale else { return }
			self.removeLanguage(locale)
		default:
			break
		}
	}

	override func tableView(_ tableView: UITableView, trailingSwipeActionsConfigurationForRowAt indexPath: IndexPath) -> UISwipeActionsConfiguration? {
		guard let (row, field) = self.row(at: indexPath) else { return nil }
		var actions: [UIContextualAction] = []

		switch row {
		case .listItem(let key, let index), .relation(let key, let index):
			actions.append(UIContextualAction(style: .destructive, title: L10n.removeEntry) { [weak self] _, _, completion in
				guard let self = self else { return }
				self.changeRows(of: key) {
					var items = self.values[key]?.arrayValue ?? []

					if items.indices.contains(index) {
						items.remove(at: index)
					}

					self.values[key] = .array(items)
				}
				completion(true)
			})
		case .row(let key, let index):
			actions.append(UIContextualAction(style: .destructive, title: L10n.removeEntry) { [weak self] _, _, completion in
				guard let self = self else { return }
				self.changeRows(of: key) {
					self.removeRow(of: key, at: index)
				}
				completion(true)
			})
		case .image(let key, let uuid) where (self.removedImageUUIDs[key] ?? []).contains(uuid):
			let undoAction = UIContextualAction(style: .normal, title: L10n.undoChange) { [weak self] _, _, completion in
				guard let self = self else { return }
				self.changeRows(of: key) {
					self.removedImageUUIDs[key]?.removeAll { $0 == uuid }
				}
				completion(true)
			}
			undoAction.backgroundColor = KThemePicker.tintColor.colorValue
			actions.append(undoAction)
		case .image(let key, let uuid):
			actions.append(UIContextualAction(style: .destructive, title: L10n.removeEntry) { [weak self] _, _, completion in
				guard let self = self else { return }
				self.changeRows(of: key) {
					if let stagedIndex = self.stagedImageUUIDs[key]?.firstIndex(of: uuid) {
						self.stagedImageUUIDs[key]?.remove(at: stagedIndex)
						self.removeStagedImage(uuid)
					} else {
						self.removedImageUUIDs[key, default: []].append(uuid)
						self.editedImageProperties[key]?[uuid] = nil
					}
				}
				completion(true)
			})

			if self.editedImageProperties[key]?[uuid] != nil {
				let undoAction = UIContextualAction(style: .normal, title: L10n.undoChange) { [weak self] _, _, completion in
					guard let self = self else { return }
					self.editedImageProperties[key]?[uuid] = nil
					self.updateReviewButtonState()
					self.tableView.reloadRows(at: [indexPath], with: .automatic)
					completion(true)
				}
				undoAction.backgroundColor = KThemePicker.tintColor.colorValue
				actions.append(undoAction)
			}
		case .field(let key):
			if self.values[key] != self.seenValues[key] {
				let undoAction = UIContextualAction(style: .normal, title: L10n.undoChange) { [weak self] _, _, completion in
					guard let self = self else { return }
					self.setValue(self.seenValues[key] ?? .null, for: key)
					self.tableView.reloadRows(at: [indexPath], with: .automatic)
					completion(true)
				}
				undoAction.backgroundColor = KThemePicker.tintColor.colorValue
				actions.append(undoAction)
			}

			if !(self.values[key]?.isEmpty ?? true), !field.isRequired {
				actions.append(UIContextualAction(style: .destructive, title: L10n.clearValue) { [weak self] _, _, completion in
					guard let self = self else { return }
					self.setValue(.null, for: key)
					self.tableView.reloadRows(at: [indexPath], with: .automatic)
					completion(true)
				})
			}
		default:
			break
		}

		return actions.isEmpty ? nil : UISwipeActionsConfiguration(actions: actions)
	}
}

// MARK: - CatalogEditorTextFieldCellDelegate
extension CatalogEditorViewController: CatalogEditorTextFieldCellDelegate {
	func catalogEditorTextFieldCell(_ cell: CatalogEditorTextFieldCell, didChangeText text: String) {
		guard
			let indexPath = self.tableView.indexPath(for: cell),
			let (row, field) = self.row(at: indexPath)
		else { return }

		switch row {
		case .field(let key):
			self.setValue(self.value(ofText: text, kind: field.kind), for: key)
		default:
			break
		}
	}

	func catalogEditorTextFieldCellDidChangeHeight(_ cell: CatalogEditorTextFieldCell) {
		self.tableView.performBatchUpdates(nil)
	}

	func catalogEditorTextFieldCellDidReturn(_ cell: CatalogEditorTextFieldCell) {
		guard
			let indexPath = self.tableView.indexPath(for: cell),
			let (row, _) = self.row(at: indexPath)
		else { return }

		switch row {
		case .addListItem(let key):
			let text = cell.textView.text.trimmingCharacters(in: .whitespacesAndNewlines)

			guard !text.isEmpty else {
				cell.textView.resignFirstResponder()
				return
			}

			cell.clearText()
			self.changeRows(of: key) {
				self.values[key] = .array((self.values[key]?.arrayValue ?? []) + [.string(text)])
			}
		default:
			cell.textView.resignFirstResponder()
		}
	}
}

// MARK: - CatalogEditorTextViewCellDelegate
extension CatalogEditorViewController: CatalogEditorTextViewCellDelegate {
	func catalogEditorTextViewCell(_ cell: CatalogEditorTextViewCell, didChangeText text: String) {
		guard
			let indexPath = self.tableView.indexPath(for: cell),
			let (row, field) = self.row(at: indexPath)
		else { return }

		switch row {
		case .field(let key):
			self.setValue(self.value(ofText: text, kind: field.kind), for: key)
			self.tableView.performBatchUpdates(nil)
		default:
			break
		}
	}
}

// MARK: - CatalogEditorFieldCellDelegate
extension CatalogEditorViewController: CatalogEditorFieldCellDelegate {
	func catalogEditorFieldCell(_ cell: CatalogEditorFieldCell, didToggle isOn: Bool) {
		guard
			let indexPath = self.tableView.indexPath(for: cell),
			let (row, _) = self.row(at: indexPath)
		else { return }

		switch row {
		case .field(let key):
			self.setValue(.bool(isOn), for: key)
		default:
			break
		}
	}

	func catalogEditorFieldCell(_ cell: CatalogEditorFieldCell, didChangeDate date: Date) {
		guard
			let indexPath = self.tableView.indexPath(for: cell),
			let (row, field) = self.row(at: indexPath)
		else { return }

		switch row {
		case .field(let key):
			self.setValue(.string(self.dateFormatter(for: field.kind).string(from: date)), for: key)
		default:
			break
		}
	}

	func catalogEditorFieldCell(_ cell: CatalogEditorFieldCell, didPickColor color: UIColor?) {
		guard
			let indexPath = self.tableView.indexPath(for: cell),
			let (row, _) = self.row(at: indexPath)
		else { return }

		switch row {
		case .field(let key):
			self.setValue(color.map { .string($0.hexString) } ?? .null, for: key)
			cell.showDetail(color?.hexString ?? L10n.noValue)
		default:
			break
		}
	}
}

// MARK: - CatalogEditorPickerViewControllerDelegate
extension CatalogEditorViewController: CatalogEditorPickerViewControllerDelegate {
	func catalogEditorPickerViewController(_ viewController: CatalogEditorPickerViewController, didPick match: EditableMatch) {
		guard let field = self.fields[viewController.fieldKey] else { return }
		self.entryNames[field.field, default: [:]][match.value] = match.name

		switch field.kind {
		case .relations:
			self.changeRows(of: field.field) {
				var items = self.values[field.field]?.arrayValue ?? []

				if !items.contains(match.value) {
					items.append(match.value)
				}

				self.values[field.field] = .array(items)
				self.expandedRelationKeys.insert(field.field)
			}
		default:
			self.changeRows(of: field.field) {
				self.values[field.field] = match.value
			}
		}

		self.navigationController?.popToViewController(self, animated: true)
	}
}

// MARK: - CatalogEditorImageDetailsViewControllerDelegate
extension CatalogEditorViewController: CatalogEditorImageDetailsViewControllerDelegate {
	func catalogEditorImageDetailsViewController(_ viewController: CatalogEditorImageDetailsViewController, didSave properties: [String: ContributionValue]) {
		let key = viewController.fieldKey
		let uuid = viewController.image.uuid
		self.setImageProperties(properties, of: uuid, in: key)

		guard
			let section = self.section(of: key),
			let row = self.rows(inSection: section).firstIndex(of: .image(key, uuid))
		else { return }

		self.tableView.reloadRows(at: [IndexPath(row: row, section: section)], with: .none)
	}
}

// MARK: - CatalogEditorRowEditorViewControllerDelegate
extension CatalogEditorViewController: CatalogEditorRowEditorViewControllerDelegate {
	func catalogEditorRowEditorViewController(_ viewController: CatalogEditorRowEditorViewController, didSave rowValue: ContributionValue, description: CatalogEditorRowDescription) {
		let key = viewController.field.field

		self.changeRows(of: key) {
			if let oldValue = viewController.rowValue, let index = self.shownRows(of: key).firstIndex(where: { $0.value == oldValue }) {
				self.removeRow(of: key, at: index)
			}

			self.addedRows[key, default: []].insert(rowValue, at: 0)
			self.addedRowDescriptions[key, default: []].insert(description, at: 0)
		}

		self.navigationController?.popToViewController(self, animated: true)
	}
}
