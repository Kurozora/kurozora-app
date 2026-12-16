//
//  NewLockViewController.swift
//  Kurozora
//
//  Created by Khoren Katklian on 16/12/2026.
//  Copyright © 2026 Kurozora. All rights reserved.
//

import KurozoraKit
import UIKit

/// The delegate of the screen that adds a lock.
protocol NewLockViewControllerDelegate: AnyObject {
	/// Tells the delegate a lock was added.
	///
	/// - Parameter viewController: The screen that added the lock.
	func newLockViewControllerDidLock(_ viewController: NewLockViewController)
}

/// The screen where staff lock a field of an entry, or the whole entry.
class NewLockViewController: SubSettingsViewController {
	// MARK: - Properties
	/// The kind of the entry.
	let kind: ContributionEntryKind

	/// The identifier of the entry.
	let entryID: String

	/// The object told when a lock is added.
	weak var delegate: NewLockViewControllerDelegate?

	/// The fields a lock can cover.
	private var fields: [LockableField] = []

	/// The picked field.
	private var pickedField: LockableField?

	/// Whether the lock keeps importers out.
	private var isBlockingImporters = true

	/// Whether the lock makes contributors' changes wait for review.
	private var isBlockingContributors = false

	/// The reason for the lock.
	private var reason = ""

	// MARK: - Views
	/// The button that adds the lock.
	private var lockBarButtonItem: UIBarButtonItem!

	// MARK: - Initializers
	/// Creates the screen that locks the given entry.
	///
	/// - Parameters:
	///    - kind: The kind of the entry.
	///    - entryID: The identifier of the entry.
	init(kind: ContributionEntryKind, entryID: String) {
		self.kind = kind
		self.entryID = entryID
		super.init(style: .insetGrouped)
		self.title = L10n.addLock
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

		self.lockBarButtonItem = UIBarButtonItem(title: L10n.lock, primaryAction: UIAction { [weak self] _ in
			guard let self = self else { return }
			Task {
				await self.lock()
			}
		})
		self.lockBarButtonItem.style = .done
		self.lockBarButtonItem.isEnabled = false
		self.navigationItem.rightBarButtonItem = self.lockBarButtonItem

		Task { [weak self] in
			guard let self = self else { return }
			await self.loadFields()
		}
	}

	// MARK: - Functions
	/// Loads the fields a lock can cover.
	private func loadFields() async {
		defer {
			self._prefersActivityIndicatorHidden = true
		}

		do {
			self.fields = try await KService.lockableFields(of: self.kind, entryID: self.entryID).response().data
			self.tableView.reconfigureRows(at: [IndexPath(row: 0, section: Section.field.rawValue + self.headerSectionOffset)])
		} catch let error as APIError {
			self.presentAlertController(title: L10n.error, message: error.message)
		} catch {
			self.presentAlertController(title: L10n.error, message: error.localizedDescription)
		}
	}

	/// Updates the lock button's enabled state.
	private func updateLockButtonState() {
		let hasReason = !self.reason.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
		self.lockBarButtonItem.isEnabled = self.pickedField != nil && (self.isBlockingImporters || self.isBlockingContributors) && hasReason
	}

	/// Adds the lock.
	private func lock() async {
		guard let pickedField = self.pickedField else { return }
		self.view.endEditing(true)

		var request = KService.lockField(
			of: self.kind,
			entryID: self.entryID,
			field: pickedField.key,
			isBlockingImporters: self.isBlockingImporters,
			isBlockingContributors: self.isBlockingContributors,
			reason: self.reason.trimmingCharacters(in: .whitespacesAndNewlines)
		)

		if pickedField.key == nil {
			guard let identityConfirmation = await self.confirmIdentity(
				title: L10n.lockWholeTitle,
				message: L10n.lockWholeTitlePasswordMessage,
				appleMessage: L10n.lockWholeTitleAppleMessage,
				passkeyMessage: L10n.lockWholeTitlePasskeyMessage,
				actionTitle: L10n.lock,
				actionStyle: .default
			) else { return }

			request = request.confirming(identityConfirmation)
		}

		self.lockBarButtonItem.isEnabled = false

		do {
			_ = try await request.response()
			self.delegate?.newLockViewControllerDidLock(self)
			self.navigationController?.popViewController(animated: true)
		} catch let error as APIError {
			self.updateLockButtonState()
			self.presentAlertController(title: L10n.error, message: error.message)
		} catch {
			self.updateLockButtonState()
			self.presentAlertController(title: L10n.error, message: error.localizedDescription)
		}
	}

