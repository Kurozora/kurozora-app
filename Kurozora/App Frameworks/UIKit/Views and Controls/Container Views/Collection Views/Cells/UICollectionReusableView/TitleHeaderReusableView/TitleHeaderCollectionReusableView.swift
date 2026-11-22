//
//  TitleHeaderCollectionReusableView.swift
//  Kurozora
//
//  Created by Khoren Katklian on 29/03/2019.
//  Copyright © 2019 Kurozora. All rights reserved.
//

import UIKit

protocol TitleHeaderCollectionReusableViewDelegate: AnyObject {
	func titleHeaderCollectionReusableView(_ reusableView: TitleHeaderCollectionReusableView, didPress button: UIButton)
}

class TitleHeaderCollectionReusableView: UICollectionReusableView {
	// MARK: - IBOutlets
	@IBOutlet weak var titleLabel: KLabel!
	@IBOutlet weak var subTitleHeader: KSecondaryLabel!
	@IBOutlet weak var headerButton: HeaderButton!

	// MARK: - Properties
	static let reuseIdentifier = "TitleHeaderCollectionReusableView"
	weak var delegate: TitleHeaderCollectionReusableViewDelegate?

	// MARK: - View
	nonisolated override func awakeFromNib() {
		super.awakeFromNib()

		MainActor.assumeIsolated {
			self.headerButton.setTitle(L10n.seeAll, for: .normal)
		}
	}

	// MARK: - Functions
	/// Configures the views in the reusable view.
	///
	/// - Parameters:
	///  - title: The title of the section.
	///  - subtitle: The subtitle of the section.
	///  - showsSeeAllButton: Whether the see all button is shown.
	func configure(
		withTitle title: String? = nil,
		_ subtitle: String? = nil,
		showsSeeAllButton: Bool = false,
		separatorIsHidden: Bool = false
	) {
		self.titleLabel.text = title
		self.subTitleHeader.text = subtitle

		self.headerButton.isHidden = !showsSeeAllButton
	}

	// MARK: - IBActions
	@IBAction func headerButtonPressed(_ sender: UIButton) {
		self.delegate?.titleHeaderCollectionReusableView(self, didPress: sender)
	}
}
