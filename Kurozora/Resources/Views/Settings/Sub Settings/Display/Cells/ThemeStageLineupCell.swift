//
//  ThemeStageLineupCell.swift
//  Kurozora
//
//  Created by Khoren Katklian on 30/11/2026.
//  Copyright © 2026 Kurozora. All rights reserved.
//

import UIKit

/// A row of theme stage previews that scrolls sideways.
final class ThemeStageLineupCell: KTableViewCell {
	// MARK: - Views
	private let scrollView: UIScrollView = {
		let scrollView = UIScrollView()
		scrollView.translatesAutoresizingMaskIntoConstraints = false
		scrollView.showsHorizontalScrollIndicator = false
		scrollView.alwaysBounceHorizontal = true
		return scrollView
	}()

	private let stackView: UIStackView = {
		let stackView = UIStackView()
		stackView.translatesAutoresizingMaskIntoConstraints = false
		stackView.axis = .horizontal
		stackView.alignment = .top
		stackView.spacing = 8
		return stackView
	}()

	// MARK: - Properties
	override var isSkeletonEnabled: Bool {
		return false
	}

	/// The action performed when the theme name of a stage is tapped.
	var didTapTheme: ((ThemeStage) -> Void)?

	/// The identifier of the stage to scroll into view.
	private var pendingScrollIdentifier: Int?

	/// The option views keyed by stage identifier.
	private var optionViewsByIdentifier: [Int: DisplayAppearanceOptionView] = [:]

	// MARK: - Functions
	/// Scrolls the stage that's on now to the center of the row.
	private func scrollToPendingStage() {
		self.layoutIfNeeded()

		guard
			let identifier = self.pendingScrollIdentifier,
			let optionView = self.optionViewsByIdentifier[identifier],
			self.scrollView.bounds.width > 0,
			self.scrollView.contentSize.width > 0
		else { return }

		self.pendingScrollIdentifier = nil
		let maximumOffset = max(0, self.scrollView.contentSize.width - self.scrollView.bounds.width)
		let centeredOffset = optionView.frame.midX + self.stackView.frame.minX - self.scrollView.bounds.width / 2
		self.scrollView.contentOffset.x = min(max(0, centeredOffset), maximumOffset)
	}

	override func sharedInit() {
		super.sharedInit()
		self.selectionStyle = .none

		self.contentView.addSubview(self.scrollView)
		self.scrollView.addSubview(self.stackView)

		NSLayoutConstraint.activate([
			self.scrollView.topAnchor.constraint(equalTo: self.contentView.topAnchor, constant: 10),
			self.scrollView.leadingAnchor.constraint(equalTo: self.contentView.leadingAnchor),
			self.contentView.trailingAnchor.constraint(equalTo: self.scrollView.trailingAnchor),
			self.contentView.bottomAnchor.constraint(equalTo: self.scrollView.bottomAnchor, constant: 10),

			self.stackView.topAnchor.constraint(equalTo: self.scrollView.contentLayoutGuide.topAnchor),
			self.stackView.leadingAnchor.constraint(equalTo: self.scrollView.contentLayoutGuide.leadingAnchor, constant: 16),
			self.scrollView.contentLayoutGuide.trailingAnchor.constraint(equalTo: self.stackView.trailingAnchor, constant: 16),
			self.scrollView.contentLayoutGuide.bottomAnchor.constraint(equalTo: self.stackView.bottomAnchor),
			self.scrollView.frameLayoutGuide.heightAnchor.constraint(equalTo: self.stackView.heightAnchor)
		])
	}

	/// Shows the stages with their themes.
	///
	/// - Parameters:
	///    - options: The stages to show.
	///    - selectedIdentifier: The identifier of the stage that's on now.
	func configure(options: [DisplaySettingsCell.Option], selectedIdentifier: Int) {
		self.optionViewsByIdentifier.removeAll(keepingCapacity: true)
		self.stackView.arrangedSubviews.forEach { arrangedSubview in
			self.stackView.removeArrangedSubview(arrangedSubview)
			arrangedSubview.removeFromSuperview()
		}

		for option in options {
			let optionView = DisplayAppearanceOptionView()
			optionView.configure(themeIdentifier: option.themeIdentifier, themeName: option.themeName, stageTitle: option.stageTitle, isSelected: option.identifier == selectedIdentifier)
			optionView.isOptionEnabled = false
			optionView.didTapTheme = { [weak self] in
				guard let stage = ThemeStage(rawValue: option.identifier) else { return }
				self?.didTapTheme?(stage)
			}

			self.optionViewsByIdentifier[option.identifier] = optionView
			self.stackView.addArrangedSubview(optionView)
		}

		self.pendingScrollIdentifier = selectedIdentifier
		DispatchQueue.main.async { [weak self] in
			self?.scrollToPendingStage()
		}
	}

	/// Updates the shown stages in place.
	///
	/// - Parameters:
	///    - options: The stages to show.
	///    - selectedIdentifier: The identifier of the stage that's on now.
	func update(options: [DisplaySettingsCell.Option], selectedIdentifier: Int) {
		for option in options {
			self.optionViewsByIdentifier[option.identifier]?.configure(themeIdentifier: option.themeIdentifier, themeName: option.themeName, stageTitle: option.stageTitle, isSelected: option.identifier == selectedIdentifier)
		}
	}
}
