//
//  KPillBar.swift
//  Kurozora
//
//  Created by Khoren Katklian on 19/12/2026.
//  Copyright © 2026 Kurozora. All rights reserved.
//

import UIKit

/// A set of methods for responding to selections in a ``KPillBar``.
protocol KPillBarDelegate: AnyObject {
	/// Tells the delegate that the person selected the item at the given index.
	///
	/// - Parameters:
	///    - pillBar: The pill bar containing the item.
	///    - index: The index of the selected item.
	func pillBar(_ pillBar: KPillBar, didSelectItemAt index: Int)
}

/// A capsule bar of titles with a sliding pill marking the current item.
final class KPillBar: UIView {
	// MARK: - Views
	/// The blurred capsule behind the titles.
	private let backgroundView = KVisualEffectView()

	/// The view whose mask fades the titles at the edges of the bar.
	private let fadeView = UIView()

	/// The scroll view holding the titles.
	private let scrollView = UIScrollView()

	/// The pill behind the current title.
	private let indicatorView = UIView()

	/// The title buttons in item order.
	private var buttons: [UIButton] = []

	// MARK: - Properties
	/// The gradient masking the edges of the titles.
	private let fadeLayer = CAGradientLayer()

	/// The object notified when the person selects an item.
	weak var delegate: KPillBarDelegate?

	/// The titles of the items.
	private(set) var titles: [String] = []

	/// The continuous index of the current item.
	private(set) var position: CGFloat = 0.0

	/// A Boolean value that indicates whether titles narrower than the bar are centered.
	var centersTitles: Bool = false {
		didSet {
			self.setNeedsLayout()
		}
	}

