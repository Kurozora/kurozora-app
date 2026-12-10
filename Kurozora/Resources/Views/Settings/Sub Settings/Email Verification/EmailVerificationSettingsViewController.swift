//
//  EmailVerificationSettingsViewController.swift
//  Kurozora
//
//  Created by Khoren Katklian on 10/12/2026.
//  Copyright © 2026 Kurozora. All rights reserved.
//

import KurozoraKit
import UIKit

class EmailVerificationSettingsViewController: SubSettingsViewController {
	// MARK: - Properties
	/// Whether a new verification link is being sent.
	private var isSending = false {
		didSet {
			self.navigationItem.rightBarButtonItem = self.isSending ? self.activityIndicatorBarButtonItem : nil
			self.tableView.isUserInteractionEnabled = !self.isSending

			if let cell = self.tableView.cellForRow(at: self.resendIndexPath) as? SettingsCell {
				self.configureResendCell(cell)
			}
		}
	}

	/// The activity indicator shown while a new verification link is being sent.
	private let activityIndicatorBarButtonItem: UIBarButtonItem = {
		let activityIndicatorView = UIActivityIndicatorView(style: .medium)
		activityIndicatorView.startAnimating()
		return UIBarButtonItem(customView: activityIndicatorView)
	}()

	/// The index path of the row that sends a new verification link.
	private var resendIndexPath: IndexPath {
		return IndexPath(row: 0, section: self.headerSectionOffset)
	}

	// MARK: - Initializers
	init() {
		super.init(style: .insetGrouped)
		self.headerImage = .Icons.envelopeBadgeFill
		self.headerTitle = L10n.confirmEmailAddress
		self.headerDescription = L10n.confirmEmailAddressHeaderDescription
	}

	@available(*, unavailable)
	required init?(coder: NSCoder) {
		fatalError("init(coder:) has not been implemented")
	}

	// MARK: - View
	override func viewDidLoad() {
		super.viewDidLoad()

		self.tableView.cellLayoutMarginsFollowReadableWidth = true
	}

	// MARK: - Functions
	/// Sends a new verification link to the user's email address.
	private func sendVerificationEmail() async {
		guard !self.isSending, KNetworkManager.isConnected else { return }

		self.isSending = true
		defer { self.isSending = false }

		do {
			_ = try await KService.sendEmailVerification().response()
			self.presentAlertController(title: L10n.emailVerificationSent, message: L10n.emailVerificationSentMessage)
		} catch let error as APIError {
			self.presentAlertController(title: L10n.error, message: error.message)
		} catch {
			self.presentAlertController(title: L10n.error, message: error.localizedDescription)
		}
	}

	/// Configures the given cell as the row that sends a new verification link.
	///
	/// - Parameter cell: The cell to configure.
	private func configureResendCell(_ cell: SettingsCell) {
		cell.configure(title: L10n.resendEmail, isEnabled: KNetworkManager.isConnected && !self.isSending)
		cell.isTitleTinted = true
		cell.chevronImageView?.isHidden = true
	}
}

// MARK: - KTableViewDataSource
extension EmailVerificationSettingsViewController {
	override func registerCells(for tableView: UITableView) -> [UITableViewCell.Type] {
		return super.registerCells(for: tableView) + [SettingsCell.self]
	}
}

// MARK: - UITableViewDataSource
extension EmailVerificationSettingsViewController {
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

		guard let cell = tableView.dequeueReusableCell(withIdentifier: SettingsCell.self, for: indexPath) else {
			return UITableViewCell()
		}

		self.configureResendCell(cell)
		return cell
	}
}

// MARK: - UITableViewDelegate
extension EmailVerificationSettingsViewController {
	override func tableView(_ tableView: UITableView, didSelectRowAt indexPath: IndexPath) {
		tableView.deselectRow(at: indexPath, animated: true)

		guard indexPath == self.resendIndexPath else { return }

		Task { [weak self] in
			guard let self = self else { return }
			await self.sendVerificationEmail()
		}
	}
}
