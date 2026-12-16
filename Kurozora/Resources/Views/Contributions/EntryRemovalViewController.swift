//
//  EntryRemovalViewController.swift
//  Kurozora
//
//  Created by Khoren Katklian on 16/12/2026.
//  Copyright © 2026 Kurozora. All rights reserved.
//

import KurozoraKit
import UIKit

/// The screen where admins delete an entry or merge it into another.
class EntryRemovalViewController: SubSettingsViewController {
	// MARK: - Enums
	/// What the screen does to the entry.
	enum Action {
		/// Deletes the entry.
		case delete

		/// Merges the entry into another.
		case merge
	}

	/// What staff can do with a waiting delete or merge.
	enum PendingAction {
		/// Withdraws or rejects it.
		case cancel

		/// Applies it at once.
		case approve
	}

	// MARK: - Properties
	/// What the screen does to the entry.
	let action: Action

	/// The kind of the entry.
	let kind: ContributionEntryKind

	/// The identifier of the entry.
	let entryID: String

	/// The entries the deleted entry duplicates, or the entry a merge keeps.
	private var pickedMatches: [EditableMatch] = []

	/// What the merge would do.
	private var mergePlan: MergePlan?

	/// The reason for the action.
	private var note = ""

	/// The entry's delete or merge that waits.
	private var pendingRemoval: Contribution?

	/// Whether the entry's waiting delete or merge was looked up.
	private var isPendingRemovalLoaded = false

	/// What the signed in user can do with the waiting delete or merge.
	private var pendingActions: [PendingAction] {
		guard let pendingRemoval = self.pendingRemoval else { return [] }

		let isOwner = User.current?.attributes.role == .superAdmin
		var pendingActions: [PendingAction] = []

		if isOwner || pendingRemoval.isAskedByCurrentUser {
			pendingActions.append(.cancel)
		}

		if isOwner {
			pendingActions.append(.approve)
		}

		return pendingActions
	}

	/// Whether the form for a new delete or merge is shown.
	private var isShowingForm: Bool {
		return self.isPendingRemovalLoaded && self.pendingRemoval == nil
	}

	// MARK: - Views
	/// The button that runs the action.
	private var actionBarButtonItem: UIBarButtonItem!

	// MARK: - Initializers
	/// Creates the screen for the given entry.
	///
	/// - Parameters:
	///    - action: What the screen does to the entry.
	///    - kind: The kind of the entry.
	///    - entryID: The identifier of the entry.
	init(action: Action, kind: ContributionEntryKind, entryID: String) {
		self.action = action
		self.kind = kind
		self.entryID = entryID
		super.init(style: .insetGrouped)
		self.title = action == .delete ? L10n.deleteEntry : L10n.mergeEntry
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

		self.actionBarButtonItem = UIBarButtonItem(title: self.title, primaryAction: UIAction { [weak self] _ in
			guard let self = self else { return }
			Task {
				await self.run()
			}
		})
		self.actionBarButtonItem.style = .done
		self.actionBarButtonItem.tintColor = .systemRed
		self.navigationItem.rightBarButtonItem = self.actionBarButtonItem
		self.updateActionButtonState()
		self._prefersActivityIndicatorHidden = false

		Task { [weak self] in
			guard let self = self else { return }
			await self.loadPendingRemoval()
		}
	}

	// MARK: - Functions
	/// Redraws the note so its placeholder matches the picked entries.
	private func reconfigureNoteRow() {
		let section = Section.note.rawValue + self.headerSectionOffset
		guard section < self.tableView.numberOfSections, self.tableView.numberOfRows(inSection: section) > 0 else { return }
		self.tableView.reconfigureRows(at: [IndexPath(row: 0, section: section)])
	}

	/// Updates the action button's enabled state.
	private func updateActionButtonState() {
		let hasNote = !self.note.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty

		switch self.action {
		case .delete:
			self.actionBarButtonItem.isEnabled = self.isShowingForm && hasNote
		case .merge:
			self.actionBarButtonItem.isEnabled = self.isShowingForm && hasNote && self.mergePlan?.blockers.isEmpty == true
		}
	}

