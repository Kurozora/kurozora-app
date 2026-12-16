//
//  CatalogEditorRowEditorViewController.swift
//  Kurozora
//
//  Created by Khoren Katklian on 16/12/2026.
//  Copyright © 2026 Kurozora. All rights reserved.
//

import KurozoraKit
import UIKit

/// The delegate of a catalog editor row editor.
protocol CatalogEditorRowEditorViewControllerDelegate: AnyObject {
	/// Tells the delegate a row was filled in.
	///
	/// - Parameters:
	///    - viewController: The row editor.
	///    - rowValue: The value of the row.
	///    - description: The description of the row.
	func catalogEditorRowEditorViewController(_ viewController: CatalogEditorRowEditorViewController, didSave rowValue: ContributionValue, description: CatalogEditorRowDescription)
}

/// The screen that fills in a row of a row list.
class CatalogEditorRowEditorViewController: SubSettingsViewController {
	// MARK: - Properties
	/// The kind of the edited entry.
	let kind: ContributionEntryKind

	/// The identifier of the edited entry.
	let entryID: String

	/// The row list.
	let field: EditableField

	/// The value of the row being changed.
	let rowValue: ContributionValue?

	/// The description of the row being changed.
	let rowDescription: CatalogEditorRowDescription?

	/// The object that receives the filled in row.
	weak var delegate: CatalogEditorRowEditorViewControllerDelegate?

	/// The value of each column.
	private var columnValues: [String: ContributionValue]

	/// The name of each picked entry by column.
	private var columnNames: [String: String] = [:]

	/// The columns of the row list.
	private var columns: [EditableField.Column] {
		return self.field.columns ?? []
	}

	// MARK: - Views
	/// The button that keeps the row.
	private var doneBarButtonItem: UIBarButtonItem!

	// MARK: - Initializers
	/// Creates a row editor for the given row list.
	///
	/// - Parameters:
	///    - kind: The kind of the edited entry.
	///    - entryID: The identifier of the edited entry.
	///    - field: The row list.
	///    - rowValue: The value of the row being changed.
	///    - rowDescription: The description of the row being changed.
	init(kind: ContributionEntryKind, entryID: String, field: EditableField, rowValue: ContributionValue?, rowDescription: CatalogEditorRowDescription?) {
		self.kind = kind
		self.entryID = entryID
		self.field = field
		self.rowValue = rowValue
		self.rowDescription = rowDescription
		self.columnValues = rowValue?.objectValue ?? [:]
		super.init(style: .insetGrouped)
		self.title = field.name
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

		self.doneBarButtonItem = UIBarButtonItem(title: L10n.saveRow, primaryAction: UIAction { [weak self] _ in
			guard let self = self else { return }
			Task {
				await self.save()
			}
		})
		self.doneBarButtonItem.style = .done
		self.navigationItem.rightBarButtonItem = self.doneBarButtonItem
		self.updateDoneButtonState()
	}

	// MARK: - Functions
	/// Updates the done button's enabled state.
	private func updateDoneButtonState() {
		let isFilled = self.columns
			.filter(\.isRequired)
			.allSatisfy { !(self.columnValues[$0.key]?.isEmpty ?? true) }
		self.doneBarButtonItem.isEnabled = isFilled && self.columnValues != (self.rowValue?.objectValue ?? [:])
	}

	/// The text that shows the value of a column.
	///
	/// - Parameter column: The column.
	///
	/// - Returns: The text of the value.
	private func displayText(of column: EditableField.Column) -> String? {
		guard let value = self.columnValues[column.key], !value.isEmpty else { return nil }

		switch column.kind {
		case .choice:
			return column.choices?.first { $0.value == value }?.name ?? value.stringValue
		case .switch:
			return value.boolValue == true ? column.name : nil
		case .entry:
			return self.columnNames[column.key] ?? value.stringValue
		default:
			return value.stringValue
		}
	}

