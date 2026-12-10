//
//  ChildAccountSettingsViewController.swift
//  Kurozora
//
//  Created by Khoren Katklian on 10/12/2026.
//  Copyright © 2026 Kurozora. All rights reserved.
//

import KurozoraKit
import UIKit

class ChildAccountSettingsViewController: SubSettingsViewController {
	// MARK: - Views
	private let profileImageView = ProfileImageView(frame: .zero)
	private let profileBorderView = BorderView()
	private let usernameLabel = KLabel()
	private let slugLabel = KSecondaryLabel()

	// MARK: - Properties
	/// The child account whose settings are shown.
	private var child: User

	/// Called with the child account after its settings change.
	var onUpdate: ((User) -> Void)?

	/// Called with the child account after it's disconnected.
	var onDisconnect: ((User) -> Void)?

	/// The languages by code.
	private let languages = AccountTableViewController.loadOptions(from: "App Languages")

	/// The TV ratings by weight.
	private var tvRatings: [String: String] = [:]

	/// The time zones by identifier.
	private let timezones = AccountTableViewController.loadOptions(from: "App Timezones")

	/// Whether the child account is being disconnected.
	private var isDisconnecting = false {
		didSet {
			self.navigationItem.rightBarButtonItem = self.isDisconnecting ? self.activityIndicatorBarButtonItem : nil
			self.navigationItem.hidesBackButton = self.isDisconnecting
			self.tableView.isUserInteractionEnabled = !self.isDisconnecting
		}
	}

	/// The activity indicator shown while the child account is being disconnected.
	private let activityIndicatorBarButtonItem: UIBarButtonItem = {
		let activityIndicatorView = UIActivityIndicatorView(style: .medium)
		activityIndicatorView.startAnimating()
		return UIBarButtonItem(customView: activityIndicatorView)
	}()

	// MARK: - Initializers
	/// Creates the settings of the given child account.
	///
	/// - Parameter child: The child account whose settings are shown.
	init(child: User) {
		self.child = child
		super.init(style: .insetGrouped)
	}

	@available(*, unavailable)
	required init?(coder: NSCoder) {
		fatalError("init(coder:) has not been implemented")
	}

	// MARK: - View
	override func viewDidLoad() {
		super.viewDidLoad()

		self.title = self.child.attributes.username
		self.tableView.cellLayoutMarginsFollowReadableWidth = true
		self.tableView.sectionHeaderHeight = 18

		let adultTVRatings = [-1, 5]
		self.tvRatings = AccountTableViewController.loadOptions(from: "App TV Ratings")
		if !adultTVRatings.contains(User.current?.attributes.preferredTVRating ?? 0), !adultTVRatings.contains(self.child.attributes.preferredTVRating ?? 0) {
			self.tvRatings.removeValue(forKey: "-1")
			self.tvRatings.removeValue(forKey: "5")
		}

		self.configureTableHeaderView()
		self.configureChildDetails()
	}

	override func viewDidLayoutSubviews() {
		super.viewDidLayoutSubviews()
		self.updateTableHeaderWidth()
		self.profileBorderView.cornerRadius = self.profileImageView.bounds.height / 2.0
	}

	// MARK: - Functions
	/// Configures the header with the child account's details.
	private func configureChildDetails() {
		self.usernameLabel.text = self.child.attributes.username
		self.slugLabel.text = "@\(self.child.attributes.slug)"
		self.child.attributes.profileImage(imageView: self.profileImageView)
	}

	/// Saves the given changes to the child account.
	///
	/// - Parameter request: The request with the changes.
	private func save(_ request: UpdateChildAccountRequest) async throws {
		guard let child = try await request.response().data.first else { return }

		self.child = child
		self.tableView.reconfigureRows(at: Row.preferences.compactMap { self.indexPath(for: $0) })
		self.onUpdate?(child)
	}

	/// Saves the given changes and shows any error.
	///
	/// - Parameter request: The request with the changes.
	private func saveShowingErrors(_ request: UpdateChildAccountRequest) async {
		do {
			try await self.save(request)
		} catch let error as APIError {
			self.presentAlertController(title: L10n.error, message: error.message)
		} catch {
			self.presentAlertController(title: L10n.error, message: error.localizedDescription)
		}
	}

	/// Opens a picker for the given preference.
	///
	/// - Parameters:
	///    - items: The options by value.
	///    - selectedKey: The value of the selected option.
	///    - title: The title of the picker.
	///    - descriptionText: The description of the picker.
	///    - request: Returns the request that saves the chosen value.
	private func showPicker(items: [String: String], selectedKey: String?, title: String, descriptionText: String, request: @escaping (String) -> UpdateChildAccountRequest?) {
		let viewController = SettingsPickerTableViewController(items: items, selectedKey: selectedKey, descriptionText: descriptionText)
		viewController.title = title
		viewController.selectionHandler = { [weak self] key in
			guard let self = self, let request = request(key) else { return }
			await self.saveShowingErrors(request)
		}
		self.show(viewController, sender: nil)
	}

