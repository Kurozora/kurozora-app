//
//  StaffContributionsViewController.swift
//  Kurozora
//
//  Created by Khoren Katklian on 16/12/2026.
//  Copyright © 2026 Kurozora. All rights reserved.
//

import KurozoraKit
import UIKit

/// The screen where staff work through a list of contributions.
class StaffContributionsViewController: SubSettingsViewController {
	// MARK: - Properties
	/// The list the screen shows.
	let list: StaffContributionList

	/// The contributions in the list.
	private var contributions: [Contribution] = []

	/// The cursor of the next page of contributions.
	private var nextPageCursor: PageCursor?

	/// Whether a page of contributions is loading.
	private var isLoadingPage = false

	/// The identifiers of the changes and contributions handled on this screen.
	private var handledIDs: Set<String> = []

	// MARK: - Initializers
	/// Creates a screen for the given list.
	///
	/// - Parameter list: The list the screen shows.
	init(list: StaffContributionList) {
		self.list = list
		super.init(style: .insetGrouped)
		self.title = list.title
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
		self._prefersActivityIndicatorHidden = false

		Task { [weak self] in
			guard let self = self else { return }
			await self.loadPage(after: nil)
		}
	}

	// MARK: - Functions
	/// Loads a page of contributions.
	///
	/// - Parameter cursor: The cursor of the page.
	private func loadPage(after cursor: PageCursor?) async {
		guard !self.isLoadingPage else { return }
		self.isLoadingPage = true

		defer {
			self.isLoadingPage = false
			self._prefersActivityIndicatorHidden = true
		}

		do {
			let page = try await self.list.request().cursor(cursor).response()
			let firstNewSection = self.contributions.count + self.headerSectionOffset
			self.contributions.append(contentsOf: page.data)
			self.nextPageCursor = page.nextCursor

			if cursor == nil {
				self.tableView.reloadData()
			} else {
				self.tableView.insertSections(IndexSet(firstNewSection ..< firstNewSection + page.data.count), with: .none)
			}

			self.tableView.backgroundView = self.contributions.isEmpty ? self.emptyView() : nil
		} catch let error as APIError {
			self.presentAlertController(title: L10n.error, message: error.message)
		} catch {
			self.presentAlertController(title: L10n.error, message: error.localizedDescription)
		}
	}

	/// The view shown when the list is empty.
	///
	/// - Returns: The empty view.
	private func emptyView() -> UIView {
		self.emptyBackgroundView.configureLabels(title: self.list.title, detail: L10n.nothingHereYet)
		return self.emptyBackgroundView
	}

	/// Asks for the reason of an action.
	///
	/// - Parameters:
	///    - title: The question to ask.
	///    - actionTitle: The title of the button that confirms the action.
	///    - actionStyle: The style of the button that confirms the action.
	///
	/// - Returns: The reason when one was given.
	private func promptForReason(title: String, actionTitle: String, actionStyle: UIAlertAction.Style = .destructive) async -> String? {
		await withCheckedContinuation { continuation in
			let alertController = UIAlertController(title: title, message: nil, preferredStyle: .alert)
			alertController.addTextField { textField in
				textField.placeholder = L10n.reasonPlaceholder
			}
			alertController.addAction(UIAlertAction(title: L10n.cancel, style: .cancel) { _ in
				continuation.resume(returning: nil)
			})
			alertController.addAction(UIAlertAction(title: actionTitle, style: actionStyle) { [weak alertController] _ in
				let reason = alertController?.textFields?.first?.text?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
				continuation.resume(returning: reason.isEmpty ? nil : reason)
			})
			self.present(alertController, animated: true)
		}
	}

	/// Runs an action and marks what it handled.
	///
	/// - Parameters:
	///    - handledID: The identifier of the change or contribution the action handles.
	///    - indexPath: The index path of the row.
	///    - action: The action to run.
	///
	/// - Returns: Whether the action succeeded.
	private func perform(handling handledID: String, at indexPath: IndexPath, _ action: () async throws -> Void) async -> Bool {
		do {
			try await action()
			self.handledIDs.insert(handledID)
			self.tableView.reconfigureRows(at: [indexPath])
			return true
		} catch let error as APIError {
			self.presentAlertController(title: L10n.error, message: error.message)
		} catch {
			self.presentAlertController(title: L10n.error, message: error.localizedDescription)
		}

		return false
	}

	/// The contribution in the given section.
	///
	/// - Parameter section: The index of the section.
	///
	/// - Returns: The contribution.
	private func contribution(inSection section: Int) -> Contribution? {
		guard let contentSection = self.contentSection(for: section) else { return nil }
		return self.contributions[safe: contentSection]
	}

	/// The contribution and change at the given index path.
	///
	/// - Parameter indexPath: The index path of the change's row.
	///
	/// - Returns: The contribution and the change.
	private func item(at indexPath: IndexPath) -> (contribution: Contribution, change: Contribution.Change)? {
		guard
			let contribution = self.contribution(inSection: indexPath.section),
			let change = contribution.attributes.changes[safe: indexPath.row]
		else { return nil }

		return (contribution: contribution, change: change)
	}

