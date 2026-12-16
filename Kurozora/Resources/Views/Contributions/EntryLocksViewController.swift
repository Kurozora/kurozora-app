//
//  EntryLocksViewController.swift
//  Kurozora
//
//  Created by Khoren Katklian on 16/12/2026.
//  Copyright © 2026 Kurozora. All rights reserved.
//

import KurozoraKit
import UIKit

/// The screen that lists the locks on an entry's fields.
class EntryLocksViewController: SubSettingsViewController {
	// MARK: - Properties
	/// The kind of the entry.
	let kind: ContributionEntryKind

	/// The identifier of the entry.
	let entryID: String

	/// The locks on the entry.
	private var locks: [FieldLock] = []

	/// The identifiers of the locks released on this screen.
	private var releasedLockIDs: Set<String> = []

	// MARK: - Initializers
	/// Creates the list of locks on the given entry.
	///
	/// - Parameters:
	///    - kind: The kind of the entry.
	///    - entryID: The identifier of the entry.
	init(kind: ContributionEntryKind, entryID: String) {
		self.kind = kind
		self.entryID = entryID
		super.init(style: .insetGrouped)
		self.title = L10n.entryLocks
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

		self.navigationItem.rightBarButtonItem = UIBarButtonItem(title: L10n.addLock, primaryAction: UIAction { [weak self] _ in
			guard let self = self else { return }
			let newLockViewController = NewLockViewController(kind: self.kind, entryID: self.entryID)
			newLockViewController.delegate = self
			self.show(newLockViewController, sender: nil)
		})

		Task { [weak self] in
			guard let self = self else { return }
			await self.loadLocks()
		}
	}

	// MARK: - Functions
	/// Loads the locks on the entry.
	private func loadLocks() async {
		defer {
			self._prefersActivityIndicatorHidden = true
		}

		do {
			self.locks = try await KService.entryLocks(of: self.kind, entryID: self.entryID).response().data
			self.releasedLockIDs.removeAll()
			self.tableView.reloadData()
			self.emptyBackgroundView.configureLabels(title: L10n.entryLocks, detail: L10n.nothingHereYet)
			self.tableView.backgroundView = self.locks.isEmpty ? self.emptyBackgroundView : nil
		} catch let error as APIError {
			self.presentAlertController(title: L10n.error, message: error.message)
		} catch {
			self.presentAlertController(title: L10n.error, message: error.localizedDescription)
		}
	}

	/// Releases a lock.
	///
	/// - Parameters:
	///    - lock: The lock to release.
	///    - indexPath: The index path of the lock's row.
	///
	/// - Returns: Whether the lock was released.
	private func release(_ lock: FieldLock, at indexPath: IndexPath) async -> Bool {
		do {
			_ = try await KService.releaseLock(of: self.kind, entryID: self.entryID, lockID: lock.id).response()
			self.releasedLockIDs.insert(lock.id)
			self.tableView.reconfigureRows(at: [indexPath])
			return true
		} catch let error as APIError {
			self.presentAlertController(title: L10n.error, message: error.message)
		} catch {
			self.presentAlertController(title: L10n.error, message: error.localizedDescription)
		}

		return false
	}

	/// The line that says who the lock keeps out.
	///
	/// - Parameter lock: The lock.
	///
	/// - Returns: The line.
	private func scopeText(of lock: FieldLock) -> String {
		switch (lock.attributes.blocksImporters, lock.attributes.blocksContributors) {
		case (true, true):
			return L10n.lockedForEveryone
		case (true, false):
			return L10n.lockedForImporters
		default:
			return L10n.lockedForContributors
		}
	}
}

// MARK: - KTableViewDataSource
extension EntryLocksViewController {
	override func registerCells(for tableView: UITableView) -> [UITableViewCell.Type] {
		return super.registerCells(for: tableView) + [
			CatalogEditorFieldCell.self
		]
	}
}

// MARK: - UITableViewDataSource
extension EntryLocksViewController {
	override func numberOfSections(in tableView: UITableView) -> Int {
		return 1 + self.headerSectionOffset
	}

	override func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int {
		return self.contentSection(for: section) == nil ? 0 : self.locks.count
	}

	override func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
		let cell = tableView.dequeueReusableCell(withIdentifier: CatalogEditorFieldCell.self, for: indexPath)
		guard let lock = self.locks[safe: indexPath.row] else { return cell ?? UITableViewCell() }

		let author = lock.relationships?.users?.data.first?.attributes.username
		let upstreamValues = lock.attributes.upstreamValues.map { "\($0.importer): \($0.value ?? L10n.noValue)" }
		let help = ([self.scopeText(of: lock), lock.attributes.reason, author] + upstreamValues).compactMap { $0 }.joined(separator: "\n")
		cell?.configure(title: lock.attributes.name, help: help)
		cell?.showDetail(self.releasedLockIDs.contains(lock.id) ? L10n.changeDone : nil)
		return cell ?? UITableViewCell()
	}
}

// MARK: - UITableViewDelegate
extension EntryLocksViewController {
	override func tableView(_ tableView: UITableView, trailingSwipeActionsConfigurationForRowAt indexPath: IndexPath) -> UISwipeActionsConfiguration? {
		guard
			let lock = self.locks[safe: indexPath.row],
			lock.attributes.releasedAt == nil,
			!self.releasedLockIDs.contains(lock.id)
		else { return nil }

		let releaseAction = UIContextualAction(style: .destructive, title: L10n.releaseLock) { [weak self] _, _, completion in
			guard let self = self else { return }
			Task {
				completion(await self.release(lock, at: indexPath))
			}
		}
		return UISwipeActionsConfiguration(actions: [releaseAction])
	}
}

// MARK: - NewLockViewControllerDelegate
extension EntryLocksViewController: NewLockViewControllerDelegate {
	func newLockViewControllerDidLock(_ viewController: NewLockViewController) {
		Task { [weak self] in
			guard let self = self else { return }
			await self.loadLocks()
		}
	}
}
