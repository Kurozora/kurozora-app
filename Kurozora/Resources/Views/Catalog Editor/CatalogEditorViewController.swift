//
//  CatalogEditorViewController.swift
//  Kurozora
//
//  Created by Khoren Katklian on 16/12/2026.
//  Copyright © 2026 Kurozora. All rights reserved.
//

import KurozoraKit
import UIKit

/// The delegate of the catalog editor.
protocol CatalogEditorViewControllerDelegate: AnyObject {
	/// Tells the delegate the editor's sections loaded.
	///
	/// - Parameter viewController: The editor.
	func catalogEditorViewControllerDidLoadSections(_ viewController: CatalogEditorViewController)

	/// Tells the delegate a different section reached the top of the editor.
	///
	/// - Parameters:
	///    - viewController: The editor.
	///    - index: The index of the section.
	func catalogEditorViewController(_ viewController: CatalogEditorViewController, didScrollToSectionAt index: Int)

	/// Tells the delegate a tool screen opened over the editor or closed.
	///
	/// - Parameters:
	///    - viewController: The editor.
	///    - isShowingTool: Whether a tool screen covers the editor.
	func catalogEditorViewController(_ viewController: CatalogEditorViewController, isShowingTool: Bool)
}

/// The screen that suggests changes to an entry of the catalog, or a new entry.
class CatalogEditorViewController: SubSettingsViewController {
	// MARK: - Properties
	/// What the editor suggests changes to.
	let target: CatalogEditorTarget

	/// The object told about the editor's sections.
	weak var delegate: CatalogEditorViewControllerDelegate?

	/// The index of the section at the top of the editor.
	private var topSectionIndex = 0

	/// The editor's sections with the index of each one's first card.
	var editorSections: [(name: String, firstCardIndex: Int)] {
		return self.cards.indices.compactMap { index in
			let card = self.cards[index]
			guard index == 0 || self.cards[index - 1].sectionKey != card.sectionKey else { return nil }
			return (name: card.sectionName ?? card.name ?? "", firstCardIndex: index)
		}
	}

	/// Where the editor was when it started scrolling to a picked section.
	private var pickedSectionScrollStartY: CGFloat?

	/// The number of times the editor scrolled again to reach a picked section.
	private var pickedSectionScrollCorrections = 0

	/// The kind of the edited entry.
	var kind: ContributionEntryKind {
		return self.target.kind
	}

	/// The identifier of the edited entry when it exists.
	var entryID: String? {
		return self.target.entryID
	}

	/// The fields of the entry by key.
	var fields: [String: EditableField] = [:]

	/// The cards of the form in page order.
	var cards: [CatalogEditorCard] = []

	/// The value of each field when the form opened.
	var seenValues: [String: ContributionValue] = [:]

	/// The value of each field in the form.
	var values: [String: ContributionValue] = [:]

	/// The rows of each row list loaded so far.
	var loadedRows: [String: [ContributionValue]] = [:]

	/// The description of each loaded row.
	var loadedRowDescriptions: [String: [CatalogEditorRowDescription]] = [:]

	/// The rows added to each row list.
	var addedRows: [String: [ContributionValue]] = [:]

	/// The description of each added row.
	var addedRowDescriptions: [String: [CatalogEditorRowDescription]] = [:]

	/// The rows removed from each row list.
	var removedRows: [String: [ContributionValue]] = [:]

	/// The name of each picked entry by field and value.
	var entryNames: [String: [ContributionValue: String]] = [:]

	/// The page of each row list loaded last.
	var rowPages: [String: Int] = [:]

	/// The keys of the relation lists showing all their entries.
	var expandedRelationKeys: Set<String> = []

	/// The number of entries a relation list shows before it's expanded.
	let relationPreviewCount = 10

	/// The details of each image by field and identifier.
	var imageDetails: [String: [String: EditableImage]] = [:]

	/// The identifiers of the images removed from each image list.
	var removedImageUUIDs: [String: [String]] = [:]

	/// The identifiers of the images uploaded to each image list.
	var stagedImageUUIDs: [String: [String]] = [:]

