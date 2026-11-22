//
//  EpisodeLockupCollectionViewCell.swift
//  Kurozora
//
//  Created by Khoren Katklian on 11/10/2018.
//  Copyright © 2018 Kurozora. All rights reserved.
//

import KurozoraKit
import UIKit

protocol EpisodeLockupCollectionViewCellDelegate: AnyObject {
	func episodeLockupCollectionViewCell(_ cell: EpisodeLockupCollectionViewCell, didPressShowButton button: UIButton) async
	func episodeLockupCollectionViewCell(_ cell: EpisodeLockupCollectionViewCell, didPressSeasonButton button: UIButton) async
	func episodeLockupCollectionViewCell(_ cell: EpisodeLockupCollectionViewCell, didPressWatchStatusButton button: UIButton) async
	func episodeLockupCollectionViewCell(_ cell: EpisodeLockupCollectionViewCell, menuFor button: UIButton) -> UIMenu?
}

class EpisodeLockupCollectionViewCell: KCollectionViewCell {
	// MARK: - IBOutlets
	@IBOutlet weak var episodeImageView: BannerImageView!
	@IBOutlet weak var episodeBorderView: BorderView!
	@IBOutlet weak var shadowView: UIView!
	@IBOutlet weak var cornerView: UIView!
	@IBOutlet weak var rankLabel: KLabel!
	@IBOutlet weak var primaryLabel: KLabel!
	@IBOutlet weak var secondaryLabel: KSecondaryLabel!
	@IBOutlet weak var seasonButton: KButton!
	@IBOutlet weak var showButton: KButton!
	@IBOutlet weak var watchStatusButton: KButton!

	// MARK: - Properties
	weak var delegate: EpisodeLockupCollectionViewCellDelegate?

	/// The button showing the episode's menu while a pointer hovers over the cell.
	private let moreButton = KMediaControlButton()

	/// Whether a pointer hovers over the cell.
	private var isHovered = false

	// MARK: - View
	nonisolated override func awakeFromNib() {
		super.awakeFromNib()

		MainActor.assumeIsolated {
			if let stackView = self.secondaryLabel.superview as? UIStackView {
				stackView.setCustomSpacing(8.0, after: self.secondaryLabel)
			}

			self.cornerView.layer.cornerRadius = 22
			self.episodeImageView?.applyCornerRadius(22)
			self.episodeImageView?.layer.borderWidth = 0
			self.episodeBorderView.cornerRadius = 22

			self.watchStatusButton.menu = self.makeMenu(for: self.watchStatusButton)
			self.configureMoreButton()
		}
	}

	override func prepareForReuse() {
		super.prepareForReuse()

		self.isHovered = false
		self.updateMoreButtonVisibility(animated: false)
	}

	// MARK: - Functions
	/// Configure the cell with the given details.
	///
	/// - Parameters:
	///    - episode: The `Episode` object used to configure the cell.
	///    - rank: The rank of the episode in a ranked list.
	///    - isWatchStatusPending: Whether the episode's watch status change is still settling.
	func configure(using episode: Episode?, rank: Int? = nil, isWatchStatusPending: Bool = false) {
		self.watchStatusButton.isEnabled = !isWatchStatusPending

		self.moreButton.isHidden = episode == nil

		guard let episode = episode else {
			self.rankLabel.text = nil
			self.rankLabel.isHidden = true
			self.showSkeleton()
			return
		}

		// Configure image view
		episode.attributes.bannerImage(imageView: self.episodeImageView)
		self.applyContent(using: episode, rank: rank)
		self.hideSkeleton()
	}

	/// Applies the given episode's text to the cell.
	///
	/// - Parameters:
	///    - episode: The `Episode` object whose text is applied.
	///    - rank: The rank of the episode in a ranked list.
	private func applyContent(using episode: Episode, rank: Int?) {
		// Configure rank
		if let rank = rank {
			self.rankLabel.text = "#\(rank)"
			self.rankLabel.isHidden = false
		} else {
			self.rankLabel.text = nil
			self.rankLabel.isHidden = true
		}

		// Configure primary label
		self.primaryLabel.text = episode.attributes.title

		// Configure secondary label
		let viewCountText = L10n.viewCount(episode.attributes.viewCount)
		let dateText = episode.attributes.startedAt?.appFormatted(date: .abbreviated, time: .omitted) ?? "TBA"
		self.secondaryLabel.text = "\(viewCountText) · \(dateText)"

		// Configure season button
		self.seasonButton.theme_setTitleColor(KThemePicker.subTextColor.rawValue, forState: .normal)
		self.seasonButton.theme_tintColor = KThemePicker.subTextColor.rawValue
		self.seasonButton.titleLabel?.font = UIFont.preferredFont(forTextStyle: .callout)
		var seasonEpisodeLabel = "S\(episode.attributes.seasonNumber) · E\(episode.attributes.number)"
		if episode.attributes.numberTotal != episode.attributes.number {
			seasonEpisodeLabel += " (E\(episode.attributes.numberTotal))"
		}
		self.seasonButton.setTitle(seasonEpisodeLabel, for: .normal)

		self.watchStatusButton.setTitle(episode.watchStatusButtonTitle, for: .normal)
		self.watchStatusButton.accessibilityLabel = episode.watchStatusButtonAccessibilityLabel

		// Configure show button
		self.showButton.setTitle(episode.attributes.showTitle, for: .normal)
		self.showButton.titleLabel?.numberOfLines = 1
		self.showButton.titleLabel?.lineBreakMode = .byTruncatingTail
	}