	/// Sends the filled in row to the delegate with the text the website shows for it.
	private func save() async {
		self.view.endEditing(true)
		self.doneBarButtonItem.isEnabled = false

		do {
			let row = try await KService.editableRow(of: self.kind, entryID: self.entryID, field: self.field.field, row: self.columnValues).response().data
			let description = CatalogEditorRowDescription(text: row.text, detail: row.detail, imageURL: row.imageURL)
			self.delegate?.catalogEditorRowEditorViewController(self, didSave: .object(self.columnValues), description: description)
		} catch let error as APIError {
			self.updateDoneButtonState()
			self.presentAlertController(title: L10n.error, message: error.message)
		} catch {
			self.updateDoneButtonState()
			self.presentAlertController(title: L10n.error, message: error.localizedDescription)
		}
	}

	/// Sets the value of a column and shows it.
	///
	/// - Parameters:
	///    - value: The new value.
	///    - column: The column.
	private func setValue(_ value: ContributionValue, for column: EditableField.Column) {
		self.columnValues[column.key] = value
		self.updateDoneButtonState()

		guard let row = self.columns.firstIndex(of: column) else { return }
		self.tableView.reconfigureRows(at: [IndexPath(row: row, section: self.headerSectionOffset)])
	}
}

// MARK: - KTableViewDataSource
extension CatalogEditorRowEditorViewController {
	override func registerCells(for tableView: UITableView) -> [UITableViewCell.Type] {
		return super.registerCells(for: tableView) + [
			CatalogEditorFieldCell.self,
			CatalogEditorTextFieldCell.self
		]
	}
}

// MARK: - UITableViewDataSource
extension CatalogEditorRowEditorViewController {
	override func numberOfSections(in tableView: UITableView) -> Int {
		return 1 + self.headerSectionOffset
	}

	override func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int {
		return self.contentSection(for: section) == nil ? 0 : self.columns.count
	}

	override func tableView(_ tableView: UITableView, titleForFooterInSection section: Int) -> String? {
		return self.rowDescription?.text
	}

	override func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
		guard let column = self.columns[safe: indexPath.row] else { return UITableViewCell() }
		let value = self.columnValues[column.key] ?? .null

		switch column.kind {
		case .choice:
			let cell = tableView.dequeueReusableCell(withIdentifier: CatalogEditorFieldCell.self, for: indexPath)
			cell?.configure(title: column.name, help: nil)
			cell?.showMenu(title: self.displayText(of: column) ?? L10n.noValue, menu: self.choiceMenu(for: column, value: value))
			return cell ?? UITableViewCell()
		case .switch:
			let cell = tableView.dequeueReusableCell(withIdentifier: CatalogEditorFieldCell.self, for: indexPath)
			cell?.delegate = self
			cell?.configure(title: column.name, help: nil)
			cell?.showSwitch(isOn: value.boolValue ?? false)
			return cell ?? UITableViewCell()
		case .entry:
			let cell = tableView.dequeueReusableCell(withIdentifier: CatalogEditorFieldCell.self, for: indexPath)
			cell?.configure(title: column.name, help: nil, isSelectable: true)
			cell?.showDetail(self.displayText(of: column) ?? L10n.noValue)
			return cell ?? UITableViewCell()
		case .date:
			let cell = tableView.dequeueReusableCell(withIdentifier: CatalogEditorTextFieldCell.self, for: indexPath)
			cell?.delegate = self
			cell?.configure(title: column.name, help: nil, text: value.stringValue ?? "", placeholder: column.name, keyboardType: .numbersAndPunctuation)
			return cell ?? UITableViewCell()
		default:
			let cell = tableView.dequeueReusableCell(withIdentifier: CatalogEditorTextFieldCell.self, for: indexPath)
			cell?.delegate = self
			cell?.configure(title: column.name, help: nil, text: value.stringValue ?? "", placeholder: column.name, keyboardType: column.kind == .number ? .numberPad : .default)
			return cell ?? UITableViewCell()
		}
	}

	/// The menu of a choice column.
	///
	/// - Parameters:
	///    - column: The column.
	///    - value: The value the column holds.
	///
	/// - Returns: The menu.
	private func choiceMenu(for column: EditableField.Column, value: ContributionValue) -> UIMenu {
		var actions: [UIAction] = []

		if !column.isRequired {
			actions.append(UIAction(title: L10n.noValue, state: value.isEmpty ? .on : .off) { [weak self] _ in
				guard let self = self else { return }
				self.setValue(.null, for: column)
			})
		}

		for choice in column.choices ?? [] {
			actions.append(UIAction(title: choice.name, state: choice.value == value ? .on : .off) { [weak self] _ in
				guard let self = self else { return }
				self.setValue(choice.value, for: column)
			})
		}

		return UIMenu(children: actions)
	}
}