	/// The changed details of each image by field and identifier.
	var editedImageProperties: [String: [String: [String: ContributionValue]]] = [:]

	/// The images uploading to each image list.
	var imageUploads: [String: [CatalogEditorImageUpload]] = [:]

	/// The local thumbnails of the uploaded images by identifier.
	var uploadedImageThumbnails: [String: UIImage] = [:]

	/// The tasks uploading images to each image list.
	var imageUploadTasks: [String: Task<Void, Never>] = [:]

	/// The key of the image list the photo picker adds to.
	var imagePickerKey: String?

	/// The number of images an image list can upload at a time.
	let imageUploadLimit = 5

	/// The languages added in the editor.
	var addedLocales: [String] = []

	/// The language picked for the translated fields.
	var selectedLocale: String?

	/// Whether the fields are loading.
	private(set) var isLoadingFields = true

	/// The keys of the changed fields in page order.
	var changedKeys: [String] {
		return self.cards.flatMap(\.fieldKeys).filter { key in
			switch self.fields[key]?.kind {
			case .rows:
				return !(self.addedRows[key] ?? []).isEmpty || !(self.removedRows[key] ?? []).isEmpty
			case .images:
				return !(self.stagedImageUUIDs[key] ?? []).isEmpty || !(self.removedImageUUIDs[key] ?? []).isEmpty || !(self.editedImageProperties[key] ?? [:]).isEmpty
			default:
				return self.values[key] != self.seenValues[key]
			}
		}
	}

	/// The keys of the fields the editor submits in page order.
	var submittedKeys: [String] {
		guard self.entryID == nil else { return self.changedKeys }

		return self.cards.flatMap(\.fieldKeys).filter { key in
			!(self.values[key]?.isEmpty ?? true)
		}
	}

	// MARK: - Views
	/// The button that reviews the changes.
	private var reviewBarButtonItem: UIBarButtonItem!

	// MARK: - Initializers
	/// Creates an editor for the given target.
	///
	/// - Parameters:
	///    - target: What the editor suggests changes to.
	///    - title: The title of the screen.
	init(target: CatalogEditorTarget, title: String) {
		self.target = target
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

		self.tableView.cellLayoutMarginsFollowReadableWidth = true
		self.tableView.keyboardDismissMode = .interactive
		self.tableView.estimatedSectionHeaderHeight = 0
		self.tableView.estimatedSectionFooterHeight = 0
		self.tableView.dragDelegate = self
		self.tableView.dropDelegate = self
		self.tableView.dragInteractionEnabled = true
		self._prefersActivityIndicatorHidden = false

		self.configureNavigationItems()

		Task { [weak self] in
			guard let self = self else { return }
			await self.loadFields()
		}
	}

	override func viewWillAppear(_ animated: Bool) {
		super.viewWillAppear(animated)
		self.delegate?.catalogEditorViewController(self, isShowingTool: false)
	}

	override func viewDidAppear(_ animated: Bool) {
		super.viewDidAppear(animated)
		self.navigationController?.presentationController?.delegate = self
	}

	override func viewWillDisappear(_ animated: Bool) {
		super.viewWillDisappear(animated)

		guard
			let navigationController = self.navigationController,
			navigationController.topViewController !== self,
			navigationController.viewControllers.contains(self)
		else { return }

		self.delegate?.catalogEditorViewController(self, isShowingTool: true)
	}

	// MARK: - Functions
	/// Configures the navigation items.
	private func configureNavigationItems() {
		self.navigationItem.leftBarButtonItem = UIBarButtonItem(systemItem: .cancel, primaryAction: UIAction { [weak self] _ in
			guard let self = self else { return }
			self.close()
		})

		self.reviewBarButtonItem = UIBarButtonItem(title: L10n.reviewChangesButton, primaryAction: UIAction { [weak self] _ in
			guard let self = self else { return }
			self.reviewChanges()
		})
		self.reviewBarButtonItem.style = .done

		switch self.target {
		case .entry(let kind, let entryID):
			let moreBarButtonItem = UIBarButtonItem(title: L10n.more, image: UIImage(systemName: "ellipsis.circle"), menu: kind.editorMenu(entryID: entryID, in: self))
			self.navigationItem.rightBarButtonItems = [self.reviewBarButtonItem, moreBarButtonItem]
		case .newEntry, .newSeason, .newEpisode:
			self.navigationItem.rightBarButtonItem = self.reviewBarButtonItem
		}

		self.updateReviewButtonState()
	}

