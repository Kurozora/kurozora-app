//
//  ContributorProgressCell.swift
//  Kurozora
//
//  Created by Khoren Katklian on 16/12/2026.
//  Copyright © 2026 Kurozora. All rights reserved.
//

import UIKit

/// A row with the user's contributor tier and their progress toward the next one.
class ContributorProgressCell: KTableViewCell {
	// MARK: - Views
	/// The name of the tier.
	let tierLabel = KLabel()

	/// What the tier lets the user do.
	let summaryLabel = KSecondaryLabel()

	/// What the user needs to reach the next tier.
	let nextStepLabel = KLabel()

	/// The progress toward the next tier.
	let progressView = UIProgressView(progressViewStyle: .default)

	// MARK: - Properties
	override var isSkeletonEnabled: Bool {
		return false
	}

	// MARK: - Functions
	override func sharedInit() {
		super.sharedInit()
		self.selectionStyle = .none

		self.tierLabel.font = .preferredFont(forTextStyle: .title3).bold
		self.tierLabel.adjustsFontForContentSizeCategory = true
		self.tierLabel.numberOfLines = 0

		self.summaryLabel.font = .preferredFont(forTextStyle: .footnote)
		self.summaryLabel.adjustsFontForContentSizeCategory = true
		self.summaryLabel.numberOfLines = 0

		self.nextStepLabel.font = .preferredFont(forTextStyle: .subheadline)
		self.nextStepLabel.adjustsFontForContentSizeCategory = true
		self.nextStepLabel.numberOfLines = 0

		self.progressView.theme_progressTintColor = KThemePicker.tintColor.rawValue

		let stackView = UIStackView(arrangedSubviews: [self.tierLabel, self.summaryLabel, self.nextStepLabel, self.progressView])
		stackView.translatesAutoresizingMaskIntoConstraints = false
		stackView.axis = .vertical
		stackView.spacing = 6
		stackView.setCustomSpacing(12, after: self.summaryLabel)
		self.contentView.addSubview(stackView)

		NSLayoutConstraint.activate([
			stackView.topAnchor.constraint(equalTo: self.contentView.topAnchor, constant: 12),
			stackView.bottomAnchor.constraint(equalTo: self.contentView.bottomAnchor, constant: -12),
			stackView.leadingAnchor.constraint(equalTo: self.contentView.layoutMarginsGuide.leadingAnchor),
			stackView.trailingAnchor.constraint(equalTo: self.contentView.layoutMarginsGuide.trailingAnchor)
		])
	}

	/// Configures the cell with the given progress.
	///
	/// - Parameters:
	///    - tierName: The name of the tier.
	///    - summary: What the tier lets the user do.
	///    - nextStep: What the user needs to reach the next tier.
	///    - progress: The progress toward the next tier, from 0 to 1.
	func configure(tierName: String, summary: String, nextStep: String?, progress: Double) {
		self.tierLabel.text = tierName
		self.summaryLabel.text = summary
		self.nextStepLabel.text = nextStep
		self.nextStepLabel.isHidden = nextStep == nil
		self.progressView.isHidden = nextStep == nil
		self.progressView.progress = Float(progress)
	}
}