	/// Creates the episode's menu shown by the given button.
	///
	/// - Parameter button: The button showing the menu.
	///
	/// - Returns: The episode's menu.
	private func makeMenu(for button: UIButton) -> UIMenu {
		let menuElement = UIDeferredMenuElement.uncached { [weak self, weak button] completion in
			guard let self = self, let button = button else {
				completion([])
				return
			}

			completion(self.delegate?.episodeLockupCollectionViewCell(self, menuFor: button)?.children ?? [])
		}

		return UIMenu(title: "", children: [menuElement])
	}

	/// Places the more button on the banner and reveals it on hover or for assistive technologies.
	private func configureMoreButton() {
		self.moreButton.setImage(UIImage(systemName: "ellipsis"), for: .normal)
		self.moreButton.accessibilityLabel = L10n.more
		self.moreButton.showsMenuAsPrimaryAction = true
		self.moreButton.menu = self.makeMenu(for: self.moreButton)
		self.cornerView.addSubview(self.moreButton)

		NSLayoutConstraint.activate([
			self.cornerView.trailingAnchor.constraint(equalTo: self.moreButton.trailingAnchor, constant: 8.0),
			self.cornerView.bottomAnchor.constraint(equalTo: self.moreButton.bottomAnchor, constant: 8.0)
		])

		self.addGestureRecognizer(UIHoverGestureRecognizer(target: self, action: #selector(self.handleHover(_:))))
		NotificationCenter.default.addObserver(self, selector: #selector(self.handleAssistiveTechnologyChange), name: UIAccessibility.voiceOverStatusDidChangeNotification, object: nil)
		NotificationCenter.default.addObserver(self, selector: #selector(self.handleAssistiveTechnologyChange), name: UIAccessibility.switchControlStatusDidChangeNotification, object: nil)
		self.updateMoreButtonVisibility(animated: false)
	}

	/// Shows the more button while a pointer hovers over the cell.
	///
	/// - Parameter gestureRecognizer: The hover gesture recognizer tracking the pointer.
	@objc private func handleHover(_ gestureRecognizer: UIHoverGestureRecognizer) {
		let isHovered = gestureRecognizer.state == .began || gestureRecognizer.state == .changed
		guard isHovered != self.isHovered else { return }

		self.isHovered = isHovered
		self.updateMoreButtonVisibility(animated: true)
	}

	/// Updates the more button when VoiceOver or Switch Control starts or stops.
	@objc private func handleAssistiveTechnologyChange() {
		self.updateMoreButtonVisibility(animated: false)
	}

	/// Shows the more button while hovered or while VoiceOver or Switch Control runs.
	///
	/// - Parameter animated: Whether the change fades.
	private func updateMoreButtonVisibility(animated: Bool) {
		let alpha: CGFloat = self.isHovered || UIAccessibility.isVoiceOverRunning || UIAccessibility.isSwitchControlRunning ? 1.0 : 0.0

		UIView.animate(withDuration: animated ? 0.15 : 0.0) {
			self.moreButton.alpha = alpha
		}
	}

	// MARK: - IBActions
	@IBAction func showButtonPressed(_ sender: UIButton) {
		Task {
			await self.delegate?.episodeLockupCollectionViewCell(self, didPressShowButton: sender)
		}
	}

	@IBAction func watchStatusButtonPressed(_ sender: UIButton) {
		Task {
			await self.delegate?.episodeLockupCollectionViewCell(self, didPressWatchStatusButton: sender)
		}
	}

	@IBAction func seasonButtonPressed(_ sender: UIButton) {
		Task {
			await self.delegate?.episodeLockupCollectionViewCell(self, didPressSeasonButton: sender)
		}
	}
}

// MARK: - Measurement
extension EpisodeLockupCollectionViewCell {
	/// Returns the item that measures the given episode.
	///
	/// - Parameters:
	///    - episode: The episode the item measures.
	///    - rank: The rank of the episode in a ranked list.
	///
	/// - Returns: The item that measures the episode.
	static func measurableItem(for episode: Episode, rank: Int? = nil) -> CellHeightMeasurer.Item {
		return CellHeightMeasurer.Item(cellType: EpisodeLockupCollectionViewCell.self) { cell in
			cell.configure(using: episode, rank: rank)
		}
	}
}