	/// Loads the fields of the entry.
	func loadFields() async {
		let request = self.target.fieldsRequest()
		defer {
			self._prefersActivityIndicatorHidden = true
		}

		do {
			let fields = try await request.response().data
			self.apply(fields)
			self.isLoadingFields = false
			self.tableView.reloadData()
			self.updateReviewButtonState()
			self.delegate?.catalogEditorViewControllerDidLoadSections(self)
		} catch let error as APIError {
			self.presentAlertController(title: L10n.error, message: error.message)
		} catch {
			self.presentAlertController(title: L10n.error, message: error.localizedDescription)
		}
	}

	/// Stores the given fields and their values.
	///
	/// - Parameter fields: The fields of the entry.
	private func apply(_ fields: [EditableField]) {
		for field in fields {
			self.fields[field.field] = field

			switch field.kind {
			case .rows:
				self.loadedRows[field.field] = field.value.arrayValue ?? []
				self.loadedRowDescriptions[field.field] = (field.rows ?? []).map(CatalogEditorRowDescription.init)
				self.rowPages[field.field] = 1
			case .images:
				self.seenValues[field.field] = field.value
				self.values[field.field] = field.value
				self.imageDetails[field.field] = Dictionary((field.images ?? []).map { ($0.uuid, $0) }, uniquingKeysWith: { image, _ in image })
			default:
				self.seenValues[field.field] = field.value
				self.values[field.field] = field.value
			}

			for entry in field.entries ?? [] {
				self.entryNames[field.field, default: [:]][entry.value] = entry.name
			}
		}

		self.cards = CatalogEditorCard.cards(from: fields)
	}

	/// Loads the next page of a row list.
	///
	/// - Parameter key: The key of the row list.
	func loadMoreRows(of key: String) async {
		guard let entryID = self.entryID else { return }
		let page = (self.rowPages[key] ?? 1) + 1

		do {
			let field = try await KService.editableFields(of: self.kind, entryID: entryID).rows(of: key, page: page).response().data.first
			self.rowPages[key] = page
			self.loadedRows[key, default: []].append(contentsOf: field?.value.arrayValue ?? [])
			self.loadedRowDescriptions[key, default: []].append(contentsOf: (field?.rows ?? []).map(CatalogEditorRowDescription.init))
		} catch let error as APIError {
			self.presentAlertController(title: L10n.error, message: error.message)
		} catch {
			self.presentAlertController(title: L10n.error, message: error.localizedDescription)
		}
	}

	/// Sets the value of a field.
	///
	/// - Parameters:
	///    - value: The new value.
	///    - key: The key of the field.
	func setValue(_ value: ContributionValue, for key: String) {
		self.values[key] = value
		self.updateReviewButtonState()
	}

	/// Updates the review button's enabled state.
	func updateReviewButtonState() {
		let isUploading = self.imageUploads.values.contains { !$0.isEmpty }

		switch self.target {
		case .newSeason, .newEpisode:
			self.reviewBarButtonItem.isEnabled = !isUploading && !self.submittedKeys.isEmpty
		case .entry, .newEntry:
			self.reviewBarButtonItem.isEnabled = !isUploading && !self.changedKeys.isEmpty
		}

		self.isModalInPresentation = isUploading || !self.changedKeys.isEmpty
	}

