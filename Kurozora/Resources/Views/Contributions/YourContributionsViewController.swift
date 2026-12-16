//
//  YourContributionsViewController.swift
//  Kurozora
//
//  Created by Khoren Katklian on 16/12/2026.
//  Copyright © 2026 Kurozora. All rights reserved.
//

import KurozoraKit
import UIKit

/// The screen that lists the signed in user's contributions and their contributor tier.
class YourContributionsViewController: SubSettingsViewController {
	// MARK: - Properties
	/// Where the user stands in the contributor tiers.
	private var progress: ContributorProgress?

	/// The user's contributions.
	private var contributions: [Contribution] = []

	/// The cursor of the next page of contributions.
	private var nextPageCursor: PageCursor?

	/// Whether a page of contributions is loading.
	private var isLoadingPage = false

	/// The identifiers of the changes withdrawn on this screen.
	private var withdrawnChangeIDs: Set<String> = []

	/// The sections of the table in order.
	private var sections: [Section] {
		let progressSections: [Section] = self.progress == nil ? [] : [.progress, .tiers, .guide]
		return progressSections + self.contributions.indices.map { .contribution($0) }
	}

	// MARK: - Initializers
	/// Creates the list of the signed in user's contributions.
	init() {
		super.init(style: .insetGrouped)
		self.title = L10n.yourContributions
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
			await self.loadContributions()
		}
	}

	// MARK: - Functions
	/// Loads the user's tier and the first page of their contributions.
	private func loadContributions() async {
		defer {
			self._prefersActivityIndicatorHidden = true
		}

		do {
			let canEditCatalog = User.current?.attributes.canEditCatalog == true
			let page = try await KService.myContributions().response()
			self.progress = canEditCatalog ? nil : try await KService.contributorProgress().response().data
			self.contributions = page.data
			self.nextPageCursor = page.nextCursor
			self.tableView.reloadData()
		} catch let error as APIError {
			self.presentAlertController(title: L10n.error, message: error.message)
		} catch {
			self.presentAlertController(title: L10n.error, message: error.localizedDescription)
		}
	}

	/// Loads the next page of contributions.
	private func loadNextPage() async {
		guard let nextPageCursor = self.nextPageCursor, !self.isLoadingPage else { return }
		self.isLoadingPage = true

		defer {
			self.isLoadingPage = false
		}

		do {
			let page = try await KService.myContributions().cursor(nextPageCursor).response()
			let firstNewSection = self.sections.count + self.headerSectionOffset
			self.contributions.append(contentsOf: page.data)
			self.nextPageCursor = page.nextCursor
			self.tableView.insertSections(IndexSet(firstNewSection ..< firstNewSection + page.data.count), with: .none)
		} catch let error as APIError {
			self.presentAlertController(title: L10n.error, message: error.message)
		} catch {
			self.presentAlertController(title: L10n.error, message: error.localizedDescription)
		}
	}

	/// Withdraws a change while it waits for review.
	///
	/// - Parameters:
	///    - change: The change to withdraw.
	///    - indexPath: The index path of the change's row.
	private func withdraw(_ change: Contribution.Change, at indexPath: IndexPath) async {
		do {
			_ = try await KService.withdrawChange(change.id).response()
			self.withdrawnChangeIDs.insert(change.id)
			self.tableView.reconfigureRows(at: [indexPath])
		} catch let error as APIError {
			self.presentAlertController(title: L10n.error, message: error.message)
		} catch {
			self.presentAlertController(title: L10n.error, message: error.localizedDescription)
		}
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

	/// The change at the given index path.
	///
	/// - Parameter indexPath: The index path of the change's row.
	///
	/// - Returns: The change.
	private func change(at indexPath: IndexPath) -> Contribution.Change? {
		switch self.section(at: indexPath.section) {
		case .contribution(let index):
			return self.contributions[safe: index]?.attributes.changes[safe: indexPath.row]
		default:
			return nil
		}
	}
}

// MARK: - KTableViewDataSource
extension YourContributionsViewController {
	override func registerCells(for tableView: UITableView) -> [UITableViewCell.Type] {
		return super.registerCells(for: tableView) + [
			CatalogEditorFieldCell.self,
			ContributorProgressCell.self
		]
	}
}

// MARK: - UITableViewDataSource
extension YourContributionsViewController {
	override func numberOfSections(in tableView: UITableView) -> Int {
		return self.sections.count + self.headerSectionOffset
	}

	override func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int {
		switch self.section(at: section) {
		case .progress, .guide:
			return 1
		case .tiers:
			return self.progress?.tiers.count ?? 0
		case .contribution(let index):
			return self.contributions[safe: index]?.attributes.changes.count ?? 0
		case .none:
			return 0
		}
	}

