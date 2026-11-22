//
//  EpisodeViewingEditorCollectionViewController.swift
//  Kurozora
//
//  Created by Khoren Katklian on 22/11/2026.
//  Copyright © 2026 Kurozora. All rights reserved.
//

import KurozoraKit
import UIKit

/// A form adding past viewings of an episode or changing the date of a viewing.
class EpisodeViewingEditorCollectionViewController: KCollectionViewController {
	// MARK: - Properties
	/// The episode the viewings belong to.
	var episode: Episode?

	/// The viewing being changed.
	var viewing: EpisodeViewing?

	/// Receives the episode's viewings after a change.
	var viewingsHandler: (([EpisodeViewing]) -> Void)?

	/// Whether the viewing happened on a known date.
	var isDated = true

	/// The date of the viewing.
	var watchedAt = Date()

	/// Whether the viewing's time is known.
	var includesTime = false

	/// The number of viewings to add.
	var times = 1

	private var cancelBarButtonItem: UIBarButtonItem!
	private var submitBarButtonItem: UIBarButtonItem!

	var dataSource: UICollectionViewDiffableDataSource<SectionLayoutKind, ItemKind>! = nil
	var snapshot: NSDiffableDataSourceSnapshot<SectionLayoutKind, ItemKind>! = nil

	override var prefersRefreshControlDisabled: Bool {
		return true
	}

	override var prefersActivityIndicatorHidden: Bool {
		return true
	}

	/// Whether the editor was pushed onto a navigation stack.
	private var isPushed: Bool {
		guard let navigationController = self.navigationController else { return false }

		return navigationController.viewControllers.first !== self
	}

	/// The precision of the viewing's date.
	private var datePrecision: ViewingDatePrecision {
		guard self.isDated else { return .unknown }

		return self.includesTime ? .exact : .day
	}

	/// The date sent for the viewing.
	private var submittedWatchedAt: Date? {
		switch self.datePrecision {
		case .exact:
			return self.watchedAt
		case .day:
			var calendar = Calendar(identifier: .gregorian)
			calendar.timeZone = .app

			var dateComponents = calendar.dateComponents([.year, .month, .day], from: self.watchedAt)
			dateComponents.hour = 12

			guard let noon = calendar.date(from: dateComponents) else { return self.watchedAt }
			return min(noon, Date())
		case .unknown:
			return nil
		}
	}

	// MARK: - View
	override func viewDidLoad() {
		super.viewDidLoad()

		self.collectionView.keyboardDismissMode = .interactive

		self.seedFormState()
		self.configureNavigationItems()
		self.configureSheetPresentation()
		self.configureDataSource()
		self.updateDataSource()
	}

	override func viewWillAppear(_ animated: Bool) {
		super.viewWillAppear(animated)

		self.navigationController?.setToolbarHidden(true, animated: animated)
	}

	// MARK: - Functions
	private func seedFormState() {
		self.title = self.viewing == nil ? L10n.addPastViewing : L10n.editViewing

		guard let viewing = self.viewing else { return }

		switch viewing.attributes.datePrecision {
		case .exact:
			self.watchedAt = viewing.editableDate ?? Date()
			self.includesTime = true
		case .day:
			self.watchedAt = viewing.editableDate ?? Date()
			self.includesTime = false
		case .unknown:
			self.isDated = false
		}
	}

	private func configureNavigationItems() {
		self.navigationController?.navigationBar.prefersLargeTitles = false

		if let episode = self.episode {
			if #available(iOS 26.0, *) {
				self.navigationItem.subtitle = episode.viewingSubtitle
			} else {
				self.navigationItem.prompt = episode.viewingSubtitle
			}
		}