	/// The rows a row list shows with the added ones first.
	///
	/// - Parameter key: The key of the row list.
	///
	/// - Returns: The value, description and whether each row was added.
	func shownRows(of key: String) -> [(value: ContributionValue, description: CatalogEditorRowDescription, isAdded: Bool)] {
		let removedRows = self.removedRows[key] ?? []
		let addedRows = zip(self.addedRows[key] ?? [], self.addedRowDescriptions[key] ?? []).map { (value: $0.0, description: $0.1, isAdded: true) }
		let loadedRows = zip(self.loadedRows[key] ?? [], self.loadedRowDescriptions[key] ?? [])
			.filter { !removedRows.contains($0.0) }
			.map { (value: $0.0, description: $0.1, isAdded: false) }
		return addedRows + loadedRows
	}

	/// The images an image list lists in order, with the removed ones in place and the uploaded ones last.
	///
	/// - Parameter key: The key of the image list.
	///
	/// - Returns: The identifiers of the images.
	func listedImageUUIDs(of key: String) -> [String] {
		let savedUUIDs = (self.seenValues[key]?.arrayValue ?? []).compactMap { $0.objectValue?["uuid"]?.stringValue }
		let orderedUUIDs = (self.values[key + "_order"]?.arrayValue ?? []).compactMap(\.stringValue).filter { savedUUIDs.contains($0) }
		let unorderedUUIDs = savedUUIDs.filter { !orderedUUIDs.contains($0) }
		return orderedUUIDs + unorderedUUIDs + (self.stagedImageUUIDs[key] ?? [])
	}

	/// The images an image list keeps in order, with the uploaded ones last.
	///
	/// - Parameter key: The key of the image list.
	///
	/// - Returns: The identifiers of the images.
	func shownImageUUIDs(of key: String) -> [String] {
		let removedUUIDs = self.removedImageUUIDs[key] ?? []
		return self.listedImageUUIDs(of: key).filter { !removedUUIDs.contains($0) }
	}

	/// The width of an image divided by its height.
	///
	/// - Parameters:
	///    - uuid: The identifier of the image.
	///    - key: The key of the image list.
	///
	/// - Returns: The aspect ratio of the image.
	func imageAspectRatio(of uuid: String, in key: String) -> CGFloat {
		if let image = self.imageDetails[key]?[uuid], let width = image.width, let height = image.height, width > 0, height > 0 {
			return CGFloat(width) / CGFloat(height)
		}

		switch key {
		case "media.banner":
			return 1920.0 / 1080.0
		case "media.logo":
			return 800.0 / 310.0
		default:
			return 1000.0 / 1426.0
		}
	}

	/// Scrolls the editor to a section.
	///
	/// - Parameter index: The index of the section.
	func scrollToSection(at index: Int) {
		self.topSectionIndex = index
		self.pickedSectionScrollCorrections = 0
		self.scrollToPickedSection()
	}

	/// Scrolls the editor to the top of the picked section.
	private func scrollToPickedSection() {
		guard let offsetY = self.contentOffsetY(ofSectionAt: self.topSectionIndex) else { return }

		let currentOffsetY = self.tableView.contentOffset.y
		self.pickedSectionScrollStartY = abs(offsetY - currentOffsetY) < 1.0 ? nil : currentOffsetY
		self.tableView.setContentOffset(CGPoint(x: 0, y: offsetY), animated: true)
	}

	/// The content offset that shows a section at the top of the editor.
	///
	/// - Parameter index: The index of the section.
	///
	/// - Returns: The vertical content offset.
	private func contentOffsetY(ofSectionAt index: Int) -> CGFloat? {
		guard let firstCardIndex = self.editorSections[safe: index]?.firstCardIndex else { return nil }

		let tableSection = firstCardIndex + self.headerSectionOffset
		guard tableSection < self.tableView.numberOfSections else { return nil }

		let sectionRect = self.tableView.rect(forSection: tableSection)
		let maxOffsetY = max(self.tableView.contentSize.height + self.tableView.adjustedContentInset.bottom - self.tableView.bounds.height, -self.tableView.adjustedContentInset.top)
		return min(sectionRect.minY - self.tableView.adjustedContentInset.top, maxOffsetY)
	}

