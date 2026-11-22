//
//  ViewingTimesCollectionViewCell.swift
//  Kurozora
//
//  Created by Khoren Katklian on 22/11/2026.
//  Copyright © 2026 Kurozora. All rights reserved.
//

import UIKit

protocol ViewingTimesCollectionViewCellDelegate: AnyObject {
	func viewingTimesCollectionViewCell(_ cell: ViewingTimesCollectionViewCell, didChange times: Int)
}

/// A row of the viewing editor holding the number of viewings to add.
class ViewingTimesCollectionViewCell: ViewingGroupedCollectionViewCell {
	// MARK: - Views
	private let titleLabel: KLabel = {
		let label = KLabel()
		label.translatesAutoresizingMaskIntoConstraints = false
		label.font = .preferredFont(forTextStyle: .body)
		label.adjustsFontForContentSizeCategory = true
		label.text = L10n.timesWatched
		label.numberOfLines = 0
		label.isAccessibilityElement = false
		return label
	}()

	private let stepper: KStepper = {
		let stepper = KStepper()
		stepper.translatesAutoresizingMaskIntoConstraints = false
		stepper.maximumValue = Double(ViewingTimesCollectionViewCell.timesRange.upperBound)
		stepper.minimumValue = Double(ViewingTimesCollectionViewCell.timesRange.lowerBound)
		stepper.accessibilityLabel = L10n.timesWatched
		stepper.setContentHuggingPriority(.required, for: .horizontal)
		stepper.setContentCompressionResistancePriority(.required, for: .horizontal)
		return stepper
	}()

	// MARK: - Properties
	/// The number of viewings that can be added at once.
	static let timesRange = 1 ... 99

	weak var delegate: ViewingTimesCollectionViewCellDelegate?

	// MARK: - Initializers
	override init(frame: CGRect) {
		super.init(frame: frame)
		self.configureSubviews()
	}

	required init?(coder: NSCoder) {
		super.init(coder: coder)
		self.configureSubviews()
	}

	// MARK: - Functions
	/// Configures the cell with the number of viewings to add.
	///
	/// - Parameters:
	///    - times: The number of viewings to add.
	///    - delegate: The delegate that receives change events.
	func configure(times: Int, delegate: ViewingTimesCollectionViewCellDelegate?) {
		self.delegate = delegate
		self.stepper.setValue(Double(times), notify: false)
	}

	private func configureSubviews() {
		self.contentView.addSubview(self.titleLabel)
		self.contentView.addSubview(self.stepper)

		NSLayoutConstraint.activate([
			self.titleLabel.leadingAnchor.constraint(equalTo: self.contentView.layoutMarginsGuide.leadingAnchor),
			self.titleLabel.topAnchor.constraint(greaterThanOrEqualTo: self.contentView.topAnchor, constant: 12),
			self.titleLabel.centerYAnchor.constraint(equalTo: self.stepper.centerYAnchor),

			self.stepper.leadingAnchor.constraint(greaterThanOrEqualTo: self.titleLabel.trailingAnchor, constant: 12),
			self.stepper.trailingAnchor.constraint(equalTo: self.contentView.layoutMarginsGuide.trailingAnchor),
			self.stepper.topAnchor.constraint(equalTo: self.contentView.topAnchor, constant: 8),
			self.stepper.bottomAnchor.constraint(equalTo: self.contentView.bottomAnchor, constant: -8),
			self.stepper.widthAnchor.constraint(equalToConstant: 140)
		])

		self.stepper.addTarget(self, action: #selector(self.stepperChanged), for: .valueChanged)
	}

	@objc private func stepperChanged() {
		self.delegate?.viewingTimesCollectionViewCell(self, didChange: Int(self.stepper.value))
	}
}