	/// Loads the entry's delete or merge that waits.
	private func loadPendingRemoval() async {
		defer {
			self._prefersActivityIndicatorHidden = true
		}

		do {
			let request = self.action == .delete ? KService.pendingDelete(of: self.kind, entryID: self.entryID) : KService.pendingMerge(of: self.kind, entryID: self.entryID)
			self.pendingRemoval = try await request.response().data.first
			self.isPendingRemovalLoaded = true
			self.tableView.reloadData()
			self.updateActionButtonState()
		} catch let error as APIError {
			self.presentAlertController(title: L10n.error, message: error.message)
		} catch {
			self.presentAlertController(title: L10n.error, message: error.localizedDescription)
		}
	}

	/// Runs an action on the waiting delete or merge.
	///
	/// - Parameter pendingAction: The action to run.
	private func run(_ pendingAction: PendingAction) async {
		let request: ContributionActionRequest

		switch (self.action, pendingAction) {
		case (.delete, .cancel):
			request = KService.cancelDelete(of: self.kind, entryID: self.entryID)
		case (.delete, .approve):
			request = KService.approveDelete(of: self.kind, entryID: self.entryID)
		case (.merge, .cancel):
			request = KService.cancelMerge(of: self.kind, entryID: self.entryID)
		case (.merge, .approve):
			request = KService.approveMerge(of: self.kind, entryID: self.entryID)
		}

		do {
			_ = try await request.response()

			switch pendingAction {
			case .cancel:
				await self.loadPendingRemoval()
			case .approve:
				self.navigationController?.popViewController(animated: true)
			}
		} catch let error as APIError {
			self.presentAlertController(title: L10n.error, message: error.message)
		} catch {
			self.presentAlertController(title: L10n.error, message: error.localizedDescription)
		}
	}

	/// The title of an action on the waiting delete or merge.
	///
	/// - Parameter pendingAction: The action.
	///
	/// - Returns: The title.
	private func title(of pendingAction: PendingAction) -> String {
		switch pendingAction {
		case .cancel:
			let isOwner = User.current?.attributes.role == .superAdmin
			return isOwner && self.pendingRemoval?.isAskedByCurrentUser == false ? L10n.rejectChange : L10n.withdrawChange
		case .approve:
			return self.action == .delete ? L10n.deleteNow : L10n.mergeNow
		}
	}

	/// Loads what merging into the picked entry would do.
	private func loadMergePlan() async {
		guard let keeperID = self.pickedMatches.first?.value.stringValue else { return }

		do {
			self.mergePlan = try await KService.mergePlan(of: self.kind, entryID: self.entryID, keeperID: keeperID).response().data
			self.tableView.reloadSections([Section.plan.rawValue + self.headerSectionOffset], with: .automatic)
			self.updateActionButtonState()
		} catch let error as APIError {
			self.presentAlertController(title: L10n.error, message: error.message)
		} catch {
			self.presentAlertController(title: L10n.error, message: error.localizedDescription)
		}
	}

	/// Confirms the user's identity and runs the action.
	private func run() async {
		self.view.endEditing(true)
		let note = self.note.trimmingCharacters(in: .whitespacesAndNewlines)
		let pickedIDs = self.pickedMatches.compactMap(\.value.intValue)

		guard let identityConfirmation = await self.confirmIdentity(title: self.title ?? "", actionTitle: self.title ?? "", actionStyle: .destructive) else { return }

		let request: ContributionActionRequest

		switch self.action {
		case .delete:
			request = KService.deleteEntry(of: self.kind, entryID: self.entryID, duplicateIDs: pickedIDs, note: note)
		case .merge:
			guard let keeperID = pickedIDs.first else { return }
			request = KService.mergeEntry(of: self.kind, entryID: self.entryID, keeperID: keeperID, note: note)
		}

		do {
			_ = try await request.confirming(identityConfirmation).response()
			self.navigationController?.popViewController(animated: true)
		} catch let error as APIError {
			self.presentAlertController(title: L10n.error, message: error.message)
		} catch {
			self.presentAlertController(title: L10n.error, message: error.localizedDescription)
		}
	}

