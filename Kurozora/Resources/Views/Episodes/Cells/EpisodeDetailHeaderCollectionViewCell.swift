//
//  EpisodeDetailHeaderCollectionViewCell.swift
//  Kurozora
//
//  Created by Khoren Katklian on 19/12/2021.
//  Copyright © 2021 Kurozora. All rights reserved.
//

import KurozoraKit
import UIKit

protocol EpisodeDetailHeaderCollectionViewCellDelegate: BaseDetailHeaderCollectionViewCellDelegate {
	func episodeDetailHeaderCollectionViewCell(_ cell: EpisodeDetailHeaderCollectionViewCell, menuFor button: UIButton) -> UIMenu?
}

class EpisodeDetailHeaderCollectionViewCell: BaseDetailHeaderCollectionViewCell {
	// MARK: - IBOutlet
	// Action buttons
	@IBOutlet weak var watchStatusButton: KTintedButton!

	// MARK: - Properties
	private var episode: Episode?

	// MARK: - Functions
	/// Configures the cell with the given details.
	///
	/// - Parameters:
	///    - episode: The `Episode` object used to configure the cell.
	///    - isWatchStatusPending: Whether the episode's watch status change is still settling.
	func configure(using episode: Episode, isWatchStatusPending: Bool = false) {
		self.episode = episode

		NotificationCenter.default.removeObserver(self)
		NotificationCenter.default.addObserver(self, selector: #selector(self.handleWatchStatusUpdate(_:)), name: .KEpisodeWatchStatusDidUpdate, object: nil)

		self.watchStatusButton.isEnabled = !isWatchStatusPending
		self.watchStatusButton.menu = self.makeMenu()
		self.configureWatchButton(for: episode)

		// Configure title label
		self.primaryLabel.text = episode.attributes.title

		// Configure tags label
		self.secondaryLabel.text = episode.attributes.informationString

		// Configure poster view
		if let posterBackgroundColor = episode.attributes.poster?.backgroundColor {
			self.posterImageView.backgroundColor = UIColor(hexString: posterBackgroundColor)
		}
		episode.attributes.posterImage(imageView: self.posterImageView)

		self.posterImageView.applyCornerRadius(22.0)
		self.posterImageView.layer.borderWidth = 0
		self.posterBorderView?.cornerRadius = 22.0

		// Configure banner view
		if let bannerBackgroundColor = episode.attributes.banner?.backgroundColor {
			self.bannerImageView.backgroundColor = UIColor(hexString: bannerBackgroundColor)
		}
		episode.attributes.bannerImage(imageView: self.bannerImageView)

		// Configure shadows
		self.shadowView.applyShadow()

		// Display details
		self.quickDetailsView.isHidden = false
	}

	/// Update the watch status of the episode.
	///
	/// - Parameter notification: An object containing information broadcast to registered observers that bridges to Notification.
	@objc func handleWatchStatusUpdate(_ notification: NSNotification) {
		DispatchQueue.main.async { [weak self] in
			guard let self = self else { return }
			self.configureWatchButton(for: self.episode)
		}
	}

	/// Configures the watch status button of the episode.
	///
	/// - Parameter episode: The episode whose watch status the button shows.
	func configureWatchButton(for episode: Episode?) {
		self.watchStatusButton.setTitle(episode?.watchStatusButtonTitle ?? L10n.markAsWatched, for: .normal)
		self.watchStatusButton.accessibilityLabel = episode?.watchStatusButtonAccessibilityLabel ?? L10n.markAsWatched
	}

	/// Creates the episode's menu the watch status button shows when pressed and held.
	///
	/// - Returns: The episode's menu.
	private func makeMenu() -> UIMenu {
		let menuElement = UIDeferredMenuElement.uncached { [weak self] completion in
			guard
				let self = self,
				let delegate = self.delegate as? EpisodeDetailHeaderCollectionViewCellDelegate
			else {
				completion([])
				return
			}

			completion(delegate.episodeDetailHeaderCollectionViewCell(self, menuFor: self.watchStatusButton)?.children ?? [])
		}

		return UIMenu(title: "", children: [menuElement])
	}
}
