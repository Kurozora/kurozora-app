//
//  KSectionIndexScrubber.swift
//  Kurozora
//
//  Created by Khoren Katklian on 19/12/2026.
//  Copyright © 2026 Kurozora. All rights reserved.
//

import UIKit

/// A vertical strip of symbols for jumping between the sections of a list.
final class KSectionIndexScrubber: UIControl {
	// MARK: - Views
	/// The stack view arranging the symbols.
	private let stackView = UIStackView()

	/// The bubble naming the section under the finger.
	private let bubbleView = KVisualEffectView()

	/// The label inside the bubble.
	private let bubbleLabel = KLabel()

	/// The symbol views in section order.
	private var imageViews: [UIImageView] = []

	// MARK: - Properties
	/// The generator of the tick felt on each new section.
	private let feedbackGenerator = UISelectionFeedbackGenerator()

	/// The titles of the sections.
	private(set) var titles: [String] = []

	/// The indices of the sections that have content.
	private var enabledIndices: Set<Int> = []

	/// The index of the section under the finger.
	private var trackedIndex: Int?

	/// The index VoiceOver adjusts.
	private var accessibilityIndex: Int = 0

	/// The constraint centering the bubble on the tracked symbol.
	private lazy var bubbleCenterYConstraint = self.bubbleView.centerYAnchor.constraint(equalTo: self.topAnchor)

	/// The closure called with the index of each newly selected section.
	var indexSelectedHandler: ((Int) -> Void)?

	override var intrinsicContentSize: CGSize {
		return CGSize(width: 28.0, height: UIView.noIntrinsicMetric)
	}

	override var accessibilityValue: String? {
		get {
			return self.titles[safe: self.accessibilityIndex]
		}
		set {
			super.accessibilityValue = newValue
		}
	}

	// MARK: - Initializers
	override init(frame: CGRect) {
		super.init(frame: frame)
		self.sharedInit()
	}

	required init?(coder: NSCoder) {
		super.init(coder: coder)
		self.sharedInit()
	}

	// MARK: - View
	override func layoutSubviews() {
		super.layoutSubviews()

		self.bubbleView.layer.cornerRadius = self.bubbleView.bounds.height / 2.0
	}

	// MARK: - Functions
	/// Replaces the sections.
	///
	/// - Parameters:
	///    - images: The symbols of the sections.
	///    - titles: The titles of the sections.
	func setSections(images: [UIImage?], titles: [String]) {
		self.imageViews.forEach { $0.removeFromSuperview() }
		self.imageViews = images.map { image in
			let imageView = UIImageView(image: image)
			imageView.contentMode = .center
			imageView.preferredSymbolConfiguration = UIImage.SymbolConfiguration(textStyle: .footnote, scale: .medium)
			imageView.theme_tintColor = KThemePicker.textColor.rawValue
			imageView.heightAnchor.constraint(equalToConstant: 28.0).isActive = true
			return imageView
		}
		self.imageViews.forEach { self.stackView.addArrangedSubview($0) }

		self.titles = titles
		self.accessibilityIndex = min(self.accessibilityIndex, max(titles.count - 1, 0))
		self.updateEnabledAppearance()
	}

	/// Marks which sections have content.
	///
	/// - Parameter indices: The indices of the sections that have content.
	func setEnabledIndices(_ indices: Set<Int>) {
		self.enabledIndices = indices
		self.updateEnabledAppearance()
	}

	override func beginTracking(_ touch: UITouch, with event: UIEvent?) -> Bool {
		self.feedbackGenerator.prepare()
		self.trackTouch(touch)
		return true
	}

	override func continueTracking(_ touch: UITouch, with event: UIEvent?) -> Bool {
		self.trackTouch(touch)
		return true
	}

	override func endTracking(_ touch: UITouch?, with event: UIEvent?) {
		super.endTracking(touch, with: event)
		self.endScrubbing()
	}

	override func cancelTracking(with event: UIEvent?) {
		super.cancelTracking(with: event)
		self.endScrubbing()
	}

	override func accessibilityIncrement() {
		self.moveAccessibilityIndex(by: 1)
	}