	/// Opens the search of the entries to pick.
	private func openPicker() {
		let fieldKey = self.action == .delete ? "duplicate_of" : "keeper_id"
		let title = self.action == .delete ? L10n.duplicates : L10n.mergeKeeper
		let pickerViewController = CatalogEditorPickerViewController(kind: self.kind, entryID: self.entryID, fieldKey: fieldKey, columnKey: nil, title: title)
		pickerViewController.delegate = self
		self.navigationController?.pushViewController(pickerViewController, animated: true)
	}
}

// MARK: - KTableViewDataSource
extension EntryRemovalViewController {
	override func registerCells(for tableView: UITableView) -> [UITableViewCell.Type] {
		return super.registerCells(for: tableView) + [
			CatalogEditorFieldCell.self,
			CatalogEditorMatchCell.self,
			CatalogEditorTextViewCell.self
		]
	}
}

// MARK: - UITableViewDataSource
extension EntryRemovalViewController {
	override func numberOfSections(in tableView: UITableView) -> Int {
		return Section.allCases.count + self.headerSectionOffset
	}

	override func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int {
		switch self.contentSection(for: section).flatMap(Section.init(rawValue:)) {
		case .waiting:
			return self.pendingRemoval == nil ? 0 : 1 + self.pendingActions.count
		case .picks:
			guard self.isShowingForm else { return 0 }
			return self.action == .delete ? self.pickedMatches.count + 1 : 1
		case .plan:
			guard self.isShowingForm, self.action == .merge, let mergePlan = self.mergePlan else { return 0 }
			return mergePlan.blockers.isEmpty ? (mergePlan.lines ?? []).count : mergePlan.blockers.count
		case .note:
			return self.isShowingForm ? 1 : 0
		case .none:
			return 0
		}
	}

	override func tableView(_ tableView: UITableView, titleForHeaderInSection section: Int) -> String? {
		switch self.contentSection(for: section).flatMap(Section.init(rawValue:)) {
		case .picks:
			guard self.isShowingForm else { return nil }
			return self.action == .delete ? L10n.duplicates : L10n.mergeKeeper
		case .plan:
			return self.isShowingForm && self.action == .merge && self.mergePlan != nil ? L10n.mergeMoves : nil
		default:
			return nil
		}
	}

	override func tableView(_ tableView: UITableView, titleForFooterInSection section: Int) -> String? {
		switch self.contentSection(for: section).flatMap(Section.init(rawValue:)) {
		case .picks:
			return self.isShowingForm && self.action == .delete ? L10n.deleteEntryFooter : nil
		default:
			return nil
		}
	}

	override func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
		switch self.contentSection(for: indexPath.section).flatMap(Section.init(rawValue:)) {
		case .waiting:
			let cell = tableView.dequeueReusableCell(withIdentifier: CatalogEditorFieldCell.self, for: indexPath)

			if let pendingAction = self.pendingActions[safe: indexPath.row - 1] {
				cell?.configureAction(title: self.title(of: pendingAction))
			} else {
				let author = self.pendingRemoval?.relationships?.users?.data.first?.attributes.username
				let help = [author.map { L10n.askedBy($0) }, self.pendingRemoval?.attributes.note].compactMap { $0 }.joined(separator: "\n")
				cell?.configure(title: self.pendingRemoval?.removalStatusText, help: help.isEmpty ? nil : help)
			}

			return cell ?? UITableViewCell()
		case .picks:
			if let match = self.pickedMatches[safe: indexPath.row] {
				let cell = tableView.dequeueReusableCell(withIdentifier: CatalogEditorMatchCell.self, for: indexPath)
				cell?.configure(name: match.name, detail: match.detail, imageURL: match.imageURL)
				return cell ?? UITableViewCell()
			}

			let cell = tableView.dequeueReusableCell(withIdentifier: CatalogEditorFieldCell.self, for: indexPath)
			cell?.configureAction(title: self.action == .delete ? L10n.addToList(L10n.duplicates) : L10n.pickMergeKeeper)
			return cell ?? UITableViewCell()
		case .plan:
			let cell = tableView.dequeueReusableCell(withIdentifier: CatalogEditorFieldCell.self, for: indexPath)
			let lines = self.mergePlan?.blockers.isEmpty == true ? (self.mergePlan?.lines ?? []) : (self.mergePlan?.blockers ?? [])
			cell?.configure(title: lines[safe: indexPath.row], help: nil)
			return cell ?? UITableViewCell()
		case .note:
			let cell = tableView.dequeueReusableCell(withIdentifier: CatalogEditorTextViewCell.self, for: indexPath)
			cell?.delegate = self
			let placeholder: String

			if self.action == .merge {
				placeholder = L10n.mergeNotePlaceholder
			} else {
				placeholder = self.pickedMatches.isEmpty ? L10n.deleteNotePlaceholder : L10n.duplicateNotePlaceholder
			}

			cell?.configure(title: L10n.contributionNote, help: nil, text: self.note, placeholder: placeholder)
			return cell ?? UITableViewCell()
		case .none:
			return UITableViewCell()
		}
	}
}