	/// Returns the index path of the given row.
	///
	/// - Parameter row: The row.
	///
	/// - Returns: The index path of the row.
	private func indexPath(for row: Row) -> IndexPath? {
		for section in Section.allCases {
			if let index = section.rows.firstIndex(of: row) {
				return IndexPath(row: index, section: section.rawValue)
			}
		}

		return nil
	}

	/// Configures the header that shows the child account's profile image, username, and slug.
	private func configureTableHeaderView() {
		let headerView = UIView(frame: CGRect(x: 0, y: 0, width: self.tableView.bounds.width, height: 170))
		headerView.preservesSuperviewLayoutMargins = true
		headerView.backgroundColor = .clear
		headerView.layoutMargins = UIEdgeInsets(top: 20, left: self.tableView.layoutMargins.left, bottom: 10, right: self.tableView.layoutMargins.right)

		let stackView = UIStackView(arrangedSubviews: [self.profileImageView, self.usernameLabel, self.slugLabel])
		stackView.axis = .vertical
		stackView.alignment = .center
		stackView.translatesAutoresizingMaskIntoConstraints = false

		self.profileImageView.translatesAutoresizingMaskIntoConstraints = false
		self.profileImageView.contentMode = .scaleAspectFill
		self.profileImageView.layer.borderWidth = 0
		self.usernameLabel.textAlignment = .center
		self.slugLabel.textAlignment = .center
		self.usernameLabel.font = UIFont.preferredFont(forTextStyle: .headline)
		self.slugLabel.font = UIFont.preferredFont(forTextStyle: .caption1)

		headerView.addSubview(stackView)

		self.profileBorderView.isUserInteractionEnabled = false
		self.profileBorderView.translatesAutoresizingMaskIntoConstraints = false
		headerView.addSubview(self.profileBorderView)

		NSLayoutConstraint.activate([
			self.profileImageView.heightAnchor.constraint(equalToConstant: 80),
			self.profileImageView.widthAnchor.constraint(equalToConstant: 80),

			stackView.topAnchor.constraint(equalTo: headerView.layoutMarginsGuide.topAnchor),
			stackView.bottomAnchor.constraint(equalTo: headerView.layoutMarginsGuide.bottomAnchor),
			stackView.centerXAnchor.constraint(equalTo: headerView.layoutMarginsGuide.centerXAnchor),
			stackView.leadingAnchor.constraint(greaterThanOrEqualTo: headerView.layoutMarginsGuide.leadingAnchor),
			stackView.trailingAnchor.constraint(lessThanOrEqualTo: headerView.layoutMarginsGuide.trailingAnchor),

			self.profileBorderView.topAnchor.constraint(equalTo: self.profileImageView.topAnchor),
			self.profileBorderView.leadingAnchor.constraint(equalTo: self.profileImageView.leadingAnchor),
			self.profileBorderView.trailingAnchor.constraint(equalTo: self.profileImageView.trailingAnchor),
			self.profileBorderView.bottomAnchor.constraint(equalTo: self.profileImageView.bottomAnchor)
		])

		stackView.setCustomSpacing(8, after: self.profileImageView)

		self.tableView.tableHeaderView = headerView
	}

	/// Keeps the header as wide as the table view.
	private func updateTableHeaderWidth() {
		guard let headerView = self.tableView.tableHeaderView else { return }
		let width = self.tableView.bounds.width
		guard width > 0 else { return }

		if headerView.frame.width != width {
			headerView.frame.size.width = width
			self.tableView.tableHeaderView = headerView
		}
	}

	/// Configures the given cell as the given preference row.
	///
	/// - Parameters:
	///    - cell: The cell to configure.
	///    - row: The preference row.
	private func configurePreferenceCell(_ cell: SettingsCell, for row: Row) {
		let attributes = self.child.attributes

		switch row {
		case .language:
			cell.configure(title: L10n.language, detail: self.languages[attributes.preferredLanguage ?? ""], icon: .Icons.characterBubble2, isEnabled: KNetworkManager.isConnected)
		case .tvRating:
			let tvRating = attributes.preferredTVRating.map { String($0) } ?? ""
			let detail = self.tvRatings[tvRating]?.replacingOccurrences(of: " - .*", with: "", options: .regularExpression)
			cell.configure(title: L10n.tvRating, detail: detail, icon: .Icons.tvPg, isEnabled: KNetworkManager.isConnected)
		case .timezone:
			let detail = self.timezones[attributes.preferredTimezone ?? ""]?.replacingOccurrences(of: ".*\\/|\\s*\\(.*\\)", with: "", options: .regularExpression)
			cell.configure(title: L10n.timezone, detail: detail, icon: .Icons.globe, isEnabled: KNetworkManager.isConnected)
		case .ratingStyle:
			cell.configure(title: L10n.ratingStyle, detail: (attributes.ratingStyle ?? .standard).localizedName, icon: .Icons.star, isEnabled: KNetworkManager.isConnected)
		case .disconnect:
			break
		}

		cell.chevronImageView?.isHidden = false
	}
}

