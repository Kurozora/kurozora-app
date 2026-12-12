//
//  JournalDisclosureButton.swift
//  Kurozora
//
//  Created by Khoren Katklian on 23/11/2026.
//  Copyright © 2026 Kurozora. All rights reserved.
//

import UIKit

/// The button showing or hiding the episodes of a Journal row.
class JournalDisclosureButton: UIButton {
	// MARK: - Properties
	/// Whether the row's episodes are shown.
	var isExpanded = false {
		didSet {
			self.updateAppearance()
		}
	}

	// MARK: - Initializers
	override init(frame: CGRect) {
		super.init(frame: frame)
		self.configureView()
	}

	required init?(coder: NSCoder) {
		super.init(coder: coder)
		self.configureView()
	}

	// MARK: - Functions
	/// Returns the button for a point beside it toward the trailing edge of the screen.
	///
	/// - Parameters:
	///    - point: The point in the coordinates of the given view.
	///    - view: The view containing the point.
	///
	/// - Returns: The button when the point is in its row of the trailing column.
	func hitTarget(at point: CGPoint, in view: UIView) -> UIView? {
		guard self.isUserInteractionEnabled else { return nil }

		var ancestor: UIView? = self
		while let currentView = ancestor, currentView !== view {
			guard !currentView.isHidden else { return nil }
			ancestor = currentView.superview
		}

		let frame = self.convert(self.bounds, to: view)
		guard point.x >= frame.minX, point.y >= frame.minY, point.y <= frame.maxY else { return nil }
		return self
	}

	/// Sizes the button and shows the chevron.
	private func configureView() {
		var configuration = UIButton.Configuration.plain()
		configuration.preferredSymbolConfigurationForImage = UIImage.SymbolConfiguration(textStyle: .footnote, scale: .medium).applying(UIImage.SymbolConfiguration(weight: .semibold))
		configuration.baseForegroundColor = KThemePicker.subTextColor.colorValue
		self.configuration = configuration

		self.accessibilityLabel = L10n.episodes
		self.setContentHuggingPriority(.required, for: .horizontal)
		self.setContentCompressionResistancePriority(.required, for: .horizontal)
		self.translatesAutoresizingMaskIntoConstraints = false

		NSLayoutConstraint.activate([
			self.widthAnchor.constraint(equalToConstant: 44),
			self.heightAnchor.constraint(equalToConstant: 44)
		])

		self.updateAppearance()
	}

	/// Points the chevron up while the episodes are shown.
	private func updateAppearance() {
		self.configuration?.image = UIImage(systemName: self.isExpanded ? "chevron.up" : "chevron.down")

		if #available(iOS 18.0, macCatalyst 18.0, *) {
			self.accessibilityExpandedStatus = self.isExpanded ? .expanded : .collapsed
		}
	}
}
