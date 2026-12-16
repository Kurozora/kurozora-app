//
//  CatalogEditorImageDetailsViewController.swift
//  Kurozora
//
//  Created by Khoren Katklian on 16/12/2026.
//  Copyright © 2026 Kurozora. All rights reserved.
//

import KurozoraKit
import UIKit

/// The delegate of the screen that changes an image's details.
protocol CatalogEditorImageDetailsViewControllerDelegate: AnyObject {
	/// Tells the delegate the image's details were saved.
	///
	/// - Parameters:
	///    - viewController: The screen that saved the details.
	///    - properties: The details of the image.
	func catalogEditorImageDetailsViewController(_ viewController: CatalogEditorImageDetailsViewController, didSave properties: [String: ContributionValue])
}

/// The screen where contributors change the colors and size recorded for an image.
class CatalogEditorImageDetailsViewController: SubSettingsViewController {
	// MARK: - Properties
	/// The key of the image list.
	let fieldKey: String

	/// The image.
	let image: EditableImage

	/// The details the image starts with.
	private let initialProperties: [String: ContributionValue]

	/// The details being edited.
	private var properties: [String: ContributionValue]

	/// The object told when the details are saved.
	weak var delegate: CatalogEditorImageDetailsViewControllerDelegate?

	/// The keys of the colors in display order.
	private let colorKeys = ["background_color", "text_color_1", "text_color_2", "text_color_3", "text_color_4"]

	/// The keys of the dimensions in display order.
	private let dimensionKeys = ["width", "height"]

	/// The example width and height of an image in the list.
	private var dimensionExamples: (width: Int, height: Int) {
		switch self.fieldKey {
		case "media.banner":
			return (width: 1920, height: 1080)
		case "media.logo":
			return (width: 800, height: 310)
		default:
			return (width: 1000, height: 1426)
		}
	}

	// MARK: - Views
	/// The button that saves the details.
	private var saveBarButtonItem: UIBarButtonItem!

	// MARK: - Initializers
	/// Creates the screen for the given image.
	///
	/// - Parameters:
	///    - fieldKey: The key of the image list.
	///    - image: The image.
	///    - properties: The details the image starts with.
	init(fieldKey: String, image: EditableImage, properties: [String: ContributionValue]) {
		self.fieldKey = fieldKey
		self.image = image
		self.initialProperties = properties
		self.properties = properties
		super.init(style: .insetGrouped)
		self.title = L10n.imageDetails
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

		self.saveBarButtonItem = UIBarButtonItem(title: L10n.saveRow, primaryAction: UIAction { [weak self] _ in
			guard let self = self else { return }
			self.view.endEditing(true)
			self.delegate?.catalogEditorImageDetailsViewController(self, didSave: self.properties)
			self.navigationController?.popViewController(animated: true)
		})
		self.saveBarButtonItem.style = .done
		self.navigationItem.rightBarButtonItem = self.saveBarButtonItem
		self.updateSaveButtonState()
	}

	// MARK: - Functions
	/// Updates the save button's enabled state.
	private func updateSaveButtonState() {
		self.saveBarButtonItem.isEnabled = self.properties != self.initialProperties
	}

	/// The title of a color row.
	///
	/// - Parameter key: The key of the color.
	///
	/// - Returns: The title.
	private func colorTitle(of key: String) -> String {
		guard let index = self.colorKeys.firstIndex(of: key), index > 0 else { return L10n.imageBackgroundColor }
		return L10n.imageTextColor(index)
	}

	/// The rows of the file section.
	///
	/// - Returns: The title and value of each row.
	private func fileRows() -> [(title: String, value: String)] {
		var rows: [(title: String, value: String)] = []

		if let size = self.image.size {
			rows.append((title: L10n.imageFileSize, value: ByteCountFormatter.string(fromByteCount: Int64(size), countStyle: .file)))
		}

		if let mimeType = self.image.mimeType, let fileType = mimeType.split(separator: "/").last {
			rows.append((title: L10n.imageFileType, value: fileType.uppercased()))
		}

		return rows
	}
}

// MARK: - KTableViewDataSource
extension CatalogEditorImageDetailsViewController {
	override func registerCells(for tableView: UITableView) -> [UITableViewCell.Type] {
		return super.registerCells(for: tableView) + [
			CatalogEditorImageCell.self,
			CatalogEditorFieldCell.self,
			CatalogEditorTextFieldCell.self
		]
	}
}

// MARK: - UITableViewDataSource
extension CatalogEditorImageDetailsViewController {
	override func numberOfSections(in tableView: UITableView) -> Int {
		return Section.allCases.count + self.headerSectionOffset
	}

	override func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int {
		switch self.contentSection(for: section).flatMap(Section.init(rawValue:)) {
		case .file:
			return 1 + self.fileRows().count
		case .colors:
			return self.colorKeys.count
		case .dimensions:
			return self.dimensionKeys.count
		case .none:
			return 0
		}
	}

