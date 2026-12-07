//
//  LibraryImportTableViewController.swift
//  Kurozora
//
//  Created by Khoren Katklian on 17/02/2020.
//  Copyright © 2020 Kurozora. All rights reserved.
//

import KurozoraKit
import UIKit
import UniformTypeIdentifiers

class LibraryImportTableViewController: SubSettingsViewController {
	// MARK: - Views
	private var rightNavigationBarButton: UIBarButtonItem!

	/// The bar button item shown in place of the import button while an upload is in flight.
	private var activityIndicatorBarButtonItem: UIBarButtonItem!

	// MARK: - Properties
	/// The content types of the files a library can be imported from.
	static let supportedContentTypes: [UTType] = [.xml, .gzip, .zip]

	/// The name of the gesture that opens the privacy policy from the file section's footer.
	private static let privacyPolicyGestureName = "privacyPolicyFooterTap"

	/// The service the library is imported from.
	private var selectedImportService: LibraryImport.Service? {
		didSet {
			self.headerImage = self.serviceImage
			self.reconfigureRows([.service], includingHeader: true)
		}
	}

	/// How the import treats the existing library.
	private var selectedImportBehavior: LibraryImport.Behavior? {
		didSet {
			self.reconfigureRows([.behavior])
		}
	}

	/// The file the library is imported from.
	var selectedFileURL: URL? {
		didSet {
			self.reconfigureRows([.fileName])
		}
	}

	/// Whether an upload is in flight.
	private var isImporting = false {
		didSet {
			self.navigationItem.rightBarButtonItem = self.isImporting ? self.activityIndicatorBarButtonItem : self.rightNavigationBarButton
			self.updateImportButtonState()
		}
	}

	/// The icon of the selected service.
	private var serviceImage: UIImage {
		switch self.selectedImportService {
		case .mal:
			return .Icons.Brands.myAnimeList
		case .kitsu:
			return .Icons.Brands.kitsu
		case nil:
			return .Icons.libraryArrowDownDocument
		}
	}

	/// The sentence linking to the privacy policy.
	private var privacyPolicySentence: String {
		return (L10n.visitPrivacyPolicy.value() as? NSAttributedString)?.string ?? L10n.privacyPolicy
	}

	// MARK: - Initializers
	init() {
		super.init(style: .insetGrouped)
		self.headerTitle = L10n.libraryImportHeadline
		self.headerDescription = L10n.libraryImportSubheadline
		self.keepsTitleVisible = true
		self.headerImage = self.serviceImage
	}

	@available(*, unavailable)
	required init?(coder: NSCoder) {
		fatalError("init(coder:) has not been implemented")
	}

	// MARK: - View
	override func viewDidLoad() {
		super.viewDidLoad()

		self.title = L10n.importLibrary
		self.tableView.cellLayoutMarginsFollowReadableWidth = true
		self.tableView.estimatedSectionHeaderHeight = 0
		self.tableView.estimatedSectionFooterHeight = 0

		self.configureNavigationItems()
		self.updateImportButtonState()
	}

	// MARK: - Functions
	/// Configures the navigation items.
	private func configureNavigationItems() {
		let rightNavigationBarButton = UIBarButtonItem(
			title: L10n.importButton,
			style: .plain,
			target: self,
			action: #selector(rightNavigationBarButtonPressed(sender:))
		)
		self.rightNavigationBarButton = rightNavigationBarButton
		self.navigationItem.rightBarButtonItem = rightNavigationBarButton

		let activityIndicatorView = UIActivityIndicatorView(style: .medium)
		activityIndicatorView.startAnimating()
		self.activityIndicatorBarButtonItem = UIBarButtonItem(customView: activityIndicatorView)
	}

	/// Dismisses the view.
	@objc func dismissButtonPressed() {
		self.dismiss(animated: true, completion: nil)
	}

	/// Updates the import button's enabled state.
	private func updateImportButtonState() {
		let hasEverySelection = self.selectedImportService != nil && self.selectedImportBehavior != nil && self.selectedFileURL != nil
		self.rightNavigationBarButton.isEnabled = hasEverySelection && !self.isImporting
	}

	/// Reconfigures the given rows and updates the import button.
	///
	/// - Parameters:
	///    - rows: The rows to reconfigure.
	///    - includingHeader: Whether to reconfigure the header too.
	private func reconfigureRows(_ rows: [Row], includingHeader: Bool = false) {
		var indexPaths = rows.compactMap { self.indexPath(for: $0) }
		if includingHeader, self.hasSettingsHeader {
			indexPaths.append(IndexPath(row: 0, section: 0))
		}

		if self.isViewLoaded {
			self.tableView.reconfigureRows(at: indexPaths)
			self.updateImportButtonState()
		}
	}