	/// The swipe action that runs a staff action on a row.
	///
	/// - Parameters:
	///    - title: The title of the action.
	///    - color: The color of the action.
	///    - handler: The handler that runs the action.
	///
	/// - Returns: The swipe action.
	private func swipeAction(title: String, color: UIColor, handler: @escaping () async -> Bool) -> UIContextualAction {
		let action = UIContextualAction(style: .normal, title: title) { _, _, completion in
			Task {
				completion(await handler())
			}
		}
		action.backgroundColor = color
		return action
	}

	/// The action that approves a change in the review queue.
	///
	/// - Parameters:
	///    - change: The change to approve.
	///    - contribution: The contribution of the change.
	///    - indexPath: The index path of the change's row.
	///
	/// - Returns: The swipe action.
	private func approveAction(for change: Contribution.Change, in contribution: Contribution, at indexPath: IndexPath) -> UIContextualAction? {
		guard
			change.status == .pending,
			!self.handledIDs.contains(change.id),
			let changeID = Int(change.id)
		else { return nil }

		return self.swipeAction(title: L10n.approveChange, color: .systemGreen) { [weak self] in
			guard let self = self else { return false }
			return await self.perform(handling: change.id, at: indexPath) {
				_ = try await KService.approveContribution(contribution.id.rawValue, changeIDs: [changeID]).response()
			}
		}
	}
}

// MARK: - KTableViewDataSource
extension StaffContributionsViewController {
	override func registerCells(for tableView: UITableView) -> [UITableViewCell.Type] {
		return super.registerCells(for: tableView) + [
			CatalogEditorFieldCell.self
		]
	}
}

// MARK: - UITableViewDataSource
extension StaffContributionsViewController {
	override func numberOfSections(in tableView: UITableView) -> Int {
		return self.contributions.count + self.headerSectionOffset
	}

	override func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int {
		guard let contribution = self.contribution(inSection: section) else { return 0 }

		switch self.list {
		case .deletedEntries:
			return 1
		case .history, .reviewQueue:
			return contribution.attributes.changes.count
		}
	}

	override func tableView(_ tableView: UITableView, titleForHeaderInSection section: Int) -> String? {
		let contribution = self.contribution(inSection: section)

		switch self.list {
		case .history:
			let author = contribution?.relationships?.users?.data.first?.attributes.username
			let date = contribution?.attributes.createdAt.formatted(date: .abbreviated, time: .shortened)
			return [author, date].compactMap { $0 }.joined(separator: " · ")
		case .reviewQueue:
			return contribution?.attributes.entryName
		case .deletedEntries:
			return nil
		}
	}

	override func tableView(_ tableView: UITableView, titleForFooterInSection section: Int) -> String? {
		guard let contribution = self.contribution(inSection: section) else { return nil }

		switch self.list {
		case .deletedEntries:
			return nil
		case .history, .reviewQueue:
			return contribution.attributes.note
		}
	}

	override func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
		let cell = tableView.dequeueReusableCell(withIdentifier: CatalogEditorFieldCell.self, for: indexPath)

		switch self.list {
		case .deletedEntries:
			guard let contribution = self.contribution(inSection: indexPath.section) else { return cell ?? UITableViewCell() }
			cell?.configure(title: contribution.attributes.entryName ?? "", help: contribution.removalSummary)
			cell?.showDetail(self.handledIDs.contains(contribution.id.rawValue) ? L10n.changeDone : nil)
			return cell ?? UITableViewCell()
		case .history, .reviewQueue:
			break
		}

		guard let (contribution, change) = self.item(at: indexPath) else { return cell ?? UITableViewCell() }

		let values = (change.oldValue ?? L10n.noValue) + " → " + (change.newValue ?? L10n.noValue)
		let help = [values, change.reviewNote.map { L10n.reviewReason($0) }].compactMap { $0 }.joined(separator: "\n")
		let isHandled = self.handledIDs.contains(change.id) || self.handledIDs.contains(contribution.id.rawValue)
		cell?.configure(title: change.name, help: help)
		cell?.showDetail(isHandled ? L10n.changeDone : change.statusName)
		return cell ?? UITableViewCell()
	}
}

// MARK: - UITableViewDelegate
extension StaffContributionsViewController {
	override func tableView(_ tableView: UITableView, willDisplay cell: UITableViewCell, forRowAt indexPath: IndexPath) {
		guard
			let nextPageCursor = self.nextPageCursor,
			indexPath.section == self.contributions.count + self.headerSectionOffset - 1
		else { return }

		Task { [weak self] in
			guard let self = self else { return }
			await self.loadPage(after: nextPageCursor)
		}
	}

	override func tableView(_ tableView: UITableView, leadingSwipeActionsConfigurationForRowAt indexPath: IndexPath) -> UISwipeActionsConfiguration? {
		guard let (contribution, change) = self.item(at: indexPath) else { return nil }

		switch self.list {
		case .reviewQueue:
			return self.approveAction(for: change, in: contribution, at: indexPath).map { UISwipeActionsConfiguration(actions: [$0]) }
		case .history, .deletedEntries:
			return nil
		}
	}