// MARK: - UITableViewDelegate
extension EntryRemovalViewController {
	override func tableView(_ tableView: UITableView, didSelectRowAt indexPath: IndexPath) {
		tableView.deselectRow(at: indexPath, animated: true)

		switch self.contentSection(for: indexPath.section).flatMap(Section.init(rawValue:)) {
		case .waiting:
			guard let pendingAction = self.pendingActions[safe: indexPath.row - 1] else { return }

			Task { [weak self] in
				guard let self = self else { return }
				await self.run(pendingAction)
			}
		case .picks:
			guard self.action == .merge || indexPath.row == self.pickedMatches.count else { return }
			self.openPicker()
		default:
			break
		}
	}

	override func tableView(_ tableView: UITableView, trailingSwipeActionsConfigurationForRowAt indexPath: IndexPath) -> UISwipeActionsConfiguration? {
		guard
			self.action == .delete,
			self.contentSection(for: indexPath.section).flatMap(Section.init(rawValue:)) == .picks,
			self.pickedMatches.indices.contains(indexPath.row)
		else { return nil }

		let removeAction = UIContextualAction(style: .destructive, title: L10n.removeEntry) { [weak self] _, _, completion in
			guard let self = self else { return }
			self.pickedMatches.remove(at: indexPath.row)
			self.tableView.deleteRows(at: [indexPath], with: .automatic)
			self.reconfigureNoteRow()
			completion(true)
		}
		return UISwipeActionsConfiguration(actions: [removeAction])
	}
}

// MARK: - CatalogEditorPickerViewControllerDelegate
extension EntryRemovalViewController: CatalogEditorPickerViewControllerDelegate {
	func catalogEditorPickerViewController(_ viewController: CatalogEditorPickerViewController, didPick match: EditableMatch) {
		self.navigationController?.popToViewController(self, animated: true)
		let section = Section.picks.rawValue + self.headerSectionOffset

		switch self.action {
		case .delete:
			guard !self.pickedMatches.contains(where: { $0.value == match.value }) else { return }
			self.pickedMatches.append(match)
			self.tableView.insertRows(at: [IndexPath(row: self.pickedMatches.count - 1, section: section)], with: .automatic)
			self.reconfigureNoteRow()
		case .merge:
			self.pickedMatches = [match]
			self.mergePlan = nil
			self.tableView.reloadSections([section], with: .none)
			self.updateActionButtonState()

			Task { [weak self] in
				guard let self = self else { return }
				await self.loadMergePlan()
			}
		}
	}
}

// MARK: - CatalogEditorTextViewCellDelegate
extension EntryRemovalViewController: CatalogEditorTextViewCellDelegate {
	func catalogEditorTextViewCell(_ cell: CatalogEditorTextViewCell, didChangeText text: String) {
		self.note = text
		self.updateActionButtonState()
		self.tableView.performBatchUpdates(nil)
	}
}

// MARK: - Section
private extension EntryRemovalViewController {
	enum Section: Int, CaseIterable {
		/// The delete or merge that waits.
		case waiting = 0

		/// The duplicates or the entry a merge keeps.
		case picks

		/// What the merge moves.
		case plan

		/// The note.
		case note
	}
}