	/// The insets around the titles.
	var contentInsets = NSDirectionalEdgeInsets(top: 0.0, leading: 5.0, bottom: 0.0, trailing: 5.0) {
		didSet {
			self.setNeedsLayout()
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

		self.layer.cornerRadius = self.bounds.height / 2.0
		self.backgroundView.frame = self.bounds
		self.fadeView.frame = self.bounds
		self.scrollView.frame = self.fadeView.bounds

		self.layoutButtons()
		self.updateIndicator()
		self.scrollIndicatorIntoView()
		self.updateEdgeFades()
	}

	override func traitCollectionDidChange(_ previousTraitCollection: UITraitCollection?) {
		super.traitCollectionDidChange(previousTraitCollection)

		guard self.traitCollection.preferredContentSizeCategory != previousTraitCollection?.preferredContentSizeCategory else { return }
		self.setNeedsLayout()
	}

	// MARK: - Functions
	/// Replaces the titles of the items.
	///
	/// - Parameter titles: The titles of the items.
	func setTitles(_ titles: [String]) {
		if self.buttons.count == titles.count {
			for (button, title) in zip(self.buttons, titles) {
				button.configuration?.title = title
			}
		} else {
			self.buttons.forEach { $0.removeFromSuperview() }
			self.buttons = titles.enumerated().map { index, title in
				self.makeButton(title: title, index: index)
			}
			self.buttons.forEach { self.scrollView.addSubview($0) }
		}

		self.titles = titles
		self.setNeedsLayout()
	}

	/// Moves the pill to the given continuous item index.
	///
	/// - Parameter position: The continuous index of the current item.
	func setPosition(_ position: CGFloat) {
		self.position = position

		self.layoutIfNeeded()
		self.updateIndicator()
		self.scrollIndicatorIntoView()
	}

	/// The shared settings used to initialize the bar.
	private func sharedInit() {
		self.clipsToBounds = true
		self.layer.cornerCurve = .circular
		self.accessibilityTraits = .tabBar

		self.scrollView.delegate = self
		self.scrollView.addGestureRecognizer(UITapGestureRecognizer(target: self, action: #selector(self.handleTap(_:))))
		self.scrollView.contentInsetAdjustmentBehavior = .never
		self.scrollView.showsHorizontalScrollIndicator = false
		self.scrollView.showsVerticalScrollIndicator = false
		self.scrollView.alwaysBounceHorizontal = false
		self.scrollView.scrollsToTop = false

		self.indicatorView.isUserInteractionEnabled = false
		self.indicatorView.isHidden = true
		self.indicatorView.layer.cornerCurve = .circular
		self.indicatorView.theme_backgroundColor = KThemePicker.textColor.rawValue
		self.indicatorView.alpha = 0.25

		self.fadeLayer.colors = [UIColor.clear.cgColor, UIColor.white.cgColor, UIColor.white.cgColor, UIColor.clear.cgColor]
		self.fadeLayer.startPoint = CGPoint(x: 0.0, y: 0.5)
		self.fadeLayer.endPoint = CGPoint(x: 1.0, y: 0.5)

		self.addSubview(self.backgroundView)
		self.addSubview(self.fadeView)
		self.fadeView.addSubview(self.scrollView)
		self.scrollView.addSubview(self.indicatorView)
	}

	/// Returns a title button for the item at the given index.
	///
	/// - Parameters:
	///    - title: The title of the item.
	///    - index: The index of the item.
	///
	/// - Returns: The title button.
	private func makeButton(title: String, index: Int) -> UIButton {
		var configuration = UIButton.Configuration.plain()
		configuration.title = title
		configuration.contentInsets = NSDirectionalEdgeInsets(top: 0.0, leading: 12.0, bottom: 0.0, trailing: 12.0)
		configuration.titleLineBreakMode = .byClipping
		configuration.titleTextAttributesTransformer = UIConfigurationTextAttributesTransformer { attributes in
			var attributes = attributes
			attributes.font = UIFont.preferredFont(forTextStyle: .headline)
			return attributes
		}

		let button = UIButton(configuration: configuration, primaryAction: UIAction { [weak self] _ in
			guard let self = self else { return }
			self.delegate?.pillBar(self, didSelectItemAt: index)
		})
		button.isUserInteractionEnabled = false
		button.preferredBehavioralStyle = .pad
		button.theme_tintColor = KThemePicker.textColor.rawValue

		return button
	}

	/// Selects the item under the tap.
	///
	/// - Parameter tapGestureRecognizer: The tap on the titles.
	@objc private func handleTap(_ tapGestureRecognizer: UITapGestureRecognizer) {
		let location = tapGestureRecognizer.location(in: self.scrollView)
		guard let index = self.buttons.firstIndex(where: { $0.frame.contains(location) }) else { return }

		self.delegate?.pillBar(self, didSelectItemAt: index)
	}

	/// Places the title buttons side by side and sizes the scrollable content around them.
	private func layoutButtons() {
		let insets = self.contentInsets
		let buttonWidths = self.buttons.map { $0.intrinsicContentSize.width.rounded(.up) }
		let titlesWidth = buttonWidths.reduce(0.0, +)
		let contentWidth = max(insets.leading + titlesWidth + insets.trailing, self.bounds.width)
		let buttonHeight = max(self.bounds.height - insets.top - insets.bottom, 0.0)
		let isRightToLeft = self.effectiveUserInterfaceLayoutDirection == .rightToLeft
		var leadingOffset = self.centersTitles ? (contentWidth - titlesWidth) / 2.0 : insets.leading

		for (button, buttonWidth) in zip(self.buttons, buttonWidths) {
			let originX = isRightToLeft ? contentWidth - leadingOffset - buttonWidth : leadingOffset
			button.frame = CGRect(x: originX, y: insets.top, width: buttonWidth, height: buttonHeight)
			leadingOffset += buttonWidth
		}

		self.scrollView.contentSize = CGSize(width: contentWidth, height: self.bounds.height)
	}

	/// Places the pill between the items around ``position`` and fades the titles.
	private func updateIndicator() {
		guard let lastIndex = self.buttons.indices.last else {
			self.indicatorView.isHidden = true
			return
		}

		let clampedPosition = min(max(self.position, 0.0), CGFloat(lastIndex))
		let lowerIndex = Int(clampedPosition.rounded(.down))
		let upperIndex = min(lowerIndex + 1, lastIndex)
		let progress = clampedPosition - CGFloat(lowerIndex)
		let lowerFrame = self.buttons[lowerIndex].frame
		let upperFrame = self.buttons[upperIndex].frame
		let indicatorFrame = CGRect(
			x: lowerFrame.minX + (upperFrame.minX - lowerFrame.minX) * progress,
			y: lowerFrame.minY,
			width: lowerFrame.width + (upperFrame.width - lowerFrame.width) * progress,
			height: lowerFrame.height
		).insetBy(dx: 0.0, dy: 5.0)

		guard !indicatorFrame.isNull, !indicatorFrame.isEmpty else {
			self.indicatorView.isHidden = true
			return
		}

		self.indicatorView.isHidden = false
		self.indicatorView.frame = indicatorFrame
		self.indicatorView.layer.cornerRadius = indicatorFrame.height / 2.0

		let selectedIndex = Int(clampedPosition.rounded())

		for (index, button) in self.buttons.enumerated() {
			let distance = min(abs(clampedPosition - CGFloat(index)), 1.0)
			button.alpha = 1.0 - distance * 0.5
			button.accessibilityTraits = index == selectedIndex ? [.button, .selected] : .button
		}
	}

	/// Scrolls the titles to center the pill unless the person is scrolling the bar.
	private func scrollIndicatorIntoView() {
		guard !self.scrollView.isTracking, !self.scrollView.isDecelerating, !self.indicatorView.isHidden else { return }

		let maximumOffsetX = max(0.0, self.scrollView.contentSize.width - self.scrollView.bounds.width)
		let centeredOffsetX = self.indicatorView.frame.midX - self.scrollView.bounds.width / 2.0
		let offsetX = min(max(centeredOffsetX, 0.0), maximumOffsetX)

		guard abs(self.scrollView.contentOffset.x - offsetX) > 0.5 else { return }
		self.scrollView.contentOffset.x = offsetX
	}

	/// Fades the edges hiding more titles and removes the fade when every title fits.
	private func updateEdgeFades() {
		let overflowWidth = self.scrollView.contentSize.width - self.scrollView.bounds.width

		guard overflowWidth > 0.5 else {
			self.fadeView.layer.mask = nil
			return
		}

		let halfOverflowWidth = overflowWidth / 2.0
		let offsetX = self.scrollView.contentOffset.x
		let leftFade = min(max(offsetX / halfOverflowWidth, 0.0), 1.0)
		let rightFade = min(max((overflowWidth - offsetX) / halfOverflowWidth, 0.0), 1.0)

		CATransaction.begin()
		CATransaction.setDisableActions(true)
		self.fadeLayer.frame = self.fadeView.bounds
		self.fadeLayer.locations = [
			NSNumber(value: Double(0.02 * leftFade)),
			NSNumber(value: Double(0.05 * leftFade)),
			NSNumber(value: Double(1.0 - 0.05 * rightFade)),
			NSNumber(value: Double(1.0 - 0.02 * rightFade)),
		]
		self.fadeView.layer.mask = self.fadeLayer
		CATransaction.commit()
	}
}

// MARK: - UIScrollViewDelegate
extension KPillBar: UIScrollViewDelegate {
	func scrollViewDidScroll(_ scrollView: UIScrollView) {
		self.updateEdgeFades()
	}
}