	override func tableView(_ tableView: UITableView, trailingSwipeActionsConfigurationForRowAt indexPath: IndexPath) -> UISwipeActionsConfiguration? {
		switch self.list {
		case .deletedEntries:
			guard
				let contribution = self.contribution(inSection: indexPath.section),
				!self.handledIDs.contains(contribution.id.rawValue)
			else { return nil }

			let actions = self.removalActions(for: contribution, at: indexPath)
			return actions.isEmpty ? nil : UISwipeActionsConfiguration(actions: actions)
		case .history, .reviewQueue:
			break
		}

		guard
			let (contribution, change) = self.item(at: indexPath),
			!self.handledIDs.contains(change.id),
			!self.handledIDs.contains(contribution.id.rawValue)
		else { return nil }

		switch self.list {
		case .history(let kind, let entryID):
			guard change.status == .applied, !change.isReverted else { return nil }

			let revertAction = self.swipeAction(title: L10n.revertChange, color: .systemOrange) { [weak self] in
				guard let self = self, let reason = await self.promptForReason(title: L10n.revertReasonTitle, actionTitle: L10n.revertChange) else { return false }
				return await self.perform(handling: change.id, at: indexPath) {
					_ = try await KService.revertChange(of: kind, entryID: entryID, changeID: change.id, note: reason).response()
				}
			}
			return UISwipeActionsConfiguration(actions: [revertAction])
		case .reviewQueue:
			guard change.status == .pending, let changeID = Int(change.id) else { return nil }

			let rejectAction = self.swipeAction(title: L10n.rejectChange, color: .systemRed) { [weak self] in
				guard let self = self, let reason = await self.promptForReason(title: L10n.rejectReasonTitle, actionTitle: L10n.rejectChange) else { return false }
				return await self.perform(handling: change.id, at: indexPath) {
					_ = try await KService.rejectContribution(contribution.id.rawValue, changeIDs: [changeID], note: reason).response()
				}
			}
			return UISwipeActionsConfiguration(actions: [rejectAction])
		case .deletedEntries:
			return nil
		}
	}
}

// MARK: - Removal Actions
private extension StaffContributionsViewController {
	/// The actions staff can take on a delete or merge.
	///
	/// - Parameters:
	///    - contribution: The delete or merge.
	///    - indexPath: The index path of the row.
	///
	/// - Returns: The swipe actions.
	func removalActions(for contribution: Contribution, at indexPath: IndexPath) -> [UIContextualAction] {
		guard
			let kind = contribution.attributes.entryKind,
			let entryID = contribution.attributes.entryID
		else { return [] }

		let isMerge = contribution.isMerge

		switch contribution.attributes.status {
		case .pending:
			let isOwner = User.current?.attributes.role == .superAdmin
			let isRequester = contribution.isAskedByCurrentUser
			var actions: [UIContextualAction] = []

			if isOwner || isRequester {
				let cancelTitle = isOwner && !isRequester ? L10n.rejectChange : L10n.withdrawChange
				actions.append(self.swipeAction(title: cancelTitle, color: .systemOrange) { [weak self] in
					guard let self = self else { return false }
					return await self.perform(handling: contribution.id.rawValue, at: indexPath) {
						let request = isMerge ? KService.cancelMerge(of: kind, entryID: entryID) : KService.cancelDelete(of: kind, entryID: entryID)
						_ = try await request.response()
					}
				})
			}

			if isOwner {
				actions.append(self.swipeAction(title: isMerge ? L10n.mergeNow : L10n.deleteNow, color: .systemRed) { [weak self] in
					guard let self = self else { return false }
					return await self.perform(handling: contribution.id.rawValue, at: indexPath) {
						let request = isMerge ? KService.approveMerge(of: kind, entryID: entryID) : KService.approveDelete(of: kind, entryID: entryID)
						_ = try await request.response()
					}
				})
			}

			return actions
		case .applied:
			let actionTitle = isMerge ? L10n.undoMerge : L10n.restoreEntry
			let reasonTitle = isMerge ? L10n.undoMergeReasonTitle : L10n.restoreReasonTitle

			return [self.swipeAction(title: actionTitle, color: .systemGreen) { [weak self] in
				guard
					let self = self,
					let reason = await self.promptForReason(title: reasonTitle, actionTitle: actionTitle, actionStyle: .default),
					let identityConfirmation = await self.confirmIdentity(title: actionTitle, actionTitle: actionTitle)
				else { return false }

				return await self.perform(handling: contribution.id.rawValue, at: indexPath) {
					let request = isMerge ? KService.undoMerge(of: kind, entryID: entryID, note: reason) : KService.restoreEntry(of: kind, entryID: entryID, note: reason)
					_ = try await request.confirming(identityConfirmation).response()
				}
			}]
		default:
			return []
		}
	}
}