	/// Returns the index path of the given row.
	///
	/// - Parameter row: The row to find.
	///
	/// - Returns: The index path of the row.
	private func indexPath(for row: Row) -> IndexPath? {
		for section in Section.allCases {
			if let index = section.rows.firstIndex(of: row) {
				return IndexPath(row: index, section: section.rawValue + self.headerSectionOffset)
			}
		}

		return nil
	}

	/// Returns the row at the given index path.
	///
	/// - Parameter indexPath: The index path of the row.
	///
	/// - Returns: The row at the index path.
	private func row(at indexPath: IndexPath) -> Row? {
		guard
			let contentSection = self.contentSection(for: indexPath.section),
			let section = Section(rawValue: contentSection)
		else { return nil }
		return section.rows[safe: indexPath.row]
	}

	/// Returns a menu of the given options with the selected one marked.
	///
	/// - Parameters:
	///    - options: The options of the menu.
	///    - selectedOption: The option that is selected.
	///    - title: The title of an option.
	///    - select: The closure called with the option picked.
	///
	/// - Returns: The menu of the options.
	private func menu<Option: Equatable>(options: [Option], selectedOption: Option?, title: (Option) -> String, select: @escaping (Option) -> Void) -> UIMenu {
		return UIMenu(options: .singleSelection, children: options.map { option in
			UIAction(title: title(option), state: option == selectedOption ? .on : .off) { _ in
				select(option)
			}
		})
	}

	/// Shows the file picker.
	private func showDocumentPicker() {
		let documentPicker = UIDocumentPickerViewController(forOpeningContentTypes: Self.supportedContentTypes)
		documentPicker.delegate = self
		documentPicker.modalPresentationStyle = .formSheet
		self.present(documentPicker, animated: true, completion: nil)
	}

	/// Shows the privacy policy.
	private func showPrivacyPolicy() {
		let kNavigationController = KNavigationController(rootViewController: LegalViewController())
		self.present(kNavigationController, animated: true)
	}

	@objc private func footerTapped(_ gestureRecognizer: UITapGestureRecognizer) {
		guard
			let section = self.indexPath(for: .selectFile)?.section,
			gestureRecognizer.view === self.tableView.footerView(forSection: section)
		else { return }

		self.showPrivacyPolicy()
	}

	// MARK: - IBActions
	@IBAction func rightNavigationBarButtonPressed(sender: AnyObject) {
		guard let filePath = self.selectedFileURL, let service = self.selectedImportService, let behavior = self.selectedImportBehavior else { return }

		self.isImporting = true

		Task { [weak self] in
			let isAccessing = filePath.startAccessingSecurityScopedResource()
			defer {
				if isAccessing {
					filePath.stopAccessingSecurityScopedResource()
				}
			}

			guard let self = self else { return }

			do {
				let success = try await KService.importLibrary(service: service, behavior: behavior, filePath: filePath).response()
				self.isImporting = false
				self.presentAlertController(title: L10n.submitted, message: success.message) { [weak self] _ in
					self?.navigationController?.popViewController(animated: true)
				}
			} catch let error as APIError {
				self.isImporting = false
				self.presentAlertController(title: L10n.cantImportToLibraryTitle, message: error.message)
				print("----- Library import failed", error.message)
			} catch {
				self.isImporting = false
				print("----- Library import failed", error.localizedDescription)
			}
		}
	}
}

// MARK: - KTableViewDataSource
extension LibraryImportTableViewController {
	override func registerCells(for tableView: UITableView) -> [UITableViewCell.Type] {
		return super.registerCells(for: tableView) + [
			SettingsCell.self,
			MenuSettingsCell.self
		]
	}
}

// MARK: - UITableViewDataSource
extension LibraryImportTableViewController {
	override func numberOfSections(in tableView: UITableView) -> Int {
		return Section.allCases.count + self.headerSectionOffset
	}

	override func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int {
		guard
			let contentSection = self.contentSection(for: section),
			let section = Section(rawValue: contentSection)
		else { return 1 }
		return section.rows.count
	}

	override func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
		if let headerCell = self.settingsHeaderCell(for: tableView, at: indexPath) {
			return headerCell
		}

		guard let row = self.row(at: indexPath) else { return UITableViewCell() }

