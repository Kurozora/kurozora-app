//
//  LibraryStatusHeaderReusableView.swift
//  Kurozora
//
//  Created by Khoren Katklian on 19/12/2026.
//  Copyright © 2026 Kurozora. All rights reserved.
//

import UIKit

/// A set of methods for responding to taps on a ``LibraryStatusHeaderReusableView``.
protocol LibraryStatusHeaderReusableViewDelegate: AnyObject {
	/// Tells the delegate that the person tapped the header.
	///
	/// - Parameter header: The tapped header.
	func libraryStatusHeaderDidTap(_ header: LibraryStatusHeaderReusableView)
}

/// A sticky header naming a status section of the library list.
final class LibraryStatusHeaderReusableView: UICollectionReusableView {
	// MARK: - Views
	private let backgroundEffectView = UIVisualEffectView(effect: UIBlurEffect(style: .systemChromeMaterial))
	private let chevronImageView = UIImageView()
	private let titleLabel = KLabel()
	private let countLabel = KSecondaryLabel()
	private let stackView = UIStackView()

	// MARK: - Properties
	/// The supplementary element kind of the status header.
	static let elementKind = "library-status-header"

	/// The object notified when the person taps the header.
	weak var delegate: LibraryStatusHeaderReusableViewDelegate?

	// MARK: - Initializers
	override init(frame: CGRect) {
		super.init(frame: frame)

		self.configureView()
	}

	@available(*, unavailable)
	required init?(coder: NSCoder) {
		fatalError("init(coder:) has not been implemented")
	}

	// MARK: - Functions
	/// Shows the given status title, entry count and fold state.
	///
	/// - Parameters:
	///    - title: The title of the status.
	///    - count: The number of entries with the status.
	///    - isCollapsed: A Boolean value that indicates whether the section is folded.
	///    - trailingInset: The inset of the count from the trailing edge.
	func configure(title: String, count: Int, isCollapsed: Bool, trailingInset: CGFloat) {
		self.directionalLayoutMargins = NSDirectionalEdgeInsets(top: 0.0, leading: 20.0, bottom: 0.0, trailing: trailingInset)
		self.titleLabel.text = title
		self.countLabel.text = L10n.itemsCount(count)
		self.chevronImageView.image = UIImage(systemName: isCollapsed ? "chevron.right" : "chevron.down")

		self.accessibilityLabel = title
		self.accessibilityValue = self.countLabel.text

		if #available(iOS 18.0, *) {
			self.accessibilityExpandedStatus = isCollapsed ? .collapsed : .expanded
		}
	}

	override func accessibilityActivate() -> Bool {
		self.delegate?.libraryStatusHeaderDidTap(self)
		return true
	}

	private func configureView() {
		if #unavailable(iOS 26.0) {
			self.backgroundEffectView.contentView.theme_backgroundColor = KThemePicker.barTintColor.rawValue
			self.backgroundEffectView.translatesAutoresizingMaskIntoConstraints = false
			self.addSubview(self.backgroundEffectView)

			NSLayoutConstraint.activate([
				self.backgroundEffectView.topAnchor.constraint(equalTo: self.topAnchor),
				self.backgroundEffectView.bottomAnchor.constraint(equalTo: self.bottomAnchor),
				self.backgroundEffectView.leadingAnchor.constraint(equalTo: self.leadingAnchor),
				self.backgroundEffectView.trailingAnchor.constraint(equalTo: self.trailingAnchor),
			])
		}

		self.isAccessibilityElement = true
		self.accessibilityTraits = [.header, .button]

		self.chevronImageView.preferredSymbolConfiguration = UIImage.SymbolConfiguration(textStyle: .footnote, scale: .medium)
		self.chevronImageView.theme_tintColor = KThemePicker.subTextColor.rawValue
		self.chevronImageView.setContentHuggingPriority(.required, for: .horizontal)

		self.titleLabel.font = .preferredFont(forTextStyle: .headline)
		self.titleLabel.adjustsFontForContentSizeCategory = true
		self.titleLabel.numberOfLines = 0

		self.countLabel.font = .preferredFont(forTextStyle: .subheadline)
		self.countLabel.adjustsFontForContentSizeCategory = true
		self.countLabel.setContentHuggingPriority(.required, for: .horizontal)
		self.countLabel.setContentCompressionResistancePriority(.required, for: .horizontal)

		self.stackView.axis = .horizontal
		self.stackView.alignment = .center
		self.stackView.spacing = 8.0
		self.stackView.addArrangedSubview(self.chevronImageView)
		self.stackView.addArrangedSubview(self.titleLabel)
		self.stackView.addArrangedSubview(self.countLabel)
		self.stackView.translatesAutoresizingMaskIntoConstraints = false
		self.addSubview(self.stackView)

		self.addGestureRecognizer(UITapGestureRecognizer(target: self, action: #selector(self.handleTap)))

		NSLayoutConstraint.activate([
			self.stackView.topAnchor.constraint(equalTo: self.topAnchor, constant: 10.0),
			self.stackView.bottomAnchor.constraint(equalTo: self.bottomAnchor, constant: -10.0),
			self.stackView.leadingAnchor.constraint(equalTo: self.layoutMarginsGuide.leadingAnchor),
			self.stackView.trailingAnchor.constraint(equalTo: self.layoutMarginsGuide.trailingAnchor),
		])
	}

	@objc private func handleTap() {
		self.delegate?.libraryStatusHeaderDidTap(self)
	}
}
