//
//  LibraryDeleteTableViewController.swift
//  Kurozora
//
//  Created by Khoren Katklian on 02/10/2024.
//  Copyright © 2024 Kurozora. All rights reserved.
//

import KurozoraKit
import UIKit

class LibraryDeleteTableViewController: ServiceTableViewController {
	// MARK: - Views
	private var rightNavigationBarButton: UIBarButtonItem!

	// MARK: - Initializers
	init() {
		super.init(style: .grouped)
	}

	required init?(coder: NSCoder) {
		super.init(coder: coder)
	}

	// MARK: - Properties
	var selectedLibraryKind: LibraryKind? {
		didSet {
			self.tableView.reloadData()
		}
	}

	// MARK: - View
	override func viewDidLoad() {
		super.viewDidLoad()

		self.title = L10n.libraryDeleteHeadline

		self.configureNavigationItems()

		// Confgure properties
		self.previewImage = .Promotional.libraryTrash
		self.serviceType = .libraryDelete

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

	/// Dismiss the view. Used by the dismiss button when presented modally.
	@objc func dismissButtonPressed() {
		self.dismiss(animated: true, completion: nil)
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

// MARK: - UITableViewDataSource
extension LibraryDeleteTableViewController {
	override func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int {
		switch Section(rawValue: section) {
		case .body:
			return Row.allCases.count
		default:
			return 1
		}
	}

	override func registerCells(for tableView: UITableView) -> [UITableViewCell.Type] {
		return [
			ServicePreviewTableViewCell.self,
			ServiceHeaderTableViewCell.self,
			ServiceFooterTableViewCell.self,
			SelectTableViewCell.self
		]
	}

	override func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
		switch Section(rawValue: indexPath.section) {
		case .body:
			switch Row(rawValue: indexPath.row) {
			case .library:
				guard let selectTableViewCell = tableView.dequeueReusableCell(withIdentifier: SelectTableViewCell.self, for: indexPath) else {
					fatalError("Cannot dequeue reusable cell with identifier \(SelectTableViewCell.reuseID)")
				}
				selectTableViewCell.configureCell(using: "\(self.selectedLibraryKind?.stringValue ?? L10n.selectLibrary) ▾", buttonTag: indexPath.row)
				selectTableViewCell.delegate = self
				return selectTableViewCell
			default:
				return super.tableView(tableView, cellForRowAt: indexPath)
			}
		default:
			return super.tableView(tableView, cellForRowAt: indexPath)
		}
	}
}

// MARK: - SelectTableViewCellDelegate
extension LibraryDeleteTableViewController: SelectTableViewCellDelegate {
	func selectTableViewCell(_ cell: SelectTableViewCell, didPressButton selectButton: UIButton) {
		switch Row(rawValue: selectButton.tag) {
		case .library:
			let actionSheetAlertController = UIAlertController.actionSheetWithItems(items: LibraryKind.alertControllerItems, currentSelection: self.selectedLibraryKind, action: { [weak self] _, value in
				guard let self = self else { return }
				self.selectedLibraryKind = value
				self.rightNavigationBarButton.isEnabled = true
			})

			// Present the controller
			if let popoverController = actionSheetAlertController.popoverPresentationController {
				popoverController.sourceView = selectButton
				popoverController.sourceRect = selectButton.bounds
			}

			if (self.navigationController?.visibleViewController as? UIAlertController) == nil {
				self.present(actionSheetAlertController, animated: true, completion: nil)
			}
		default:
			break
		}
	}
}

extension LibraryDeleteTableViewController {
	enum Row: Int, CaseIterable {
		case library
	}
}
