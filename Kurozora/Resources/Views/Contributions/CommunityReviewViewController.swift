//
//  CommunityReviewViewController.swift
//  Kurozora
//
//  Created by Khoren Katklian on 16/12/2026.
//  Copyright © 2026 Kurozora. All rights reserved.
//

import KurozoraKit
import UIKit

/// The screen where contributors approve or reject other people's changes.
class CommunityReviewViewController: SubSettingsViewController {
	// MARK: - Properties
	/// The changes waiting for review, each in its own contribution.
	private var contributions: [Contribution] = []

	/// The cursor of the next page of changes.
	private var nextPageCursor: PageCursor?

	/// Whether a page of changes is loading.
	private var isLoadingPage = false

	// MARK: - Initializers
	/// Creates the list of changes waiting for review.
	init() {
		super.init(style: .insetGrouped)
		self.title = L10n.communityReviewTitle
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
	/// Loads a page of changes waiting for review.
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
			let page = try await KService.communityReview().cursor(cursor).response()
			let firstNewSection = self.contributions.count + self.headerSectionOffset
			self.contributions.append(contentsOf: page.data)
			self.nextPageCursor = page.nextCursor

			if cursor == nil {
				self.tableView.reloadData()
			} else {
				self.tableView.insertSections(IndexSet(firstNewSection ..< firstNewSection + page.data.count), with: .none)
			}

			self.updateEmptyView()
		} catch let error as APIError {
			self.presentAlertController(title: L10n.error, message: error.message)
		} catch {
			self.presentAlertController(title: L10n.error, message: error.localizedDescription)
		}
	}

	/// Votes on a change and removes it from the list.
	///
	/// - Parameters:
	///    - isApproved: Whether the vote approves the change.
	///    - indexPath: The index path of the change's row.
	///
	/// - Returns: Whether the vote was recorded.
	private func vote(isApproved: Bool, at indexPath: IndexPath) async -> Bool {
		guard
			let contentSection = self.contentSection(for: indexPath.section),
			let change = self.contributions[safe: contentSection]?.attributes.changes.first
		else { return false }

		do {
			_ = try await KService.voteOnChange(change.id, isApproved: isApproved, note: nil).response()
			self.contributions.remove(at: contentSection)
			self.tableView.deleteSections([indexPath.section], with: .automatic)
			self.updateEmptyView()
			return true
		} catch let error as APIError {
			self.presentAlertController(title: L10n.error, message: error.message)
		} catch {
			self.presentAlertController(title: L10n.error, message: error.localizedDescription)
		}

		return false
	}

	/// Shows a message when no change waits for review.
	private func updateEmptyView() {
		guard self.contributions.isEmpty else {
			self.tableView.backgroundView = nil
			return
		}

		self.emptyBackgroundView.configureLabels(title: L10n.communityReviewTitle, detail: L10n.noChangesToReview)
		self.tableView.backgroundView = self.emptyBackgroundView
	}

	/// The swipe action that votes on a change.
	///
	/// - Parameters:
	///    - isApproved: Whether the vote approves the change.
	///    - indexPath: The index path of the change's row.
	///
	/// - Returns: The swipe action.
	private func voteAction(isApproved: Bool, at indexPath: IndexPath) -> UIContextualAction {
		let action = UIContextualAction(style: .normal, title: isApproved ? L10n.approveChange : L10n.rejectChange) { [weak self] _, _, completion in
			guard let self = self else { return }
			Task {
				completion(await self.vote(isApproved: isApproved, at: indexPath))
			}
		}
		action.backgroundColor = isApproved ? .systemGreen : .systemRed
		return action
	}
}

// MARK: - KTableViewDataSource
extension CommunityReviewViewController {
	override func registerCells(for tableView: UITableView) -> [UITableViewCell.Type] {
		return super.registerCells(for: tableView) + [
			CatalogEditorFieldCell.self
		]
	}
}

// MARK: - UITableViewDataSource
extension CommunityReviewViewController {
	override func numberOfSections(in tableView: UITableView) -> Int {
		return self.contributions.count + self.headerSectionOffset
	}

	override func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int {
		guard let contentSection = self.contentSection(for: section) else { return 0 }
		return self.contributions[safe: contentSection]?.attributes.changes.count ?? 0
	}

	override func tableView(_ tableView: UITableView, titleForHeaderInSection section: Int) -> String? {
		guard let contentSection = self.contentSection(for: section) else { return nil }
		return self.contributions[safe: contentSection]?.attributes.entryName
	}

	override func tableView(_ tableView: UITableView, titleForFooterInSection section: Int) -> String? {
		guard let contentSection = self.contentSection(for: section) else { return nil }
		let note = self.contributions[safe: contentSection]?.attributes.note
		let explanation = contentSection == 0 ? L10n.communityReviewFooter : nil
		let footer = [note, explanation].compactMap { $0 }.joined(separator: "\n\n")
		return footer.isEmpty ? nil : footer
	}

	override func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
		let cell = tableView.dequeueReusableCell(withIdentifier: CatalogEditorFieldCell.self, for: indexPath)

		guard
			let contentSection = self.contentSection(for: indexPath.section),
			let change = self.contributions[safe: contentSection]?.attributes.changes[safe: indexPath.row]
		else { return cell ?? UITableViewCell() }

		cell?.configure(title: change.name, help: (change.oldValue ?? L10n.noValue) + " → " + (change.newValue ?? L10n.noValue))
		return cell ?? UITableViewCell()
	}
}

// MARK: - UITableViewDelegate
extension CommunityReviewViewController {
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
		return UISwipeActionsConfiguration(actions: [self.voteAction(isApproved: true, at: indexPath)])
	}

	override func tableView(_ tableView: UITableView, trailingSwipeActionsConfigurationForRowAt indexPath: IndexPath) -> UISwipeActionsConfiguration? {
		return UISwipeActionsConfiguration(actions: [self.voteAction(isApproved: false, at: indexPath)])
	}
}
