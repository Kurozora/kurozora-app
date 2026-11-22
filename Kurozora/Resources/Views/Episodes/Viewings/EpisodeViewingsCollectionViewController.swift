//
//  EpisodeViewingsCollectionViewController.swift
//  Kurozora
//
//  Created by Khoren Katklian on 22/11/2026.
//  Copyright © 2026 Kurozora. All rights reserved.
//

import KurozoraKit
import UIKit

/// A list of the authenticated user's viewings of an episode.
class EpisodeViewingsCollectionViewController: KCollectionViewController {
	// MARK: - Properties
	/// The episode whose viewings are listed.
	var episode: Episode?

	/// The episode's viewings in display order.
	var viewings: [EpisodeViewing] = []

	/// The identifier of the episode's first viewing.
	var firstViewingID: KurozoraItemID?

	/// Whether the viewings have been fetched.
	private var hasFetchedViewings = false

	var dataSource: UICollectionViewDiffableDataSource<SectionLayoutKind, KurozoraItemID>!
	var snapshot: NSDiffableDataSourceSnapshot<SectionLayoutKind, KurozoraItemID>!

	private var _prefersActivityIndicatorHidden = false {
		didSet {
			self.setNeedsActivityIndicatorAppearanceUpdate()
		}
	}

	override var prefersActivityIndicatorHidden: Bool {
		return self._prefersActivityIndicatorHidden
	}

	// MARK: - View
	override func viewDidLoad() {
		super.viewDidLoad()

		self.title = L10n.viewingHistory
		self.configureNavigationItems()
		self.configureToolbar()
		self.configureSheetPresentation()
		self.configureDataSource()

		Task { [weak self] in
			await self?.fetchViewings()
		}
	}

	override func viewWillAppear(_ animated: Bool) {
		super.viewWillAppear(animated)

		self.navigationController?.setToolbarHidden(false, animated: animated)
	}

	// MARK: - Functions
	private func configureNavigationItems() {
		self.navigationController?.navigationBar.prefersLargeTitles = false

		if let episode = self.episode {
			if #available(iOS 26.0, *) {
				self.navigationItem.subtitle = episode.viewingSubtitle
			} else {
				self.navigationItem.prompt = episode.viewingSubtitle
			}
		}

		self.navigationItem.rightBarButtonItem = UIBarButtonItem(barButtonSystemItem: .done, target: self, action: #selector(self.doneTapped))
	}

	private func configureToolbar() {
		let addPastViewingBarButtonItem = UIBarButtonItem(title: L10n.addPastViewing, primaryAction: UIAction { [weak self] _ in
			guard let self = self, let episode = self.episode else { return }

			episode.presentViewingEditor(on: self) { [weak self] viewings in
				self?.apply(viewings)
			}
		})

		self.toolbarItems = [
			UIBarButtonItem(barButtonSystemItem: .flexibleSpace, target: nil, action: nil),
			addPastViewingBarButtonItem,
			UIBarButtonItem(barButtonSystemItem: .flexibleSpace, target: nil, action: nil)
		]
	}

	private func configureSheetPresentation() {
		self.sheetPresentationController?.detents = [.medium(), .large()]
		self.sheetPresentationController?.prefersGrabberVisible = true
	}

	override func configureEmptyDataView() {
		self.emptyBackgroundView.configureImageView(image: UIImage(systemName: "list.bullet.rectangle") ?? UIImage())
		self.emptyBackgroundView.configureLabels(title: L10n.noViewings, detail: nil)

		self.collectionView.backgroundView?.alpha = 0
	}

	/// Fades the empty data view in or out according to the number of viewings.
	func toggleEmptyDataView() {
		if self.hasFetchedViewings, self.viewings.isEmpty {
			self.collectionView.backgroundView?.animateFadeIn()
		} else {
			self.collectionView.backgroundView?.animateFadeOut()
		}
	}

	/// Fetches the episode's viewings.
	func fetchViewings() async {
		guard let episode = self.episode else { return }

		do {
			let viewings = try await episode.fetchViewings()
			self.apply(viewings)
		} catch {
			print(error.localizedDescription)
		}

		self._prefersActivityIndicatorHidden = true
	}

	/// Shows the given viewings of the episode.
	///
	/// - Parameter viewings: The viewings of the episode, newest first.
	func apply(_ viewings: [EpisodeViewing]) {
		let datedViewings = viewings.filter { $0.attributes.datePrecision != .unknown }
		let undatedViewings = viewings.filter { $0.attributes.datePrecision == .unknown }

		self.viewings = datedViewings + undatedViewings
		self.firstViewingID = undatedViewings.isEmpty && viewings.count > 1 ? Self.earliestViewing(in: datedViewings)?.id : nil
		self.hasFetchedViewings = true
		self.updateDataSource()
	}

