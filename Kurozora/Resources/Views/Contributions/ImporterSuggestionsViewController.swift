//
//  ImporterSuggestionsViewController.swift
//  Kurozora
//
//  Created by Khoren Katklian on 16/12/2026.
//  Copyright © 2026 Kurozora. All rights reserved.
//

import KurozoraKit
import UIKit

/// The screen where staff accept or dismiss values importers found for locked fields.
class ImporterSuggestionsViewController: SubSettingsViewController {
	// MARK: - Properties
	/// The values importers found.
	private var suggestions: [Suggestion] = []

	/// The cursor of the next page of suggestions.
	private var nextPageCursor: PageCursor?

	/// Whether a page of suggestions is loading.
	private var isLoadingPage = false

	/// The identifiers of the suggestions handled on this screen.
	private var handledIDs: Set<String> = []

	// MARK: - Initializers
	/// Creates the list of suggestions.
	init() {
		super.init(style: .insetGrouped)
		self.title = L10n.importerSuggestions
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
	/// Loads a page of suggestions.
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
			let page = try await KService.suggestions().cursor(cursor).response()
			let firstNewRow = self.suggestions.count
			self.suggestions.append(contentsOf: page.data)
			self.nextPageCursor = page.nextCursor

			if cursor == nil {
				self.tableView.reloadData()
			} else {
				let section = self.headerSectionOffset
				self.tableView.insertRows(at: (firstNewRow ..< self.suggestions.count).map { IndexPath(row: $0, section: section) }, with: .none)
			}

			if self.suggestions.isEmpty {
				self.emptyBackgroundView.configureLabels(title: L10n.importerSuggestions, detail: L10n.nothingHereYet)
				self.tableView.backgroundView = self.emptyBackgroundView
			}
		} catch let error as APIError {
			self.presentAlertController(title: L10n.error, message: error.message)
		} catch {
			self.presentAlertController(title: L10n.error, message: error.localizedDescription)
		}
	}

	/// The swipe action that accepts or dismisses a suggestion.
	///
	/// - Parameters:
	///    - isAccepted: Whether the action accepts the suggestion.
	///    - indexPath: The index path of the suggestion's row.
	///
	/// - Returns: The swipe action.
	private func decisionAction(isAccepted: Bool, at indexPath: IndexPath) -> UIContextualAction? {
		guard
			let suggestion = self.suggestions[safe: indexPath.row],
			!self.handledIDs.contains(suggestion.id)
		else { return nil }

		let action = UIContextualAction(style: .normal, title: isAccepted ? L10n.acceptSuggestion : L10n.dismiss) { [weak self] _, _, completion in
			guard let self = self else { return }
			Task {
				do {
					let request = isAccepted ? KService.acceptSuggestion(suggestion.id) : KService.dismissSuggestion(suggestion.id)
					_ = try await request.response()
					self.handledIDs.insert(suggestion.id)
					self.tableView.reconfigureRows(at: [indexPath])
					completion(true)
				} catch let error as APIError {
					self.presentAlertController(title: L10n.error, message: error.message)
					completion(false)
				} catch {
					self.presentAlertController(title: L10n.error, message: error.localizedDescription)
					completion(false)
				}
			}
		}
		action.backgroundColor = isAccepted ? .systemGreen : .systemGray
		return action
	}
}

// MARK: - KTableViewDataSource
extension ImporterSuggestionsViewController {
	override func registerCells(for tableView: UITableView) -> [UITableViewCell.Type] {
		return super.registerCells(for: tableView) + [
			CatalogEditorFieldCell.self
		]
	}
}

// MARK: - UITableViewDataSource
extension ImporterSuggestionsViewController {
	override func numberOfSections(in tableView: UITableView) -> Int {
		return 1 + self.headerSectionOffset
	}

	override func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int {
		return self.contentSection(for: section) == nil ? 0 : self.suggestions.count
	}

	override func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
		let cell = tableView.dequeueReusableCell(withIdentifier: CatalogEditorFieldCell.self, for: indexPath)
		guard let suggestion = self.suggestions[safe: indexPath.row] else { return cell ?? UITableViewCell() }

		let title = [suggestion.attributes.entryName, suggestion.attributes.name].compactMap { $0 }.joined(separator: " · ")
		let values = (suggestion.attributes.currentValue ?? L10n.noValue) + " → " + (suggestion.attributes.suggestedValue ?? L10n.noValue)
		cell?.configure(title: title, help: values + "\n" + suggestion.attributes.importer)
		cell?.showDetail(self.handledIDs.contains(suggestion.id) ? L10n.changeDone : nil)
		return cell ?? UITableViewCell()
	}
}

// MARK: - UITableViewDelegate
extension ImporterSuggestionsViewController {
	override func tableView(_ tableView: UITableView, willDisplay cell: UITableViewCell, forRowAt indexPath: IndexPath) {
		guard let nextPageCursor = self.nextPageCursor, indexPath.row == self.suggestions.count - 1 else { return }

		Task { [weak self] in
			guard let self = self else { return }
			await self.loadPage(after: nextPageCursor)
		}
	}

	override func tableView(_ tableView: UITableView, leadingSwipeActionsConfigurationForRowAt indexPath: IndexPath) -> UISwipeActionsConfiguration? {
		return self.decisionAction(isAccepted: true, at: indexPath).map { UISwipeActionsConfiguration(actions: [$0]) }
	}

	override func tableView(_ tableView: UITableView, trailingSwipeActionsConfigurationForRowAt indexPath: IndexPath) -> UISwipeActionsConfiguration? {
		return self.decisionAction(isAccepted: false, at: indexPath).map { UISwipeActionsConfiguration(actions: [$0]) }
	}
}
