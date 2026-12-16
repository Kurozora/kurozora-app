//
//  CatalogEditorReviewViewController.swift
//  Kurozora
//
//  Created by Khoren Katklian on 16/12/2026.
//  Copyright © 2026 Kurozora. All rights reserved.
//

import UIKit

/// The delegate of a catalog editor review.
protocol CatalogEditorReviewViewControllerDelegate: AnyObject {
	/// Asks the delegate to submit the changes.
	///
	/// - Parameters:
	///    - viewController: The review.
	///    - note: The author's note.
	///    - sourceURL: The link to the source of the changes.
	///
	/// - Returns: Whether the changes were submitted.
	func catalogEditorReviewViewController(_ viewController: CatalogEditorReviewViewController, didSubmitWithNote note: String?, sourceURL: String?) async -> Bool
}

/// The screen that lists the changes before submitting them.
class CatalogEditorReviewViewController: SubSettingsViewController {
	// MARK: - Properties
	/// The changes to submit.
	let changes: [CatalogEditorChange]

	/// The object that submits the changes.
	weak var delegate: CatalogEditorReviewViewControllerDelegate?

	/// The author's note.
	private var note = ""

	/// The link to the source of the changes.
	private var sourceURL = ""

	/// Whether the changes are being submitted.
	private var isSubmitting = false {
		didSet {
			self.navigationItem.rightBarButtonItem = self.isSubmitting ? self.activityIndicatorBarButtonItem : self.submitBarButtonItem
		}
	}

	// MARK: - Views
	/// The button that submits the changes.
	private var submitBarButtonItem: UIBarButtonItem!

	/// The activity indicator shown while the changes are being submitted.
	private var activityIndicatorBarButtonItem: UIBarButtonItem!

	// MARK: - Initializers
	/// Creates a review of the given changes.
	///
	/// - Parameter changes: The changes to submit.
	init(changes: [CatalogEditorChange]) {
		self.changes = changes
		super.init(style: .insetGrouped)
		self.title = L10n.reviewChanges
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

		self.submitBarButtonItem = UIBarButtonItem(title: L10n.submitChanges, primaryAction: UIAction { [weak self] _ in
			guard let self = self else { return }
			Task {
				await self.submit()
			}
		})
		self.submitBarButtonItem.style = .done

		let activityIndicatorView = UIActivityIndicatorView(style: .medium)
		activityIndicatorView.startAnimating()
		self.activityIndicatorBarButtonItem = UIBarButtonItem(customView: activityIndicatorView)

		self.navigationItem.rightBarButtonItem = self.submitBarButtonItem
	}

	// MARK: - Functions
	/// Submits the changes.
	private func submit() async {
		self.view.endEditing(true)
		self.isSubmitting = true

		let note = self.note.trimmingCharacters(in: .whitespacesAndNewlines)
		let sourceURL = self.sourceURL.trimmingCharacters(in: .whitespacesAndNewlines)
		let isSubmitted = await self.delegate?.catalogEditorReviewViewController(self, didSubmitWithNote: note.isEmpty ? nil : note, sourceURL: sourceURL.isEmpty ? nil : sourceURL) ?? false

		if !isSubmitted {
			self.isSubmitting = false
		}
	}
}

// MARK: - KTableViewDataSource
extension CatalogEditorReviewViewController {
	override func registerCells(for tableView: UITableView) -> [UITableViewCell.Type] {
		return super.registerCells(for: tableView) + [
			CatalogEditorFieldCell.self,
			CatalogEditorTextFieldCell.self,
			CatalogEditorTextViewCell.self
		]
	}
}

// MARK: - UITableViewDataSource
extension CatalogEditorReviewViewController {
	override func numberOfSections(in tableView: UITableView) -> Int {
		return Section.allCases.count + self.headerSectionOffset
	}

	override func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int {
		switch self.contentSection(for: section).flatMap(Section.init(rawValue:)) {
		case .changes:
			return self.changes.count
		case .note, .source:
			return 1
		case .none:
			return 0
		}
	}

	override func tableView(_ tableView: UITableView, titleForFooterInSection section: Int) -> String? {
		switch self.contentSection(for: section).flatMap(Section.init(rawValue:)) {
		case .source:
			return self.changes.contains(where: \.waitsForReview) ? L10n.contributionSourceFooter : nil
		default:
			return nil
		}
	}

	override func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
		switch self.contentSection(for: indexPath.section).flatMap(Section.init(rawValue:)) {
		case .changes:
			guard let change = self.changes[safe: indexPath.row] else { return UITableViewCell() }
			let cell = tableView.dequeueReusableCell(withIdentifier: CatalogEditorFieldCell.self, for: indexPath)
			cell?.configure(title: change.title, help: change.summary)
			cell?.showDetail(change.waitsForReview ? L10n.needsReview : nil)
			return cell ?? UITableViewCell()
		case .note:
			let cell = tableView.dequeueReusableCell(withIdentifier: CatalogEditorTextViewCell.self, for: indexPath)
			cell?.delegate = self
			cell?.configure(title: L10n.contributionNote, help: nil, text: self.note, placeholder: L10n.contributionNotePlaceholder)
			return cell ?? UITableViewCell()
		case .source:
			let cell = tableView.dequeueReusableCell(withIdentifier: CatalogEditorTextFieldCell.self, for: indexPath)
			cell?.delegate = self
			cell?.configure(title: L10n.contributionSource, help: nil, text: self.sourceURL, placeholder: L10n.contributionSource, keyboardType: .URL)
			return cell ?? UITableViewCell()
		case .none:
			return UITableViewCell()
		}
	}
}

// MARK: - CatalogEditorTextViewCellDelegate
extension CatalogEditorReviewViewController: CatalogEditorTextViewCellDelegate {
	func catalogEditorTextViewCell(_ cell: CatalogEditorTextViewCell, didChangeText text: String) {
		self.note = text
		self.tableView.performBatchUpdates(nil)
	}
}

// MARK: - CatalogEditorTextFieldCellDelegate
extension CatalogEditorReviewViewController: CatalogEditorTextFieldCellDelegate {
	func catalogEditorTextFieldCell(_ cell: CatalogEditorTextFieldCell, didChangeText text: String) {
		self.sourceURL = text
	}

	func catalogEditorTextFieldCellDidChangeHeight(_ cell: CatalogEditorTextFieldCell) {
		self.tableView.performBatchUpdates(nil)
	}

	func catalogEditorTextFieldCellDidReturn(_ cell: CatalogEditorTextFieldCell) {
		cell.textView.resignFirstResponder()
	}
}

// MARK: - Section
private extension CatalogEditorReviewViewController {
	enum Section: Int, CaseIterable {
		/// The section with the changes.
		case changes = 0

		/// The section with the note.
		case note

		/// The section with the source.
		case source
	}
}