	/// Returns the viewing watched first.
	///
	/// - Parameter viewings: The dated viewings, newest first.
	///
	/// - Returns: The viewing watched first.
	private static func earliestViewing(in viewings: [EpisodeViewing]) -> EpisodeViewing? {
		var earliestViewing: EpisodeViewing?

		for viewing in viewings {
			guard let watchedAt = viewing.attributes.watchedAt else { continue }

			if let earliestWatchedAt = earliestViewing?.attributes.watchedAt, earliestWatchedAt <= watchedAt {
				continue
			}

			earliestViewing = viewing
		}

		return earliestViewing
	}

	/// Returns the order and source of the given viewing as shown to the user.
	///
	/// - Parameter viewing: The viewing to describe.
	///
	/// - Returns: The order and source of the viewing.
	func detailsString(for viewing: EpisodeViewing) -> String? {
		var details: [String] = []

		if let firstViewingID = self.firstViewingID {
			details.append(firstViewingID == viewing.id ? L10n.viewingFirstWatch : L10n.viewingRewatch)
		}

		if let sourceString = viewing.sourceString {
			details.append(sourceString)
		}

		return details.isEmpty ? nil : details.joined(separator: " · ")
	}

	/// Shows the editor changing the date of the given viewing.
	///
	/// - Parameter viewing: The viewing to change.
	private func editViewing(_ viewing: EpisodeViewing) {
		guard let episode = self.episode else { return }

		let episodeViewingEditorCollectionViewController = episode.makeViewingEditor(viewing: viewing) { [weak self] viewings in
			self?.apply(viewings)
		}

		self.sheetPresentationController?.animateChanges {
			self.sheetPresentationController?.selectedDetentIdentifier = .large
		}
		self.show(episodeViewingEditorCollectionViewController, sender: nil)
	}

	/// Removes the given viewing.
	///
	/// - Parameter viewing: The viewing to remove.
	///
	/// - Returns: Whether the viewing was removed.
	@discardableResult
	private func removeViewing(_ viewing: EpisodeViewing) async -> Bool {
		guard let episode = self.episode else { return false }

		do {
			let viewings = try await episode.removeViewing(viewing)
			self.apply(viewings)
			return true
		} catch let error as APIError {
			self.presentAlertController(title: L10n.error, message: error.message)
		} catch {
			self.presentAlertController(title: L10n.error, message: error.localizedDescription)
		}

		return false
	}

	/// Returns the swipe actions of the viewing at the given index path.
	///
	/// - Parameter indexPath: The index path of the viewing.
	///
	/// - Returns: The swipe actions of the viewing.
	func trailingSwipeActionsConfiguration(at indexPath: IndexPath) -> UISwipeActionsConfiguration? {
		guard let viewing = self.viewings[safe: indexPath.item] else { return nil }

		let removeAction = UIContextualAction(style: .destructive, title: L10n.remove) { [weak self] _, _, completionHandler in
			Task { [weak self] in
				let isRemoved = await self?.removeViewing(viewing) ?? false
				completionHandler(isRemoved)
			}
		}
		removeAction.backgroundColor = .kLightRed
		removeAction.image = UIImage(systemName: "trash")

		let swipeActionsConfiguration = UISwipeActionsConfiguration(actions: [removeAction])
		swipeActionsConfiguration.performsFirstActionWithFullSwipe = true
		return swipeActionsConfiguration
	}

	// MARK: - Actions
	@objc private func doneTapped() {
		self.dismiss(animated: true)
	}
}

// MARK: - SectionLayoutKind
extension EpisodeViewingsCollectionViewController {
	/// The set of available sections.
	enum SectionLayoutKind: Int, CaseIterable {
		/// The viewings of the episode.
		case main = 0
	}
}

// MARK: - UICollectionViewDelegate
extension EpisodeViewingsCollectionViewController {
	override func collectionView(_ collectionView: UICollectionView, didSelectItemAt indexPath: IndexPath) {
		collectionView.deselectItem(at: indexPath, animated: true)

		guard let viewing = self.viewings[safe: indexPath.item] else { return }
		self.editViewing(viewing)
	}

	override func collectionView(_ collectionView: UICollectionView, contextMenuConfigurationForItemAt indexPath: IndexPath, point: CGPoint) -> UIContextMenuConfiguration? {
		guard let viewing = self.viewings[safe: indexPath.item] else { return nil }

		return UIContextMenuConfiguration(identifier: nil, previewProvider: nil) { [weak self] _ in
			let editAction = UIAction(title: L10n.editViewing, image: UIImage(systemName: "pencil")) { _ in
				self?.editViewing(viewing)
			}
			let removeAction = UIAction(title: L10n.removeViewing, image: UIImage(systemName: "trash"), attributes: .destructive) { _ in
				Task { [weak self] in
					await self?.removeViewing(viewing)
				}
			}

			return UIMenu(title: "", children: [editAction, removeAction])
		}
	}
}
