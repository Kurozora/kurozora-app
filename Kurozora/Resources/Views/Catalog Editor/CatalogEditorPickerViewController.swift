//
//  CatalogEditorPickerViewController.swift
//  Kurozora
//
//  Created by Khoren Katklian on 16/12/2026.
//  Copyright © 2026 Kurozora. All rights reserved.
//

import KurozoraKit
import UIKit

/// The delegate of a catalog editor picker.
protocol CatalogEditorPickerViewControllerDelegate: AnyObject {
	/// Tells the delegate a record was picked.
	///
	/// - Parameters:
	///    - viewController: The picker.
	///    - match: The picked record.
	func catalogEditorPickerViewController(_ viewController: CatalogEditorPickerViewController, didPick match: EditableMatch)
}

/// The screen that searches the records a field of an entry can pick.
class CatalogEditorPickerViewController: KTableViewController {
	// MARK: - Views
	/// The search controller of the screen.
	private let searchController = UISearchController(searchResultsController: nil)

	// MARK: - Properties
	/// The kind of the edited entry.
	let kind: ContributionEntryKind

	/// The identifier of the edited entry.
	let entryID: String

	/// The key of the field to pick for.
	let fieldKey: String

	/// The key of the row list column to pick for.
	let columnKey: String?

	/// The object that receives the picked record.
	weak var delegate: CatalogEditorPickerViewControllerDelegate?

	/// The records matching the search.
	private var matches: [EditableMatch] = []

	/// The search waiting to run.
	private var searchTask: Task<Void, Never>?

	override var prefersActivityIndicatorHidden: Bool {
		return true
	}

	// MARK: - Initializers
	/// Creates a picker for the given field.
	///
	/// - Parameters:
	///    - kind: The kind of the edited entry.
	///    - entryID: The identifier of the edited entry.
	///    - fieldKey: The key of the field to pick for.
	///    - columnKey: The key of the row list column to pick for.
	///    - title: The title of the screen.
	init(kind: ContributionEntryKind, entryID: String, fieldKey: String, columnKey: String?, title: String) {
		self.kind = kind
		self.entryID = entryID
		self.fieldKey = fieldKey
		self.columnKey = columnKey
		super.init(style: .insetGrouped)
		self.title = title
	}

	@available(*, unavailable)
	required init?(coder: NSCoder) {
		fatalError("init(coder:) has not been implemented")
	}

	// MARK: - View
	override func viewDidLoad() {
		super.viewDidLoad()

		self.searchController.searchResultsUpdater = self
		self.searchController.obscuresBackgroundDuringPresentation = false
		self.searchController.searchBar.placeholder = L10n.searchEntries
		self.navigationItem.searchController = self.searchController
		self.navigationItem.hidesSearchBarWhenScrolling = false
		self.definesPresentationContext = true
	}

	override func viewDidAppear(_ animated: Bool) {
		super.viewDidAppear(animated)

		DispatchQueue.main.async { [weak self] in
			guard let self = self else { return }
			self.searchController.searchBar.becomeFirstResponder()
		}
	}

	// MARK: - Functions
	/// Searches the records matching the given text.
	///
	/// - Parameter query: The text to search for.
	private func search(_ query: String) {
		self.searchTask?.cancel()
		self.searchTask = Task { [weak self] in
			try? await Task.sleep(nanoseconds: 250_000_000)

			guard let self = self, !Task.isCancelled else { return }

			let matches = (try? await KService.editableMatches(of: self.kind, entryID: self.entryID, field: self.fieldKey, column: self.columnKey, query: query).response().data) ?? []

			guard !Task.isCancelled else { return }

			self.matches = matches
			self.tableView.reloadData()
		}
	}
}

// MARK: - UISearchResultsUpdating
extension CatalogEditorPickerViewController: UISearchResultsUpdating {
	func updateSearchResults(for searchController: UISearchController) {
		self.search(searchController.searchBar.text ?? "")
	}
}

// MARK: - KTableViewDataSource
extension CatalogEditorPickerViewController {
	override func registerCells(for tableView: UITableView) -> [UITableViewCell.Type] {
		return [CatalogEditorMatchCell.self]
	}
}

// MARK: - UITableViewDataSource
extension CatalogEditorPickerViewController {
	override func numberOfSections(in tableView: UITableView) -> Int {
		return 1
	}

	override func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int {
		return self.matches.count
	}

	override func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
		guard
			let match = self.matches[safe: indexPath.row],
			let cell = tableView.dequeueReusableCell(withIdentifier: CatalogEditorMatchCell.self, for: indexPath)
		else { return UITableViewCell() }

		cell.configure(name: match.name, detail: match.detail, imageURL: match.imageURL)
		return cell
	}
}

// MARK: - UITableViewDelegate
extension CatalogEditorPickerViewController {
	override func tableView(_ tableView: UITableView, didSelectRowAt indexPath: IndexPath) {
		tableView.deselectRow(at: indexPath, animated: true)

		guard let match = self.matches[safe: indexPath.row] else { return }
		self.delegate?.catalogEditorPickerViewController(self, didPick: match)
	}
}