// MARK: - KTableViewDataSource
extension ChildAccountSettingsViewController {
	override func registerCells(for tableView: UITableView) -> [UITableViewCell.Type] {
		return super.registerCells(for: tableView) + [
			DestructiveSettingsCell.self,
			SettingsCell.self
		]
	}
}

// MARK: - UITableViewDataSource
extension ChildAccountSettingsViewController {
	override func numberOfSections(in tableView: UITableView) -> Int {
		return Section.allCases.count
	}

	override func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int {
		return Section(rawValue: section)?.rows.count ?? 0
	}

	override func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
		guard let row = Section(rawValue: indexPath.section)?.rows[safe: indexPath.row] else { return UITableViewCell() }

		switch row {
		case .disconnect:
			guard let cell = tableView.dequeueReusableCell(withIdentifier: DestructiveSettingsCell.self, for: indexPath) else { return UITableViewCell() }

			cell.configure(title: L10n.disconnectChildAccount, isEnabled: KNetworkManager.isConnected)
			return cell
		default:
			guard let cell = tableView.dequeueReusableCell(withIdentifier: SettingsCell.self, for: indexPath) else { return UITableViewCell() }

			self.configurePreferenceCell(cell, for: row)
			return cell
		}
	}

	override func tableView(_ tableView: UITableView, titleForFooterInSection section: Int) -> String? {
		guard Section(rawValue: section) == .disconnect else { return nil }
		return L10n.disconnectChildAccountFooter
	}
}

// MARK: - UITableViewDelegate
extension ChildAccountSettingsViewController {
	override func tableView(_ tableView: UITableView, shouldHighlightRowAt indexPath: IndexPath) -> Bool {
		return KNetworkManager.isConnected
	}

	override func tableView(_ tableView: UITableView, didSelectRowAt indexPath: IndexPath) {
		tableView.deselectRow(at: indexPath, animated: true)

		guard KNetworkManager.isConnected, let row = Section(rawValue: indexPath.section)?.rows[safe: indexPath.row] else { return }

		let userIdentity = UserIdentity(id: self.child.id)
		let attributes = self.child.attributes

		switch row {
		case .language:
			self.showPicker(items: self.languages, selectedKey: attributes.preferredLanguage, title: L10n.language, descriptionText: L10n.languagePickerDescription) { key in
				KService.updateChildAccount(userIdentity).preferredLanguage(key)
			}
		case .tvRating:
			self.showPicker(items: self.tvRatings, selectedKey: attributes.preferredTVRating.map { String($0) }, title: L10n.tvRating, descriptionText: L10n.tvRatingPickerDescription) { key in
				Int(key).map { KService.updateChildAccount(userIdentity).preferredTVRating($0) }
			}
		case .timezone:
			self.showPicker(items: self.timezones, selectedKey: attributes.preferredTimezone, title: L10n.timeZone, descriptionText: L10n.timezonePickerDescription) { key in
				KService.updateChildAccount(userIdentity).preferredTimezone(key)
			}
		case .ratingStyle:
			let viewController = RatingStyleTableViewController(ratingStyle: attributes.ratingStyle ?? .standard) { [weak self] ratingStyle in
				guard let self = self else { return }
				try await self.save(KService.updateChildAccount(userIdentity).ratingStyle(ratingStyle))
			}
			self.show(viewController, sender: nil)
		case .disconnect:
			Task { [weak self] in
				guard let self = self else { return }
				guard await FamilySettingsViewController.disconnect(self.child, presentingFrom: self, setDisconnecting: { self.isDisconnecting = $0 }) else { return }

				self.onDisconnect?(self.child)
				self.navigationController?.popViewController(animated: true)
			}
		}
	}
}

// MARK: - Section
private extension ChildAccountSettingsViewController {
	enum Section: Int, CaseIterable {
		/// The section of the child account's preferences.
		case preferences = 0

		/// The section that disconnects the child account.
		case disconnect

		/// The rows of the section.
		var rows: [Row] {
			switch self {
			case .preferences:
				return Row.preferences
			case .disconnect:
				return [.disconnect]
			}
		}
	}

	enum Row: CaseIterable {
		/// The row of the language preference.
		case language

		/// The row of the TV rating preference.
		case tvRating

		/// The row of the time zone preference.
		case timezone

		/// The row of the rating style preference.
		case ratingStyle

		/// The row that disconnects the child account.
		case disconnect

		/// The rows of the child account's preferences.
		static let preferences: [Row] = [.language, .tvRating, .timezone, .ratingStyle]
	}
}
