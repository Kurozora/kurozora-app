//
//  LibraryDeleteTableViewController.swift
//  Kurozora
//
//  Created by Khoren Katklian on 02/10/2024.
//  Copyright © 2024 Kurozora. All rights reserved.
//

import KurozoraKit
import UIKit

class LibraryDeleteTableViewController: SubSettingsViewController {
	// MARK: - Views
	private var rightNavigationBarButton: UIBarButtonItem!

	// MARK: - Properties
	/// The library to delete.
	private var selectedLibraryKind: LibraryKind? {
		didSet {
			self.rightNavigationBarButton.isEnabled = self.selectedLibraryKind != nil
			self.tableView.reconfigureRows(at: [IndexPath(row: 0, section: self.headerSectionOffset)])
		}
	}

	// MARK: - Initializers
	init() {
		super.init(style: .insetGrouped)
		self.headerImage = .Icons.libraryTrash
		self.headerTitle = L10n.libraryDeleteHeadline
		self.headerDescription = L10n.libraryDeleteSubheadline
		self.keepsTitleVisible = true
	}

	@available(*, unavailable)
	required init?(coder: NSCoder) {
		fatalError("init(coder:) has not been implemented")
	}

	// MARK: - View
	override func viewDidLoad() {
		super.viewDidLoad()

		self.title = L10n.libraryDeleteHeadline
		self.tableView.cellLayoutMarginsFollowReadableWidth = true
		self.tableView.estimatedSectionHeaderHeight = 0
		self.tableView.estimatedSectionFooterHeight = 0

		self.configureNavigationItems()
		self.rightNavigationBarButton.isEnabled = false
	}

	// MARK: - Functions
	/// Configures the navigation items.
	private func configureNavigationItems() {
		let rightNavigationBarButton = UIBarButtonItem(
			title: L10n.delete,
			style: .plain,
			target: self,
			action: #selector(rightNavigationBarButtonPressed(sender:))
		)
		rightNavigationBarButton.tintColor = UIColor(red: 1, green: 0.3019607843, blue: 0.262745098, alpha: 1)
		self.rightNavigationBarButton = rightNavigationBarButton
		self.navigationItem.rightBarButtonItem = rightNavigationBarButton
	}

	/// Dismisses the view.
	@objc func dismissButtonPressed() {
		self.dismiss(animated: true, completion: nil)
	}

	/// Returns the menu of the libraries that can be deleted.
	///
	/// - Returns: The menu of the libraries.
	private func libraryKindMenu() -> UIMenu {
		return UIMenu(options: .singleSelection, children: LibraryKind.allCases.map { libraryKind in
			UIAction(title: libraryKind.localizedName, state: libraryKind == self.selectedLibraryKind ? .on : .off) { [weak self] _ in
				self?.selectedLibraryKind = libraryKind
			}
		})
	}

	// MARK: - IBActions
	@IBAction func rightNavigationBarButtonPressed(sender: AnyObject) {
		guard let selectedLibraryKind = self.selectedLibraryKind else { return }

		Task { [weak self] in
			guard let self = self else { return }
			guard let identityConfirmation = await self.confirmIdentity(
				title: L10n.libraryDeleteHeadline,
				message: L10n.libraryDeleteFooter,
				appleMessage: L10n.libraryDeleteAppleConfirmation,
				passkeyMessage: L10n.libraryDeletePasskeyConfirmation,
				actionTitle: L10n.deletePermanently
			) else { return }

			self.rightNavigationBarButton.isEnabled = false

			do {
				let request = switch identityConfirmation {
				case .password(let password): KService.clearLibrary(selectedLibraryKind, password: password)
				case .appleIDToken(let appleIDToken): KService.clearLibrary(selectedLibraryKind, withAppleIDToken: appleIDToken)
				case .passkey(let passkey): KService.clearLibrary(selectedLibraryKind, withPasskey: passkey)
				}
				_ = try await request.response()

				if let userSlug = User.current?.attributes.slug {
					LibraryStore.shared.applyCleared(kind: selectedLibraryKind, userSlug: userSlug)
				}
			} catch let error as APIError {
				self.presentAlertController(title: L10n.cantDeleteLibrary, message: error.message)
				self.rightNavigationBarButton.isEnabled = true
				print("----- Library delete failed", error.message)
			} catch {
				print("----- Library delete failed", error.localizedDescription)
			}
		}
	}
}

// MARK: - KTableViewDataSource
extension LibraryDeleteTableViewController {
	override func registerCells(for tableView: UITableView) -> [UITableViewCell.Type] {
		return super.registerCells(for: tableView) + [
			MenuSettingsCell.self
		]
	}
}

// MARK: - UITableViewDataSource
extension LibraryDeleteTableViewController {
	override func numberOfSections(in tableView: UITableView) -> Int {
		return 1 + self.headerSectionOffset
	}

	override func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int {
		return 1
	}

	override func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
		if let headerCell = self.settingsHeaderCell(for: tableView, at: indexPath) {
			return headerCell
		}

		guard let cell = tableView.dequeueReusableCell(withIdentifier: MenuSettingsCell.self, for: indexPath) else {
			fatalError("Cannot dequeue reusable cell with identifier \(MenuSettingsCell.reuseID)")
		}
		cell.configure(title: L10n.library, buttonTitle: self.selectedLibraryKind?.localizedName ?? L10n.select)
		cell.menuActionButton.menu = self.libraryKindMenu()
		return cell
	}

	override func tableView(_ tableView: UITableView, titleForFooterInSection section: Int) -> String? {
		guard self.contentSection(for: section) != nil else { return nil }
		return L10n.libraryDeleteFooter
	}
}