	override func tableView(_ tableView: UITableView, titleForHeaderInSection section: Int) -> String? {
		switch self.contentSection(for: section).flatMap(Section.init(rawValue:)) {
		case .colors:
			return L10n.imageColors
		case .dimensions:
			return L10n.imageDimensions
		default:
			return nil
		}
	}

	override func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
		switch self.contentSection(for: indexPath.section).flatMap(Section.init(rawValue:)) {
		case .file:
			guard let fileRow = self.fileRows()[safe: indexPath.row - 1] else {
				let cell = tableView.dequeueReusableCell(withIdentifier: CatalogEditorImageCell.self, for: indexPath)
				var title = L10n.catalogImage
				var aspectRatio = CGFloat(self.dimensionExamples.width) / CGFloat(self.dimensionExamples.height)

				if let width = self.image.width, let height = self.image.height, width > 0, height > 0 {
					title = "\(width) × \(height)"
					aspectRatio = CGFloat(width) / CGFloat(height)
				}

				cell?.configure(imageURL: self.image.thumbnailURL ?? self.image.url, aspectRatio: aspectRatio, title: title, detail: nil)
				cell?.selectionStyle = .none
				return cell ?? UITableViewCell()
			}

			let cell = tableView.dequeueReusableCell(withIdentifier: CatalogEditorFieldCell.self, for: indexPath)
			cell?.configure(title: fileRow.title, help: nil)
			cell?.showDetail(fileRow.value)
			return cell ?? UITableViewCell()
		case .colors:
			let cell = tableView.dequeueReusableCell(withIdentifier: CatalogEditorFieldCell.self, for: indexPath)
			let key = self.colorKeys[indexPath.row]
			let hexString = self.properties[key]?.stringValue
			cell?.delegate = self
			cell?.configure(title: self.colorTitle(of: key), help: nil)
			cell?.showDetail(hexString ?? L10n.noValue)
			cell?.showColorWell(color: hexString.flatMap { UIColor(hexString: $0) }, title: self.colorTitle(of: key))
			return cell ?? UITableViewCell()
		case .dimensions:
			let cell = tableView.dequeueReusableCell(withIdentifier: CatalogEditorTextFieldCell.self, for: indexPath)
			let key = self.dimensionKeys[indexPath.row]
			let value = self.properties[key]?.intValue.map(String.init) ?? self.properties[key]?.stringValue ?? ""
			let example = indexPath.row == 0 ? self.dimensionExamples.width : self.dimensionExamples.height
			cell?.delegate = self
			cell?.configure(title: indexPath.row == 0 ? L10n.imageWidth : L10n.imageHeight, help: nil, text: value, placeholder: String(example), keyboardType: .numberPad)
			return cell ?? UITableViewCell()
		case .none:
			return UITableViewCell()
		}
	}
}

// MARK: - UITableViewDelegate
extension CatalogEditorImageDetailsViewController {
	override func tableView(_ tableView: UITableView, shouldHighlightRowAt indexPath: IndexPath) -> Bool {
		return false
	}
}

// MARK: - CatalogEditorFieldCellDelegate
extension CatalogEditorImageDetailsViewController: CatalogEditorFieldCellDelegate {
	func catalogEditorFieldCell(_ cell: CatalogEditorFieldCell, didPickColor color: UIColor?) {
		guard
			let indexPath = self.tableView.indexPath(for: cell),
			let key = self.colorKeys[safe: indexPath.row]
		else { return }

		self.properties[key] = color.map { .string($0.hexString) } ?? .null
		cell.showDetail(self.properties[key]?.stringValue ?? L10n.noValue)
		self.updateSaveButtonState()
	}
}

// MARK: - CatalogEditorTextFieldCellDelegate
extension CatalogEditorImageDetailsViewController: CatalogEditorTextFieldCellDelegate {
	func catalogEditorTextFieldCell(_ cell: CatalogEditorTextFieldCell, didChangeText text: String) {
		guard
			let indexPath = self.tableView.indexPath(for: cell),
			let key = self.dimensionKeys[safe: indexPath.row]
		else { return }

		let text = text.trimmingCharacters(in: .whitespacesAndNewlines)
		self.properties[key] = text.isEmpty ? .null : Int(text).map { .int($0) } ?? .string(text)
		self.updateSaveButtonState()
	}

	func catalogEditorTextFieldCellDidChangeHeight(_ cell: CatalogEditorTextFieldCell) {
		self.tableView.performBatchUpdates(nil)
	}

	func catalogEditorTextFieldCellDidReturn(_ cell: CatalogEditorTextFieldCell) {
		cell.textView.resignFirstResponder()
	}
}

// MARK: - Section
private extension CatalogEditorImageDetailsViewController {
	enum Section: Int, CaseIterable {
		/// The image and its file.
		case file = 0

		/// The colors.
		case colors

		/// The width and height.
		case dimensions
	}
}
