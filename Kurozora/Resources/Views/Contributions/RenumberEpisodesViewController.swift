//
//  RenumberEpisodesViewController.swift
//  Kurozora
//
//  Created by Khoren Katklian on 16/12/2026.
//  Copyright © 2026 Kurozora. All rights reserved.
//

import KurozoraKit
import UIKit

/// The screen where staff number a season's episodes with no gaps.
class RenumberEpisodesViewController: SubSettingsViewController {
	// MARK: - Properties
	/// The identifier of the season.
	let seasonID: String

	/// Whether the episodes are numbered by air date.
	private var isAiredOrder = false

	/// Whether the overall numbers change too.
	private var isNumberingOverall = false

	/// The episodes the renumbering changes.
	private var changes: [EpisodeRenumbering] = []

	/// The reason for the renumbering.
	private var note = ""

	// MARK: - Views
	/// The button that renumbers the episodes.
	private var renumberBarButtonItem: UIBarButtonItem!

	// MARK: - Initializers
	/// Creates the renumbering of the given season.
	///
	/// - Parameter seasonID: The identifier of the season.
	init(seasonID: String) {
		self.seasonID = seasonID
		super.init(style: .insetGrouped)
		self.title = L10n.renumberEpisodes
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

		self.renumberBarButtonItem = UIBarButtonItem(title: L10n.renumber, primaryAction: UIAction { [weak self] _ in
			guard let self = self else { return }
			Task {
				await self.renumber()
			}
		})
		self.renumberBarButtonItem.style = .done
		self.renumberBarButtonItem.isEnabled = false
		self.navigationItem.rightBarButtonItem = self.renumberBarButtonItem

		Task { [weak self] in
			guard let self = self else { return }
			await self.loadPlan()
		}
	}

	// MARK: - Functions
	/// Loads the episodes the renumbering changes.
	private func loadPlan() async {
		defer {
			self._prefersActivityIndicatorHidden = true
		}

		do {
			self.changes = try await KService.episodeRenumbering(seasonID: self.seasonID, isAiredOrder: self.isAiredOrder, isNumberingOverall: self.isNumberingOverall).response().data
			self.tableView.reloadSections([Section.preview.rawValue + self.headerSectionOffset], with: .none)
			self.updateRenumberButtonState()
		} catch let error as APIError {
			self.presentAlertController(title: L10n.error, message: error.message)
		} catch {
			self.presentAlertController(title: L10n.error, message: error.localizedDescription)
		}
	}

	/// Updates the renumber button's enabled state.
	private func updateRenumberButtonState() {
		self.renumberBarButtonItem.isEnabled = !self.changes.isEmpty && !self.note.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
	}

	/// Renumbers the episodes.
	private func renumber() async {
		self.view.endEditing(true)
		self.renumberBarButtonItem.isEnabled = false

		do {
			let note = self.note.trimmingCharacters(in: .whitespacesAndNewlines)
			_ = try await KService.renumberEpisodes(seasonID: self.seasonID, isAiredOrder: self.isAiredOrder, isNumberingOverall: self.isNumberingOverall, note: note).response()
			self.navigationController?.popViewController(animated: true)
		} catch let error as APIError {
			self.updateRenumberButtonState()
			self.presentAlertController(title: L10n.error, message: error.message)
		} catch {
			self.updateRenumberButtonState()
			self.presentAlertController(title: L10n.error, message: error.localizedDescription)
		}
	}

	/// The menu of the orders.
	///
	/// - Returns: The menu.
	private func orderMenu() -> UIMenu {
		return UIMenu(children: [false, true].map { isAiredOrder in
			UIAction(title: isAiredOrder ? L10n.airDateOrder : L10n.currentOrder, state: isAiredOrder == self.isAiredOrder ? .on : .off) { [weak self] _ in
				guard let self = self, isAiredOrder != self.isAiredOrder else { return }
				self.isAiredOrder = isAiredOrder
				self.tableView.reconfigureRows(at: [IndexPath(row: 0, section: Section.options.rawValue + self.headerSectionOffset)])
				Task {
					await self.loadPlan()
				}
			}
		})
	}
}

