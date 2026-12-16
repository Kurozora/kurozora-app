//
//  CatalogEditorImageUpload.swift
//  Kurozora
//
//  Created by Khoren Katklian on 16/12/2026.
//  Copyright © 2026 Kurozora. All rights reserved.
//

import UIKit

/// An image the catalog editor is uploading to an image list.
struct CatalogEditorImageUpload {
	// MARK: - Properties
	/// The identifier of the upload.
	let id = UUID()

	/// The image to upload.
	let image: UIImage

	/// The image shown while it uploads.
	let thumbnail: UIImage

	/// The fraction of the image sent.
	var progress: Double = 0.0

	/// The width of the image divided by its height.
	var aspectRatio: CGFloat {
		guard self.image.size.height > 0 else { return 1.0 }
		return self.image.size.width / self.image.size.height
	}

	/// The size of the image in pixels.
	var pixelSize: CGSize {
		return CGSize(width: self.image.size.width * self.image.scale, height: self.image.size.height * self.image.scale)
	}

	// MARK: - Initializers
	/// Creates an upload of the given image.
	///
	/// - Parameter image: The image to upload.
	init(image: UIImage) {
		self.image = image
		self.thumbnail = image.preparingThumbnail(of: CGSize(width: 480.0, height: 480.0 * image.size.height / max(image.size.width, 1.0))) ?? image
	}

	// MARK: - Functions
	/// Encodes the image to fit within a size.
	///
	/// - Parameters:
	///    - maximumSize: The largest size in pixels.
	///    - maximumByteCount: The largest the file can be.
	///
	/// - Returns: The file's data and type.
	func encoded(fitting maximumSize: CGSize?, maximumByteCount: Int) -> (data: Data, mimeType: String)? {
		let pixelSize = self.pixelSize
		var image = self.image

		if let maximumSize, pixelSize.width > maximumSize.width || pixelSize.height > maximumSize.height {
			let scale = min(maximumSize.width / pixelSize.width, maximumSize.height / pixelSize.height)
			let targetSize = CGSize(width: (pixelSize.width * scale).rounded(), height: (pixelSize.height * scale).rounded())
			let format = UIGraphicsImageRendererFormat()
			format.scale = 1.0
			format.opaque = !self.hasTransparency
			image = UIGraphicsImageRenderer(size: targetSize, format: format).image { _ in
				self.image.draw(in: CGRect(origin: .zero, size: targetSize))
			}
		}

		if self.hasTransparency, let pngData = image.pngData(), pngData.count <= maximumByteCount {
			return (data: pngData, mimeType: "image/png")
		}

		guard let jpegData = [0.9, 0.7, 0.5].lazy.compactMap({ image.jpegData(compressionQuality: $0) }).first(where: { $0.count <= maximumByteCount }) else { return nil }
		return (data: jpegData, mimeType: "image/jpeg")
	}

	/// Whether the image has see-through pixels.
	private var hasTransparency: Bool {
		switch self.image.cgImage?.alphaInfo {
		case .first, .last, .premultipliedFirst, .premultipliedLast, .alphaOnly:
			return true
		default:
			return false
		}
	}
}