	/// Tells the delegate when a different section reaches the top.
	private func updateTopSectionIndex() {
		let visibleTopY = self.tableView.contentOffset.y + self.tableView.adjustedContentInset.top

		guard
			self.pickedSectionScrollStartY == nil,
			let topIndexPath = self.tableView.indexPathsForVisibleRows?.first(where: { self.tableView.rectForRow(at: $0).maxY > visibleTopY }),
			let cardIndex = self.contentSection(for: topIndexPath.section),
			let sectionIndex = self.editorSections.lastIndex(where: { $0.firstCardIndex <= cardIndex }),
			sectionIndex != self.topSectionIndex
		else { return }

		self.topSectionIndex = sectionIndex
		self.delegate?.catalogEditorViewController(self, didScrollToSectionAt: sectionIndex)
	}

	/// The saved details of an image.
	///
	/// - Parameters:
	///    - uuid: The identifier of the image.
	///    - key: The key of the image list.
	///
	/// - Returns: The details of the image as loaded.
	func savedImageProperties(of uuid: String, in key: String) -> [String: ContributionValue]? {
		return (self.seenValues[key]?.arrayValue ?? [])
			.compactMap(\.objectValue)
			.first { $0["uuid"]?.stringValue == uuid }
	}

	/// Sets the changed details of an image.
	///
	/// - Parameters:
	///    - properties: The details of the image.
	///    - uuid: The identifier of the image.
	///    - key: The key of the image list.
	func setImageProperties(_ properties: [String: ContributionValue], of uuid: String, in key: String) {
		if properties == self.savedImageProperties(of: uuid, in: key) {
			self.editedImageProperties[key]?[uuid] = nil
		} else {
			self.editedImageProperties[key, default: [:]][uuid] = properties
		}

		self.updateReviewButtonState()
	}

	/// The identifiers of the kept images whose details changed.
	///
	/// - Parameter key: The key of the image list.
	///
	/// - Returns: The identifiers in display order.
	func editedImageUUIDs(of key: String) -> [String] {
		let editedUUIDs = Set((self.editedImageProperties[key] ?? [:]).keys)
		return self.shownImageUUIDs(of: key).filter { editedUUIDs.contains($0) }
	}

	/// The text that names an image by its size.
	///
	/// - Parameters:
	///    - uuid: The identifier of the image.
	///    - key: The key of the image list.
	///
	/// - Returns: The size of the image.
	func imageTitle(of uuid: String, in key: String) -> String {
		guard
			let image = self.imageDetails[key]?[uuid],
			let width = image.width,
			let height = image.height
		else { return L10n.catalogImage }

		return "\(width) × \(height)"
	}

	/// Moves an image of an image list before another one.
	///
	/// - Parameters:
	///    - uuid: The identifier of the moved image.
	///    - nextUUID: The identifier of the image that follows it.
	///    - key: The key of the image list.
	func moveImage(_ uuid: String, before nextUUID: String?, in key: String) {
		let orderKey = key + "_order"
		var order = (self.values[orderKey]?.arrayValue ?? []).compactMap(\.stringValue)
		order.removeAll { $0 == uuid }

		if let nextUUID, let index = order.firstIndex(of: nextUUID) {
			order.insert(uuid, at: index)
		} else {
			order.append(uuid)
		}

		self.setValue(.array(order.map { .string($0) }), for: orderKey)
	}

	/// The text that shows a value of a field.
	///
	/// - Parameters:
	///    - value: The value to show.
	///    - field: The field the value belongs to.
	///
	/// - Returns: The text of the value.
	func displayText(of value: ContributionValue?, for field: EditableField) -> String? {
		guard let value = value, !value.isEmpty else { return nil }

		switch field.kind {
		case .choice:
			return field.choices?.first { $0.value == value }?.name ?? value.stringValue
		case .switch:
			return value.boolValue == true ? L10n.switchIsOn : L10n.switchIsOff
		case .list:
			return value.arrayValue?.compactMap(\.stringValue).joined(separator: ", ")
		case .relations:
			return value.arrayValue?.compactMap { self.entryNames[field.field]?[$0] ?? $0.stringValue }.joined(separator: ", ")
		case .entry:
			return self.entryNames[field.field]?[value] ?? value.stringValue
		default:
			return value.stringValue
		}
	}

