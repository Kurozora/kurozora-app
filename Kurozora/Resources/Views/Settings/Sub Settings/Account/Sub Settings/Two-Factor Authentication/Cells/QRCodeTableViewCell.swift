//
//  QRCodeTableViewCell.swift
//  Kurozora
//
//  Created by Khoren Katklian on 28/11/2026.
//  Copyright © 2026 Kurozora. All rights reserved.
//

import CoreImage.CIFilterBuiltins
import UIKit

class QRCodeTableViewCell: KTableViewCell {
	// MARK: - Views
	/// The image view that shows the QR code.
	private let codeImageView = UIImageView()

	// MARK: - Properties
	override var isSkeletonEnabled: Bool {
		return false
	}

	// MARK: - Functions
	override func sharedInit() {
		super.sharedInit()

		self.selectionStyle = .none

		self.codeImageView.translatesAutoresizingMaskIntoConstraints = false
		self.codeImageView.contentMode = .scaleAspectFit
		self.codeImageView.layer.magnificationFilter = .nearest
		self.contentView.addSubview(self.codeImageView)

		NSLayoutConstraint.activate([
			self.codeImageView.topAnchor.constraint(equalTo: self.contentView.topAnchor, constant: 16),
			self.codeImageView.bottomAnchor.constraint(equalTo: self.contentView.bottomAnchor, constant: -16),
			self.codeImageView.centerXAnchor.constraint(equalTo: self.contentView.centerXAnchor),
			self.codeImageView.widthAnchor.constraint(equalToConstant: 180),
			self.codeImageView.heightAnchor.constraint(equalTo: self.codeImageView.widthAnchor)
		])
	}

	/// Configures the cell with the QR code of the given text.
	///
	/// - Parameter text: The text the QR code encodes.
	func configure(text: String) {
		let filter = CIFilter.qrCodeGenerator()
		filter.message = Data(text.utf8)
		filter.correctionLevel = "M"

		guard
			let outputImage = filter.outputImage,
			let cgImage = CIContext().createCGImage(outputImage, from: outputImage.extent)
		else {
			self.codeImageView.image = nil
			return
		}

		self.codeImageView.image = UIImage(cgImage: cgImage)
	}
}