	/// The menu of the fields.
	///
	/// - Returns: The menu.
	private func fieldMenu() -> UIMenu {
		return UIMenu(children: self.fields.map { field in
			UIAction(title: field.name, state: field == self.pickedField ? .on : .off) { [weak self] _ in
				guard let self = self else { return }
				self.pickedField = field
				self.tableView.reconfigureRows(at: [IndexPath(row: 0, section: Section.field.rawValue + self.headerSectionOffset)])
				self.updateLockButtonState()
			}
		})
	}
}

// MARK: - KTableViewDataSource
extension NewLockViewController {
	override func registerCells(for tableView: UITableView) -> [UITableViewCell.Type] {
		return super.registerCells(for: tableView) + [
			CatalogEditorFieldCell.self,
			CatalogEditorTextFieldCell.self
		]
	}
}

// MARK: - UITableViewDataSource
extension NewLockViewController {
	override func numberOfSections(in tableView: UITableView) -> Int {
		return Section.allCases.count + self.headerSectionOffset
	}

	override func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int {
		switch self.contentSection(for: section).flatMap(Section.init(rawValue:)) {
		case .field, .reason:
			return 1
		case .scope:
			return 2
		case .none:
			return 0
		}
	}

	override func tableView(_ tableView: UITableView, titleForFooterInSection section: Int) -> String? {
		switch self.contentSection(for: section).flatMap(Section.init(rawValue:)) {
		case .scope:
			return L10n.locksExplanation
		default:
			return nil
		}
	}

	override func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
		switch self.contentSection(for: indexPath.section).flatMap(Section.init(rawValue:)) {
		case .field:
			let cell = tableView.dequeueReusableCell(withIdentifier: CatalogEditorFieldCell.self, for: indexPath)
			cell?.configure(title: L10n.lockedField, help: nil)
			cell?.showMenu(title: self.pickedField?.name ?? L10n.chooseField, menu: self.fieldMenu(), isEnabled: !self.fields.isEmpty)
			return cell ?? UITableViewCell()
		case .scope:
			let cell = tableView.dequeueReusableCell(withIdentifier: CatalogEditorFieldCell.self, for: indexPath)
			cell?.delegate = self
			cell?.configure(title: indexPath.row == 0 ? L10n.keepImportersOut : L10n.makeContributorsWait, help: nil)
			cell?.showSwitch(isOn: indexPath.row == 0 ? self.isBlockingImporters : self.isBlockingContributors)
			return cell ?? UITableViewCell()
		case .reason:
			let cell = tableView.dequeueReusableCell(withIdentifier: CatalogEditorTextFieldCell.self, for: indexPath)
			cell?.delegate = self
			cell?.configure(title: nil, help: nil, text: self.reason, placeholder: L10n.reasonPlaceholder, keyboardType: .default)
			return cell ?? UITableViewCell()
		case .none:
			return UITableViewCell()
		}
	}
}

// MARK: - CatalogEditorFieldCellDelegate
extension NewLockViewController: CatalogEditorFieldCellDelegate {
	func catalogEditorFieldCell(_ cell: CatalogEditorFieldCell, didToggle isOn: Bool) {
		guard let indexPath = self.tableView.indexPath(for: cell) else { return }

		if indexPath.row == 0 {
			self.isBlockingImporters = isOn
		} else {
			self.isBlockingContributors = isOn
		}

		self.updateLockButtonState()
	}
}

// MARK: - CatalogEditorTextFieldCellDelegate
extension NewLockViewController: CatalogEditorTextFieldCellDelegate {
	func catalogEditorTextFieldCell(_ cell: CatalogEditorTextFieldCell, didChangeText text: String) {
		self.reason = text
		self.updateLockButtonState()
	}

	func catalogEditorTextFieldCellDidChangeHeight(_ cell: CatalogEditorTextFieldCell) {
		self.tableView.performBatchUpdates(nil)
	}

	func catalogEditorTextFieldCellDidReturn(_ cell: CatalogEditorTextFieldCell) {
		cell.textView.resignFirstResponder()
	}
}

// MARK: - Section
private extension NewLockViewController {
	enum Section: Int, CaseIterable {
		/// The field the lock covers.
		case field = 0

		/// Who the lock keeps out.
		case scope

		/// The reason.
		case reason
	}
}
