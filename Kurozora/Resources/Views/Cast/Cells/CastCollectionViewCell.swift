//
//  CastCollectionViewCell.swift
//  Kurozora
//
//  Created by Khoren Katklian on 26/10/2019.
//  Copyright © 2019 Kurozora. All rights reserved.
//

import UIKit
import KurozoraKit

protocol CastCollectionViewCellDelegate: AnyObject {
	func castCollectionViewCell(_ cell: CastCollectionViewCell, didPressPersonButton button: UIButton)
	func castCollectionViewCell(_ cell: CastCollectionViewCell, didPressCharacterButton button: UIButton)
}

class CastCollectionViewCell: KCollectionViewCell {
	// MARK: - IBOutlets
	@IBOutlet weak var personContainerView: UIView!
	@IBOutlet weak var personImageView: PosterImageView!
	@IBOutlet weak var personBorderView: BorderView!
	@IBOutlet weak var personNameLabel: KCopyableLabel!
	@IBOutlet weak var personButton: UIButton!
	@IBOutlet weak var languageLabel: KSecondaryLabel!

	@IBOutlet weak var characterContainerView: UIView!
	@IBOutlet weak var characterImageView: PosterImageView!
	@IBOutlet weak var characterBorderView: BorderView!
	@IBOutlet weak var characterNameLabel: KCopyableLabel!
	@IBOutlet weak var characterRoleLabel: KSecondaryLabel!
	@IBOutlet weak var characterButton: UIButton!

	// MARK: - Properties
	weak var delegate: CastCollectionViewCellDelegate?

	// MARK: - View
	nonisolated override func awakeFromNib() {
		super.awakeFromNib()

		MainActor.assumeIsolated {
			self.personContainerView.layer.cornerRadius = 22
			self.personImageView?.applyCornerRadius(22)
			self.personImageView?.layer.borderWidth = 0
			self.personBorderView.cornerRadius = 22

			self.characterContainerView.layer.cornerRadius = 22
			self.characterImageView?.applyCornerRadius(22)
			self.characterImageView?.layer.borderWidth = 0
			self.characterBorderView.cornerRadius = 22

			let trailingTextAlignment: NSTextAlignment = UIView.userInterfaceLayoutDirection(for: self.semanticContentAttribute) == .rightToLeft ? .left : .right
			self.personNameLabel.textAlignment = trailingTextAlignment
			self.languageLabel.textAlignment = trailingTextAlignment
		}
	}

	// MARK: - Functions
	/// Configure the cell with the given details.
	///
	/// - Parameters:
	///    - cast: The `Cast` object used to configure the cell.
	func configure(using cast: Cast?) {
		guard let cast = cast else {
			self.showSkeleton()
			return
		}
		self.hideSkeleton()

		// Configure person
		if let person = cast.relationships.people?.data.first {
			self.personNameLabel.text = person.attributes.fullName
			person.attributes.profileImage(imageView: self.personImageView)
		} else {
			self.personNameLabel.text = L10n.unknown
			self.personImageView.setImage(with: "", placeholder: UIImage.Placeholders.userProfile)
		}
		self.languageLabel.text = cast.attributes.language ?? L10n.voiceActor

		// Configure character
		if let character = cast.relationships.characters.data.first {
			self.characterNameLabel.text = character.attributes.name
			character.attributes.profileImage(imageView: self.characterImageView)
		}
		self.characterRoleLabel.text = cast.attributes.role.name
	}

	// MARK: - IBActions
	@IBAction func personButtonPressed(_ sender: UIButton) {
		self.delegate?.castCollectionViewCell(self, didPressPersonButton: sender)
	}

	@IBAction func characterButtonPressed(_ sender: UIButton) {
		self.delegate?.castCollectionViewCell(self, didPressCharacterButton: sender)
	}
}

// MARK: - Measurement
extension CastCollectionViewCell {
	/// Returns the item that measures the given cast member.
	///
	/// - Parameter cast: The cast member the item measures.
	///
	/// - Returns: The item that measures the cast member.
	static func measurableItem(for cast: Cast) -> CellHeightMeasurer.Item {
		return CellHeightMeasurer.Item(cellType: CastCollectionViewCell.self) { cell in
			cell.configure(using: cast)
		}
	}
}