		self.cancelBarButtonItem = UIBarButtonItem(barButtonSystemItem: .cancel, target: self, action: #selector(self.cancelTapped))

		if self.viewing == nil {
			self.submitBarButtonItem = UIBarButtonItem(title: L10n.addViewing, style: .done, target: self, action: #selector(self.submitTapped))
		} else {
			self.submitBarButtonItem = UIBarButtonItem(barButtonSystemItem: .save, target: self, action: #selector(self.submitTapped))
		}

		self.navigationItem.leftBarButtonItem = self.isPushed ? nil : self.cancelBarButtonItem
		self.navigationItem.rightBarButtonItem = self.submitBarButtonItem
	}

	private func configureSheetPresentation() {
		self.sheetPresentationController?.detents = [.medium(), .large()]
		self.sheetPresentationController?.prefersGrabberVisible = true
	}

	/// Redraws the rows showing the viewing's date.
	func reconfigureDateItems() {
		guard var snapshot = self.dataSource?.snapshot() else { return }

		snapshot.reconfigureItems([.datedOption, .datePicker, .timeToggle, .undatedOption])
		self.dataSource.apply(snapshot, animatingDifferences: false)
	}

	// MARK: - Actions
	@objc private func cancelTapped() {
		self.dismiss(animated: true)
	}

	@objc private func submitTapped() {
		self.view.endEditing(true)
		self.submitBarButtonItem.isEnabled = false

		Task { [weak self] in
			guard let self = self else { return }
			await self.submit()
			self.submitBarButtonItem.isEnabled = true
		}
	}

	/// Sends the viewing to the server.
	private func submit() async {
		guard let episode = self.episode else { return }

		do {
			let viewings: [EpisodeViewing]

			if let viewing = self.viewing {
				viewings = try await episode.updateViewing(viewing, datePrecision: self.datePrecision, watchedAt: self.submittedWatchedAt)
			} else {
				viewings = try await episode.addViewings(datePrecision: self.datePrecision, watchedAt: self.submittedWatchedAt, times: self.times)
			}

			self.viewingsHandler?(viewings)

			if self.isPushed {
				self.navigationController?.popViewController(animated: true)
			} else {
				self.dismiss(animated: true)
			}
		} catch let error as APIError {
			self.presentAlertController(title: L10n.error, message: error.message)
		} catch {
			self.presentAlertController(title: L10n.error, message: error.localizedDescription)
		}
	}
}

// MARK: - SectionLayoutKind
extension EpisodeViewingEditorCollectionViewController {
	/// The form sections rendered by the editor.
	enum SectionLayoutKind: Int, CaseIterable {
		// MARK: - Cases
		/// The section choosing the viewing's date.
		case date = 0

		/// The section choosing the number of viewings to add.
		case times
	}

	/// The set of available item kinds.
	enum ItemKind: Int, CaseIterable {
		// MARK: - Cases
		/// The option for a viewing with a known date.
		case datedOption = 0

		/// The viewing's date.
		case datePicker

		/// The toggle of the viewing's time.
		case timeToggle

		/// The option for a viewing without a date.
		case undatedOption

		/// The number of viewings to add.
		case times
	}
}

// MARK: - UICollectionViewDelegate
extension EpisodeViewingEditorCollectionViewController {
	override func collectionView(_ collectionView: UICollectionView, shouldSelectItemAt indexPath: IndexPath) -> Bool {
		switch self.dataSource.itemIdentifier(for: indexPath) {
		case .datedOption, .undatedOption:
			return true
		default:
			return false
		}
	}

	override func collectionView(_ collectionView: UICollectionView, didSelectItemAt indexPath: IndexPath) {
		collectionView.deselectItem(at: indexPath, animated: true)

		switch self.dataSource.itemIdentifier(for: indexPath) {
		case .datedOption:
			self.isDated = true
		case .undatedOption:
			self.isDated = false
		default:
			return
		}

		self.reconfigureDateItems()
	}
}

// MARK: - ViewingDatePickerCollectionViewCellDelegate
extension EpisodeViewingEditorCollectionViewController: ViewingDatePickerCollectionViewCellDelegate {
	func viewingDatePickerCollectionViewCell(_ cell: ViewingDatePickerCollectionViewCell, didChange date: Date) {
		self.watchedAt = date
	}
}

// MARK: - ViewingTimeToggleCollectionViewCellDelegate
extension EpisodeViewingEditorCollectionViewController: ViewingTimeToggleCollectionViewCellDelegate {
	func viewingTimeToggleCollectionViewCell(_ cell: ViewingTimeToggleCollectionViewCell, didSet isOn: Bool) {
		self.includesTime = isOn
		self.watchedAt = min(self.watchedAt, Date())
		self.reconfigureDateItems()
	}
}

// MARK: - ViewingTimesCollectionViewCellDelegate
extension EpisodeViewingEditorCollectionViewController: ViewingTimesCollectionViewCellDelegate {
	func viewingTimesCollectionViewCell(_ cell: ViewingTimesCollectionViewCell, didChange times: Int) {
		self.times = times
	}
}
