//
//  ContributionsViewController.swift
//  Kurozora
//
//  Created by Khoren Katklian on 16/12/2026.
//  Copyright © 2026 Kurozora. All rights reserved.
//

import KurozoraKit
import UIKit

/// The screen that groups the contribution and staff screens.
class ContributionsViewController: SubSettingsViewController {
	// MARK: - Properties
	/// Whether the signed in user can open more than their own contributions.
	static var hasMoreThanYourContributions: Bool {
		return Section.available.flatMap(\.rows).count > 1
	}

	/// The sections the signed in user can open.
	private let sections = Section.available

	// MARK: - Initializers
	/// Creates the screen that groups the contribution and staff screens.
	init() {
		super.init(style: .insetGrouped)
		self.title = L10n.contributions
		self.headerImage = .Icons.checkmarkSeal
		self.headerTitle = L10n.contributions
		self.headerDescription = L10n.contributionsHeaderDescription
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
	/// The row at the given index path.
	///
	/// - Parameter indexPath: The index path of the row.
	///
	/// - Returns: The row.
	private func row(at indexPath: IndexPath) -> Row? {
		guard let contentSection = self.contentSection(for: indexPath.section) else { return nil }
		return self.sections[safe: contentSection]?.rows[safe: indexPath.row]
	}
}

// MARK: - KTableViewDataSource
extension ContributionsViewController {
	override func registerCells(for tableView: UITableView) -> [UITableViewCell.Type] {
		return super.registerCells(for: tableView) + [
			SettingsCell.self
		]
	}
}

// MARK: - UITableViewDataSource
extension ContributionsViewController {
	override func numberOfSections(in tableView: UITableView) -> Int {
		return self.sections.count + self.headerSectionOffset
	}

	override func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int {
		guard let contentSection = self.contentSection(for: section) else { return 1 }
		return self.sections[safe: contentSection]?.rows.count ?? 0
	}

	override func tableView(_ tableView: UITableView, titleForHeaderInSection section: Int) -> String? {
		guard let contentSection = self.contentSection(for: section) else { return nil }
		return self.sections[safe: contentSection]?.title
	}

	override func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
		if let headerCell = self.settingsHeaderCell(for: tableView, at: indexPath) {
			return headerCell
		}

		let cell = tableView.dequeueReusableCell(withIdentifier: SettingsCell.self, for: indexPath)
		cell?.configure(title: self.row(at: indexPath)?.title)
		return cell ?? UITableViewCell()
	}
}

// MARK: - UITableViewDelegate
extension ContributionsViewController {
	override func tableView(_ tableView: UITableView, didSelectRowAt indexPath: IndexPath) {
		tableView.deselectRow(at: indexPath, animated: true)

		guard let row = self.row(at: indexPath) else { return }
		self.show(row.makeViewController(), sender: nil)
	}
}

// MARK: - Sections and Rows
private extension ContributionsViewController {
	/// The sections of the screen.
	enum Section: CaseIterable {
		/// The user's contributions and the review of other people's changes.
		case contributions

		/// The staff screens.
		case staff

		/// The sections with rows the signed in user can open.
		static var available: [Section] {
			return Self.allCases.filter { !$0.rows.isEmpty }
		}

		/// The title of the section.
		var title: String? {
			switch self {
			case .contributions:
				return nil
			case .staff:
				return L10n.staff
			}
		}

		/// The rows the signed in user can open.
		var rows: [Row] {
			let attributes = User.current?.attributes

			switch self {
			case .contributions:
				guard attributes?.canContribute == true else { return [] }
				let isCommunityReviewer = attributes?.canReviewContributions == true && attributes?.canEditCatalog != true
				return isCommunityReviewer ? [.yourContributions, .communityReview] : [.yourContributions]
			case .staff:
				guard attributes?.canEditCatalog == true else { return [] }
				return attributes?.canAdminister == true ? [.reviewQueue, .importerSuggestions, .deletedEntries] : [.reviewQueue, .importerSuggestions]
			}
		}
	}

	/// The rows of the screen.
	enum Row {
		/// The user's contributions.
		case yourContributions

		/// The review of other people's changes.
		case communityReview

		/// The staff review queue.
		case reviewQueue

		/// The importer suggestions.
		case importerSuggestions

		/// The deleted entries.
		case deletedEntries

		/// The title of the row.
		var title: String {
			switch self {
			case .yourContributions:
				return L10n.yourContributions
			case .communityReview:
				return L10n.communityReviewTitle
			case .reviewQueue:
				return L10n.reviewQueue
			case .importerSuggestions:
				return L10n.importerSuggestions
			case .deletedEntries:
				return L10n.deletedEntries
			}
		}

		/// Creates the screen the row opens.
		///
		/// - Returns: The screen.
		func makeViewController() -> UIViewController {
			switch self {
			case .yourContributions:
				return YourContributionsViewController()
			case .communityReview:
				return CommunityReviewViewController()
			case .reviewQueue:
				return StaffContributionsViewController(list: .reviewQueue)
			case .importerSuggestions:
				return ImporterSuggestionsViewController()
			case .deletedEntries:
				return StaffContributionsViewController(list: .deletedEntries)
			}
		}
	}
}
