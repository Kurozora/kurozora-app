//
//  UIImageView+Kurozora.swift
//  Kurozora
//
//  Created by Khoren Katklian on 12/10/2019.
//  Copyright © 2019 Kurozora. All rights reserved.
//

import UIKit
import Kingfisher
import KurozoraKit

extension UIImageView {
	// MARK: - Functions
	/// Sets up the image view with the given image url and placeholder. The downloaded image is also saved in the cache storage, so subsequent requests will load from the cache if the image is found.
	///
	/// - Parameters:
	///    - urlString: The URL string from where the image should be downloaded.
	///    - placeholder: The placeholder to show until the image is loaded or in case the URL is dead.
	///    - fallbackURLString: The URL string to download from when the first URL fails.
	///    - completion: The closure called with the image the view ends up showing.
	func setImage(with urlString: String, placeholder: @escaping @autoclosure () -> UIImage, fallbackURLString: String? = nil, completion: ((UIImage) -> Void)? = nil) {
		guard !urlString.isEmpty, let imageURL = URL(string: urlString), !self.isInSizingCell else {
			let placeholderImage = placeholder().withRenderingMode(.alwaysOriginal)
			self.image = placeholderImage
			completion?(placeholderImage)
			return
		}

		KF.url(imageURL)
			.transition(.fade(0.2))
			.alternativeSources(fallbackURLString.flatMap { URL(string: $0) }.map { [.network($0)] })
			.lowDataModeSource(.network(imageURL))
			.onProgress { _, _ in }
			.onSuccess { completion?($0.image) }
			.onFailure { [weak self] error in
				guard let self, !error.isTaskCancelled, !error.isNotCurrentTask else { return }
				let placeholderImage = placeholder().withRenderingMode(.alwaysOriginal)
				self.image = placeholderImage
				completion?(placeholderImage)
			}
			.set(to: self)
	}

	/// Sets up the image view with library art from the dedicated store, falling back
	/// to the shared image pipeline when the art isn't stored yet.
	///
	/// - Parameters:
	///    - urlString: The URL string identifying the art.
	///    - media: The media whose sized copy is downloaded when the art isn't stored.
	///    - collection: The collection the media belongs to.
	///    - placeholder: The placeholder to show until the image is loaded or in case the URL is dead.
	func setLibraryImage(with urlString: String, media: Media? = nil, in collection: MediaCollection = .poster, placeholder: @escaping @autoclosure () -> UIImage) {
		guard !self.isInSizingCell else {
			self.image = placeholder().withRenderingMode(.alwaysOriginal)
			return
		}

		guard let fileURL = LibraryArtStore.storedFileURL(forURLString: urlString) else {
			self.setNetworkImage(with: urlString, media: media, in: collection, placeholder: placeholder())
			return
		}

		let provider = LocalFileImageDataProvider(fileURL: fileURL, cacheKey: "library-art://\(urlString)")
		KF.dataProvider(provider)
			.cacheMemoryOnly()
			.transition(.fade(0.2))
			.onFailure { [weak self] error in
				guard let self, !error.isTaskCancelled, !error.isNotCurrentTask else { return }
				self.setNetworkImage(with: urlString, media: media, in: collection, placeholder: placeholder())
			}
			.set(to: self)
	}

	/// Downloads the sized copy of the given media, or the given URL when there is no media.
	///
	/// - Parameters:
	///    - urlString: The URL string to download when there is no media.
	///    - media: The media whose sized copy is downloaded.
	///    - collection: The collection the media belongs to.
	///    - placeholder: The placeholder to show until the image is loaded or in case the URL is dead.
	private func setNetworkImage(with urlString: String, media: Media?, in collection: MediaCollection, placeholder: @escaping @autoclosure () -> UIImage) {
		if let media {
			self.setImage(with: media, in: collection, placeholder: placeholder())
		} else {
			self.setImage(with: urlString, placeholder: placeholder())
		}
	}

	/// Sets up the image view with the smallest sized copy of the given media's image that covers the view.
	///
	/// - Parameters:
	///    - media: The media whose image should be downloaded.
	///    - collection: The collection the media belongs to.
	///    - placeholder: The placeholder to show until the image is loaded or in case the URL is dead.
	func setImage(with media: Media?, in collection: MediaCollection, placeholder: @escaping @autoclosure () -> UIImage) {
		guard let media else {
			self.setImage(with: "", placeholder: placeholder())
			return
		}

		let displayScale = self.traitCollection.displayScale
		let urlString = media.urlString(fittingPixelWidth: self.bounds.width * displayScale, pixelHeight: self.bounds.height * displayScale, in: collection)
		self.setImage(with: urlString, placeholder: placeholder(), fallbackURLString: urlString == media.url ? nil : media.url)
	}

	/// Loads the image from the given URL string into this image view.
	///
	/// - Parameters:
	///    - urlString: The URL string from where the image should be downloaded.
	///    - placeholder: The placeholder to show until the image is loaded or in case the URL is dead.
	///    - faceDetectionContext: The media kind and CDN URL routed to `FaceDetectionService` on a successful load.
	func setImage(with urlString: String, placeholder: @escaping @autoclosure () -> UIImage, faceDetectionContext: FaceDetectionContext) {
		guard !urlString.isEmpty, let imageURL = URL(string: urlString), !self.isInSizingCell else {
			self.image = placeholder().withRenderingMode(.alwaysOriginal)
			return
		}

		KF.url(imageURL)
			.transition(.fade(0.2))
			.lowDataModeSource(.network(imageURL))
			.onProgress { _, _ in }
			.onSuccess { result in
				#if DEBUG
				FaceDetectionService.shared.process(
					image: result.image,
					mediaURL: faceDetectionContext.mediaURL,
					kind: faceDetectionContext.kind
				)
				#endif
			}
			.onFailure { [weak self] error in
				guard let self, !error.isTaskCancelled, !error.isNotCurrentTask else { return }
				self.image = placeholder().withRenderingMode(.alwaysOriginal)
			}
			.set(to: self)
	}
}