	/// The changes the form makes in page order.
	///
	/// - Returns: The changes.
	func changes() -> [CatalogEditorChange] {
		return self.submittedKeys.flatMap { key -> [CatalogEditorChange] in
			guard let field = self.fields[key] else { return [] }

			switch field.kind {
			case .rows:
				let removedDescriptions = (self.removedRows[key] ?? []).compactMap { removedRow in
					zip(self.loadedRows[key] ?? [], self.loadedRowDescriptions[key] ?? []).first { $0.0 == removedRow }?.1
				}
				let removals = removedDescriptions.map { CatalogEditorChange(title: L10n.removedFromList(field.name), summary: $0.text, waitsForReview: field.waitsForReview) }
				let additions = (self.addedRowDescriptions[key] ?? []).map { CatalogEditorChange(title: L10n.addedToList(field.name), summary: $0.text, waitsForReview: field.waitsForReview) }
				return removals + additions
			case .images:
				let removals = (self.removedImageUUIDs[key] ?? []).map { CatalogEditorChange(title: L10n.removedFromList(field.name), summary: self.imageTitle(of: $0, in: key), waitsForReview: field.waitsForReview) }
				let additions = (self.stagedImageUUIDs[key] ?? []).map { CatalogEditorChange(title: L10n.addedToList(field.name), summary: self.imageTitle(of: $0, in: key), waitsForReview: field.waitsForReview) }
				let edits = self.editedImageUUIDs(of: key).map { CatalogEditorChange(title: L10n.changedInList(field.name), summary: self.imageTitle(of: $0, in: key), waitsForReview: field.waitsForReview) }
				return removals + edits + additions
			case .imageOrder:
				return [CatalogEditorChange(title: field.name, summary: L10n.imagesReordered, waitsForReview: field.waitsForReview)]
			default:
				break
			}

			let oldText = self.displayText(of: self.seenValues[key], for: field) ?? L10n.noValue
			let newText = self.displayText(of: self.values[key], for: field) ?? L10n.noValue

			return [
				CatalogEditorChange(title: field.name, summary: self.entryID == nil ? newText : oldText + " → " + newText, waitsForReview: field.waitsForReview)
			]
		}
	}

	/// Opens the list of changes.
	private func reviewChanges() {
		self.view.endEditing(true)

		let reviewViewController = CatalogEditorReviewViewController(changes: self.changes())
		reviewViewController.delegate = self
		self.navigationController?.pushViewController(reviewViewController, animated: true)
	}