	override func tableView(_ tableView: UITableView, titleForHeaderInSection section: Int) -> String? {
		switch self.section(at: section) {
		case .contribution(let index):
			return self.contributions[safe: index]?.attributes.entryName
		default:
			return nil
		}
	}

	override func tableView(_ tableView: UITableView, titleForFooterInSection section: Int) -> String? {
		switch self.section(at: section) {
		case .guide:
			return self.contributions.isEmpty ? L10n.noContributionsDetail : nil
		case .contribution(let index):
			guard let contribution = self.contributions[safe: index] else { return nil }
			let date = contribution.attributes.createdAt.formatted(date: .abbreviated, time: .shortened)
			return [contribution.attributes.note, date].compactMap { $0 }.joined(separator: "\n")
		default:
			return nil
		}
	}

	override func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
		switch self.section(at: indexPath.section) {
		case .progress:
			let cell = tableView.dequeueReusableCell(withIdentifier: ContributorProgressCell.self, for: indexPath)
			let currentTier = self.progress?.tiers.first { $0.tier == self.progress?.tier }
			cell?.configure(tierName: currentTier?.name ?? "", summary: currentTier?.summary ?? "", nextStep: self.progress?.nextStep, progress: self.progress?.progress ?? 0)
			return cell ?? UITableViewCell()
		case .tiers:
			let cell = tableView.dequeueReusableCell(withIdentifier: CatalogEditorFieldCell.self, for: indexPath)
			guard let tier = self.progress?.tiers[safe: indexPath.row], let currentTier = self.progress?.tier else { return cell ?? UITableViewCell() }
			let help = [tier.requirement, tier.summary].compactMap { $0 }.joined(separator: " ")
			cell?.configure(title: tier.name, help: help)
			cell?.showDetail(tier.tier == currentTier ? L10n.currentTier : tier.tier.rawValue < currentTier.rawValue ? L10n.completedTier : nil)
			return cell ?? UITableViewCell()
		case .guide:
			let cell = tableView.dequeueReusableCell(withIdentifier: CatalogEditorFieldCell.self, for: indexPath)
			cell?.configureAction(title: L10n.howContributingWorks)
			return cell ?? UITableViewCell()
		case .contribution:
			let cell = tableView.dequeueReusableCell(withIdentifier: CatalogEditorFieldCell.self, for: indexPath)
			guard let change = self.change(at: indexPath) else { return cell ?? UITableViewCell() }
			let values = (change.oldValue ?? L10n.noValue) + " → " + (change.newValue ?? L10n.noValue)
			let help = [values, change.reviewNote.map { L10n.reviewReason($0) }].compactMap { $0 }.joined(separator: "\n")
			cell?.configure(title: change.name, help: help)
			cell?.showDetail(self.withdrawnChangeIDs.contains(change.id) ? L10n.changeWithdrawn : change.statusName)
			return cell ?? UITableViewCell()
		case .none:
			return UITableViewCell()
		}
	}
}

// MARK: - UITableViewDelegate
extension YourContributionsViewController {
	override func tableView(_ tableView: UITableView, willDisplay cell: UITableViewCell, forRowAt indexPath: IndexPath) {
		guard indexPath.section == self.sections.count + self.headerSectionOffset - 1 else { return }

		Task { [weak self] in
			guard let self = self else { return }
			await self.loadNextPage()
		}
	}

	override func tableView(_ tableView: UITableView, didSelectRowAt indexPath: IndexPath) {
		tableView.deselectRow(at: indexPath, animated: true)

		switch self.section(at: indexPath.section) {
		case .guide:
			guard let guideURL = self.progress.flatMap({ URL(string: $0.guideURL) }) else { return }
			UIApplication.shared.kOpen(guideURL)
		default:
			break
		}
	}

	override func tableView(_ tableView: UITableView, trailingSwipeActionsConfigurationForRowAt indexPath: IndexPath) -> UISwipeActionsConfiguration? {
		guard
			let change = self.change(at: indexPath),
			change.status == .pending,
			!self.withdrawnChangeIDs.contains(change.id)
		else { return nil }

		let withdrawAction = UIContextualAction(style: .destructive, title: L10n.withdrawChange) { [weak self] _, _, completion in
			guard let self = self else { return }
			Task {
				await self.withdraw(change, at: indexPath)
				completion(true)
			}
		}
		return UISwipeActionsConfiguration(actions: [withdrawAction])
	}
}

// MARK: - Section
private extension YourContributionsViewController {
	enum Section: Equatable {
		/// The user's tier and progress.
		case progress

		/// The contributor tiers.
		case tiers

		/// The link to the guide.
		case guide

		/// A contribution.
		case contribution(_ index: Int)
	}
}