// MARK: - UITableViewDelegate
extension CatalogEditorRowEditorViewController {
	override func tableView(_ tableView: UITableView, didSelectRowAt indexPath: IndexPath) {
		tableView.deselectRow(at: indexPath, animated: true)

		guard let column = self.columns[safe: indexPath.row] else { return }

		switch column.kind {
		case .entry:
			let pickerViewController = CatalogEditorPickerViewController(kind: self.kind, entryID: self.entryID, fieldKey: self.field.field, columnKey: column.key, title: column.name)
			pickerViewController.delegate = self
			self.navigationController?.pushViewController(pickerViewController, animated: true)
		default:
			let cell = tableView.cellForRow(at: indexPath) as? CatalogEditorTextFieldCell
			cell?.textView.becomeFirstResponder()
		}
	}
}

// MARK: - CatalogEditorPickerViewControllerDelegate
extension CatalogEditorRowEditorViewController: CatalogEditorPickerViewControllerDelegate {
	func catalogEditorPickerViewController(_ viewController: CatalogEditorPickerViewController, didPick match: EditableMatch) {
		guard let column = self.columns.first(where: { $0.key == viewController.columnKey }) else { return }

		self.columnNames[column.key] = match.name
		self.setValue(match.value, for: column)
		self.navigationController?.popToViewController(self, animated: true)
	}
}

// MARK: - CatalogEditorFieldCellDelegate
extension CatalogEditorRowEditorViewController: CatalogEditorFieldCellDelegate {
	func catalogEditorFieldCell(_ cell: CatalogEditorFieldCell, didToggle isOn: Bool) {
		guard
			let indexPath = self.tableView.indexPath(for: cell),
			let column = self.columns[safe: indexPath.row]
		else { return }

		self.columnValues[column.key] = .bool(isOn)
		self.updateDoneButtonState()
	}
}

// MARK: - CatalogEditorTextFieldCellDelegate
extension CatalogEditorRowEditorViewController: CatalogEditorTextFieldCellDelegate {
	func catalogEditorTextFieldCell(_ cell: CatalogEditorTextFieldCell, didChangeText text: String) {
		guard
			let indexPath = self.tableView.indexPath(for: cell),
			let column = self.columns[safe: indexPath.row]
		else { return }

		let text = text.trimmingCharacters(in: .whitespacesAndNewlines)

		switch column.kind {
		case .number:
			self.columnValues[column.key] = text.isEmpty ? .null : Int(text).map { .int($0) } ?? .string(text)
		default:
			self.columnValues[column.key] = text.isEmpty ? .null : .string(text)
		}

		self.updateDoneButtonState()
	}

	func catalogEditorTextFieldCellDidChangeHeight(_ cell: CatalogEditorTextFieldCell) {
		self.tableView.performBatchUpdates(nil)
	}

	func catalogEditorTextFieldCellDidReturn(_ cell: CatalogEditorTextFieldCell) {
		cell.textView.resignFirstResponder()
	}
}
