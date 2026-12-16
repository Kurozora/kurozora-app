//
//  NSItemProvider+Kurozora.swift
//  Kurozora
//
//  Created by Khoren Katklian on 16/12/2026.
//  Copyright © 2026 Kurozora. All rights reserved.
//

import UIKit

extension NSItemProvider {
	/// Loads the image the item provider holds.
	///
	/// - Returns: The image.
	///
	/// - Throws: The error of the item provider when the image can't load.
	func loadImage() async throws -> UIImage? {
		return try await withCheckedThrowingContinuation { continuation in
			self.loadObject(ofClass: UIImage.self) { object, error in
				if let error {
					continuation.resume(throwing: error)
				} else {
					continuation.resume(returning: object as? UIImage)
				}
			}
		}
	}
}