// MARK: - KTableViewDataSource
extension RenumberEpisodesViewController {
	override func registerCells(for tableView: UITableView) -> [UITableViewCell.Type] {
		return super.registerCells(for: tableView) + [
			CatalogEditorFieldCell.self,
			CatalogEditorTextViewCell.self
		]
	}
}

// MARK: - UITableViewDataSource
extension RenumberEpisodesViewController {
	override func numberOfSections(in tableView: UITableView) -> Int {
		return Section.allCases.count + self.headerSectionOffset
	}

	override func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int {
		switch self.contentSection(for: section).flatMap(Section.init(rawValue:)) {
		case .options:
			return 2
		case .preview:
			return max(self.changes.count, 1)
		case .note:
			return 1
		case .none:
			return 0
		}
	}

	override func tableView(_ tableView: UITableView, titleForFooterInSection section: Int) -> String? {
		switch self.contentSection(for: section).flatMap(Section.init(rawValue:)) {
		case .options:
			return L10n.renumberEpisodesExplanation
		default:
			return nil
		}
	}

	override func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
		switch self.contentSection(for: indexPath.section).flatMap(Section.init(rawValue:)) {
		case .options:
			let cell = tableView.dequeueReusableCell(withIdentifier: CatalogEditorFieldCell.self, for: indexPath)

			if indexPath.row == 0 {
				cell?.configure(title: L10n.renumberOrder, help: nil)
				cell?.showMenu(title: self.isAiredOrder ? L10n.airDateOrder : L10n.currentOrder, menu: self.orderMenu())
			} else {
				cell?.delegate = self
				cell?.configure(title: L10n.numberOverallToo, help: nil)
				cell?.showSwitch(isOn: self.isNumberingOverall)
			}

			return cell ?? UITableViewCell()
		case .preview:
			let cell = tableView.dequeueReusableCell(withIdentifier: CatalogEditorFieldCell.self, for: indexPath)

			guard let change = self.changes[safe: indexPath.row] else {
				cell?.configure(title: L10n.alreadyNumbered, help: nil)
				return cell ?? UITableViewCell()
			}

			let numberChange = bothValues(change.oldNumber, change.newNumber).map { L10n.numberChange($0, $1) }
			let overallChange = bothValues(change.oldNumberTotal, change.newNumberTotal).map { L10n.overallNumberChange($0, $1) }
			cell?.configure(title: change.title, help: [numberChange, overallChange].compactMap { $0 }.joined(separator: " · "))
			return cell ?? UITableViewCell()
		case .note:
			let cell = tableView.dequeueReusableCell(withIdentifier: CatalogEditorTextViewCell.self, for: indexPath)
			cell?.delegate = self
			cell?.configure(title: L10n.contributionNote, help: nil, text: self.note, placeholder: L10n.reasonPlaceholder)
			return cell ?? UITableViewCell()
		case .none:
			return UITableViewCell()
		}
	}
}

// MARK: - CatalogEditorFieldCellDelegate
extension RenumberEpisodesViewController: CatalogEditorFieldCellDelegate {
	func catalogEditorFieldCell(_ cell: CatalogEditorFieldCell, didToggle isOn: Bool) {
		self.isNumberingOverall = isOn
		Task {
			await self.loadPlan()
		}
	}
}

// MARK: - CatalogEditorTextViewCellDelegate
extension RenumberEpisodesViewController: CatalogEditorTextViewCellDelegate {
	func catalogEditorTextViewCell(_ cell: CatalogEditorTextViewCell, didChangeText text: String) {
		self.note = text
		self.updateRenumberButtonState()
		self.tableView.performBatchUpdates(nil)
	}
}

// MARK: - Section
private extension RenumberEpisodesViewController {
	enum Section: Int, CaseIterable {
		/// The order and the overall switch.
		case options = 0

		/// The episodes that change.
		case preview

		/// The note.
		case note
	}
}

/// The pair of two optional values when both exist.
///
/// - Parameters:
///    - first: The first value.
///    - second: The second value.
///
/// - Returns: The pair.
private func bothValues<First, Second>(_ first: First?, _ second: Second?) -> (First, Second)? {
	guard let first, let second else { return nil }
	return (first, second)
}