		switch row {
		case .service:
			guard let cell = tableView.dequeueReusableCell(withIdentifier: MenuSettingsCell.self, for: indexPath) else {
				fatalError("Cannot dequeue reusable cell with identifier \(MenuSettingsCell.reuseID)")
			}
			cell.configure(title: L10n.service, buttonTitle: self.selectedImportService?.stringValue ?? L10n.select)
			cell.menuActionButton.menu = self.menu(options: LibraryImport.Service.allCases, selectedOption: self.selectedImportService, title: { $0.stringValue }) { [weak self] service in
				self?.selectedImportService = service
			}
			return cell
		case .behavior:
			guard let cell = tableView.dequeueReusableCell(withIdentifier: MenuSettingsCell.self, for: indexPath) else {
				fatalError("Cannot dequeue reusable cell with identifier \(MenuSettingsCell.reuseID)")
			}
			cell.configure(title: L10n.behavior, buttonTitle: self.selectedImportBehavior?.stringValue ?? L10n.select)
			cell.menuActionButton.menu = self.menu(options: LibraryImport.Behavior.allCases, selectedOption: self.selectedImportBehavior, title: { $0.stringValue }) { [weak self] behavior in
				self?.selectedImportBehavior = behavior
			}
			return cell
		case .fileName:
			guard let cell = tableView.dequeueReusableCell(withIdentifier: SettingsCell.self, for: indexPath) else {
				fatalError("Cannot dequeue reusable cell with identifier \(SettingsCell.reuseID)")
			}
			cell.configure(title: self.selectedFileURL?.lastPathComponent ?? L10n.libraryImportFilePlaceholder)
			cell.primaryLabel?.theme_textColor = self.selectedFileURL == nil ? KThemePicker.subTextColor.rawValue : KThemePicker.textColor.rawValue
			cell.chevronImageView?.isHidden = true
			cell.selectionStyle = .none
			return cell
		case .selectFile:
			guard let cell = tableView.dequeueReusableCell(withIdentifier: SettingsCell.self, for: indexPath) else {
				fatalError("Cannot dequeue reusable cell with identifier \(SettingsCell.reuseID)")
			}
			cell.configure(title: L10n.selectFile)
			cell.isTitleTinted = true
			cell.chevronImageView?.isHidden = true
			return cell
		}
	}

	override func tableView(_ tableView: UITableView, titleForFooterInSection section: Int) -> String? {
		guard
			let contentSection = self.contentSection(for: section),
			let section = Section(rawValue: contentSection)
		else { return nil }

		switch section {
		case .options:
			return L10n.libraryImportBehaviorFooter
		case .file:
			return "\(L10n.libraryImportFileFooter)\n\n\(self.privacyPolicySentence)"
		}
	}
}

// MARK: - UITableViewDelegate
extension LibraryImportTableViewController {
	override func tableView(_ tableView: UITableView, didSelectRowAt indexPath: IndexPath) {
		tableView.deselectRow(at: indexPath, animated: true)

		guard self.row(at: indexPath) == .selectFile else { return }
		self.showDocumentPicker()
	}

	override func tableView(_ tableView: UITableView, willDisplayFooterView view: UIView, forSection section: Int) {
		super.tableView(tableView, willDisplayFooterView: view, forSection: section)

		guard
			let footerView = view as? UITableViewHeaderFooterView,
			let textLabel = footerView.textLabel,
			let text = textLabel.text,
			let contentSection = self.contentSection(for: section),
			Section(rawValue: contentSection) == .file
		else { return }

		let attributedText = NSMutableAttributedString(string: text, attributes: [
			.font: textLabel.font ?? UIFont.preferredFont(forTextStyle: .footnote),
			.foregroundColor: KThemePicker.subTextColor.colorValue
		])
		if let linkRange = text.range(of: L10n.privacyPolicy, options: .backwards) {
			attributedText.addAttribute(.foregroundColor, value: KThemePicker.tintColor.colorValue, range: NSRange(linkRange, in: text))
		}
		textLabel.attributedText = attributedText
		footerView.accessibilityTraits.insert(.link)

		if footerView.gestureRecognizers?.contains(where: { $0.name == Self.privacyPolicyGestureName }) != true {
			let tapGestureRecognizer = UITapGestureRecognizer(target: self, action: #selector(self.footerTapped(_:)))
			tapGestureRecognizer.name = Self.privacyPolicyGestureName
			footerView.addGestureRecognizer(tapGestureRecognizer)
		}
	}
}

// MARK: - UIDocumentPickerDelegate
extension LibraryImportTableViewController: UIDocumentPickerDelegate {
	func documentPicker(_ controller: UIDocumentPickerViewController, didPickDocumentsAt urls: [URL]) {
		guard let url = urls.first else { return }
		self.selectedFileURL = url
	}
}

// MARK: - Sections and Rows
private extension LibraryImportTableViewController {
	enum Section: Int, CaseIterable {
		case options = 0
		case file = 1

		var rows: [Row] {
			switch self {
			case .options:
				return [.service, .behavior]
			case .file:
				return [.fileName, .selectFile]
			}
		}
	}

	enum Row {
		case service
		case behavior
		case fileName
		case selectFile
	}
}
