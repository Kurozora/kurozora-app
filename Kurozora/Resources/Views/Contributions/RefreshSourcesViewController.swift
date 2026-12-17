//
//  RefreshSourcesViewController.swift
//  Kurozora
//
//  Created by Khoren Katklian on 17/12/2026.
//  Copyright © 2026 Kurozora. All rights reserved.
//

import KurozoraKit
import UIKit

/// The screen where staff refresh an entry from its sources.
class RefreshSourcesViewController: SubSettingsViewController {
	// MARK: - Properties
	/// The kind of the entry.
	let kind: ContributionEntryKind

	/// The identifier of the entry.
	let entryID: String

	/// The sources the entry can be refreshed from.
	private var sources: [RefreshSource] = []

	/// The keys of the picked sources.
	private var pickedKeys: Set<String> = []

	// MARK: - Views
	/// The button that starts the refresh.
	private var refreshBarButtonItem: UIBarButtonItem!

	// MARK: - Initializers
	/// Creates the refresh screen of the given entry.
	///
	/// - Parameters:
	///    - kind: The kind of the entry.
	///    - entryID: The identifier of the entry.
	init(kind: ContributionEntryKind, entryID: String) {
		self.kind = kind
		self.entryID = entryID
		super.init(style: .insetGrouped)
		self.title = L10n.refreshFromSources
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

		self.refreshBarButtonItem = UIBarButtonItem(title: L10n.refreshEntry, primaryAction: UIAction { [weak self] _ in
			guard let self = self else { return }
			Task {
				await self.refresh()
			}
		})
		self.refreshBarButtonItem.style = .done
		self.refreshBarButtonItem.isEnabled = false
		self.navigationItem.rightBarButtonItem = self.refreshBarButtonItem

		Task { [weak self] in
			guard let self = self else { return }
			await self.loadSources()
		}
	}

	// MARK: - Functions
	/// Loads the sources of the entry with every available one picked.
	private func loadSources() async {
		defer {
			self._prefersActivityIndicatorHidden = true
		}

		do {
			self.sources = try await KService.refreshSources(of: self.kind, entryID: self.entryID).response().data
			self.pickedKeys = Set(self.sources.filter { $0.missing == nil }.map(\.key))
			self.tableView.reloadData()
			self.refreshBarButtonItem.isEnabled = !self.pickedKeys.isEmpty
		} catch let error as APIError {
			self.presentAlertController(title: L10n.error, message: error.message)
		} catch {
			self.presentAlertController(title: L10n.error, message: error.localizedDescription)
		}
	}

	/// Starts refreshing the entry from the picked sources.
	private func refresh() async {
		self.refreshBarButtonItem.isEnabled = false
		let pickedKeys = self.sources.map(\.key).filter { self.pickedKeys.contains($0) }

		do {
			_ = try await KService.refreshEntry(of: self.kind, entryID: self.entryID, sources: pickedKeys).response()
			self.presentAlertController(title: L10n.refreshFromSources, message: L10n.refreshStartedMessage, handler: { [weak self] _ in
				self?.navigationController?.popViewController(animated: true)
			})
		} catch let error as APIError {
			self.refreshBarButtonItem.isEnabled = !self.pickedKeys.isEmpty
			self.presentAlertController(title: L10n.error, message: error.message)
		} catch {
			self.refreshBarButtonItem.isEnabled = !self.pickedKeys.isEmpty
			self.presentAlertController(title: L10n.error, message: error.localizedDescription)
		}
	}
}

// MARK: - KTableViewDataSource
extension RefreshSourcesViewController {
	override func registerCells(for tableView: UITableView) -> [UITableViewCell.Type] {
		return super.registerCells(for: tableView) + [
			CatalogEditorFieldCell.self
		]
	}
}

// MARK: - UITableViewDataSource
extension RefreshSourcesViewController {
	override func numberOfSections(in tableView: UITableView) -> Int {
		return 1 + self.headerSectionOffset
	}

	override func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int {
		return self.contentSection(for: section) == nil ? 0 : self.sources.count
	}

	override func tableView(_ tableView: UITableView, titleForFooterInSection section: Int) -> String? {
		return self.contentSection(for: section) == nil || self.sources.isEmpty ? nil : L10n.refreshSourcesFooter
	}

	override func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
		let cell = tableView.dequeueReusableCell(withIdentifier: CatalogEditorFieldCell.self, for: indexPath)
		guard let source = self.sources[safe: indexPath.row] else { return cell ?? UITableViewCell() }

		cell?.configure(title: source.name, help: source.missing ?? source.detail)
		cell?.delegate = self

		if source.missing == nil {
			cell?.showSwitch(isOn: self.pickedKeys.contains(source.key))
		}

		return cell ?? UITableViewCell()
	}
}

// MARK: - CatalogEditorFieldCellDelegate
extension RefreshSourcesViewController: CatalogEditorFieldCellDelegate {
	func catalogEditorFieldCell(_ cell: CatalogEditorFieldCell, didToggle isOn: Bool) {
		guard let indexPath = self.tableView.indexPath(for: cell), let source = self.sources[safe: indexPath.row] else { return }

		if isOn {
			self.pickedKeys.insert(source.key)
		} else {
			self.pickedKeys.remove(source.key)
		}

		self.refreshBarButtonItem.isEnabled = !self.pickedKeys.isEmpty
	}
}