	override func accessibilityDecrement() {
		self.moveAccessibilityIndex(by: -1)
	}

	/// The shared settings used to initialize the scrubber.
	private func sharedInit() {
		self.isAccessibilityElement = true
		self.accessibilityTraits = .adjustable

		self.stackView.axis = .vertical
		self.stackView.alignment = .fill
		self.stackView.distribution = .fill
		self.stackView.isUserInteractionEnabled = false
		self.stackView.translatesAutoresizingMaskIntoConstraints = false

		self.bubbleLabel.font = .preferredFont(forTextStyle: .headline)
		self.bubbleLabel.adjustsFontForContentSizeCategory = true
		self.bubbleLabel.translatesAutoresizingMaskIntoConstraints = false

		self.bubbleView.alpha = 0.0
		self.bubbleView.clipsToBounds = true
		self.bubbleView.isUserInteractionEnabled = false
		self.bubbleView.translatesAutoresizingMaskIntoConstraints = false
		self.bubbleView.contentView.addSubview(self.bubbleLabel)

		self.addSubview(self.stackView)
		self.addSubview(self.bubbleView)

		NSLayoutConstraint.activate([
			self.stackView.topAnchor.constraint(equalTo: self.topAnchor),
			self.stackView.bottomAnchor.constraint(equalTo: self.bottomAnchor),
			self.stackView.leadingAnchor.constraint(equalTo: self.leadingAnchor),
			self.stackView.trailingAnchor.constraint(equalTo: self.trailingAnchor),

			self.bubbleLabel.topAnchor.constraint(equalTo: self.bubbleView.contentView.topAnchor, constant: 8.0),
			self.bubbleLabel.bottomAnchor.constraint(equalTo: self.bubbleView.contentView.bottomAnchor, constant: -8.0),
			self.bubbleLabel.leadingAnchor.constraint(equalTo: self.bubbleView.contentView.leadingAnchor, constant: 16.0),
			self.bubbleLabel.trailingAnchor.constraint(equalTo: self.bubbleView.contentView.trailingAnchor, constant: -16.0),

			self.bubbleView.trailingAnchor.constraint(equalTo: self.leadingAnchor, constant: -12.0),
			self.bubbleCenterYConstraint,
		])
	}

	/// Dims the symbols of the sections without content.
	private func updateEnabledAppearance() {
		for (index, imageView) in self.imageViews.enumerated() {
			imageView.alpha = self.enabledIndices.contains(index) ? 1.0 : 0.3
		}
	}

	/// Selects the section under the touch and shows its name.
	///
	/// - Parameter touch: The touch scrubbing the strip.
	private func trackTouch(_ touch: UITouch) {
		let locationY = touch.location(in: self).y
		let index = self.imageViews.indices.min { lhs, rhs in
			abs(self.imageViews[lhs].frame.midY - locationY) < abs(self.imageViews[rhs].frame.midY - locationY)
		}

		guard let index = index, index != self.trackedIndex else { return }
		self.trackedIndex = index

		self.bubbleLabel.text = self.titles[safe: index]
		self.bubbleCenterYConstraint.constant = self.imageViews[index].frame.midY
		self.bubbleView.alpha = 1.0

		guard self.enabledIndices.contains(index) else { return }
		self.accessibilityIndex = index
		self.feedbackGenerator.selectionChanged()
		self.indexSelectedHandler?(index)
	}

	/// Hides the bubble once the finger lifts.
	private func endScrubbing() {
		self.trackedIndex = nil

		UIView.animate(withDuration: 0.2) {
			self.bubbleView.alpha = 0.0
		}
	}

	/// Moves the VoiceOver selection to the next section with content in the given direction.
	///
	/// - Parameter step: The direction to move in.
	private func moveAccessibilityIndex(by step: Int) {
		var index = self.accessibilityIndex + step

		while self.titles.indices.contains(index) {
			if self.enabledIndices.contains(index) {
				self.accessibilityIndex = index
				self.indexSelectedHandler?(index)
				return
			}

			index += step
		}
	}
}