	/// Submits the changes.
	///
	/// - Parameters:
	///    - note: The author's note.
	///    - sourceURL: The link to the source of the changes.
	///
	/// - Returns: Whether the changes were submitted.
	func submit(note: String?, sourceURL: String?) async -> Bool {
		var values: [String: ContributionValue] = [:]
		var seenValues: [String: ContributionValue] = [:]

		for key in self.submittedKeys {
			switch self.fields[key]?.kind {
			case .rows:
				let addedRows = self.addedRows[key] ?? []
				let removedRows = self.removedRows[key] ?? []
				values[key] = addedRows.isEmpty ? .null : .array(addedRows)
				seenValues[key] = removedRows.isEmpty ? .null : .array(removedRows)
			case .images:
				let removedUUIDs = self.removedImageUUIDs[key] ?? []
				let removedImages = (self.seenValues[key]?.arrayValue ?? []).filter { image in
					removedUUIDs.contains(image.objectValue?["uuid"]?.stringValue ?? "")
				}
				let editedUUIDs = self.editedImageUUIDs(of: key)
				let editedImages = editedUUIDs.compactMap { uuid in
					self.editedImageProperties[key]?[uuid].map { ContributionValue.object($0) }
				}
				let savedEditedImages = editedUUIDs.compactMap { uuid in
					self.savedImageProperties(of: uuid, in: key).map { ContributionValue.object($0) }
				}
				let stagedImages = (self.stagedImageUUIDs[key] ?? []).map { ContributionValue.object(["uuid": .string($0)]) }
				let newImages = editedImages + stagedImages
				let seenImages = removedImages + savedEditedImages
				values[key] = newImages.isEmpty ? .null : .array(newImages)
				seenValues[key] = seenImages.isEmpty ? .null : .array(seenImages)
			default:
				values[key] = self.values[key] ?? .null
				seenValues[key] = self.seenValues[key] ?? .null
			}
		}

		let request = self.target.submitRequest(values: values, seenValues: seenValues)

		do {
			let contribution = try await request.note(note).sourceURL(sourceURL).response().data.first
			let message: String

			switch (self.entryID, contribution?.attributes.status) {
			case (nil, .applied):
				message = L10n.newEntryAdded
			case (nil, _):
				message = L10n.newEntrySentForReview
			case (_, .pending):
				message = L10n.changesSentForReview
			case (_, .partlyApplied):
				message = L10n.changesPartlySaved
			default:
				message = L10n.changesSaved
			}

			let presentingViewController = self.navigationController?.presentingViewController
			self.navigationController?.dismiss(animated: true) {
				presentingViewController?.presentAlertController(title: nil, message: message)
			}
			return true
		} catch let error as APIError {
			self.navigationController?.topViewController?.presentAlertController(title: L10n.error, message: error.message)
		} catch {
			self.navigationController?.topViewController?.presentAlertController(title: L10n.error, message: error.localizedDescription)
		}

		return false
	}

	/// Closes the editor.
	private func close() {
		guard !self.changedKeys.isEmpty || !self.imageUploadTasks.isEmpty else {
			self.dismiss(animated: true)
			return
		}

		self.confirmDiscard()
	}

	/// Asks whether to discard the changes.
	private func confirmDiscard() {
		let alertController = UIAlertController(title: L10n.discardChangesTitle, message: nil, preferredStyle: .alert)
		alertController.addAction(UIAlertAction(title: L10n.keepEditing, style: .cancel))
		alertController.addAction(UIAlertAction(title: L10n.discard, style: .destructive) { [weak self] _ in
			guard let self = self else { return }
			self.discardImageUploads()
			self.dismiss(animated: true)
		})
		self.present(alertController, animated: true)
	}
}

// MARK: - UIScrollViewDelegate
extension CatalogEditorViewController {
	override func scrollViewDidScroll(_ scrollView: UIScrollView) {
		super.scrollViewDidScroll(scrollView)
		self.updateTopSectionIndex()
	}

	override func scrollViewWillBeginDragging(_ scrollView: UIScrollView) {
		self.pickedSectionScrollStartY = nil
	}

	override func scrollViewDidEndScrollingAnimation(_ scrollView: UIScrollView) {
		guard let startY = self.pickedSectionScrollStartY else { return }

		// Keyboard navigation ends the scroll once before it moves.
		guard abs(scrollView.contentOffset.y - startY) >= 1.0 else { return }

		if self.pickedSectionScrollCorrections < 3, let offsetY = self.contentOffsetY(ofSectionAt: self.topSectionIndex), abs(offsetY - scrollView.contentOffset.y) >= 1.0 {
			self.pickedSectionScrollCorrections += 1
			self.scrollToPickedSection()
			return
		}

		self.pickedSectionScrollStartY = nil
	}
}

// MARK: - UIAdaptivePresentationControllerDelegate
extension CatalogEditorViewController: UIAdaptivePresentationControllerDelegate {
	func presentationControllerDidAttemptToDismiss(_ presentationController: UIPresentationController) {
		self.confirmDiscard()
	}
}

// MARK: - CatalogEditorReviewViewControllerDelegate
extension CatalogEditorViewController: CatalogEditorReviewViewControllerDelegate {
	func catalogEditorReviewViewController(_ viewController: CatalogEditorReviewViewController, didSubmitWithNote note: String?, sourceURL: String?) async -> Bool {
		return await self.submit(note: note, sourceURL: sourceURL)
	}
}
