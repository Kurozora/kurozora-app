//
//  CatalogEditorViewController+Images.swift
//  Kurozora
//
//  Created by Khoren Katklian on 16/12/2026.
//  Copyright © 2026 Kurozora. All rights reserved.
//

import KurozoraKit
import PhotosUI
import UIKit

// MARK: - Images
extension CatalogEditorViewController {
	/// The largest image file the website accepts, in bytes.
	private var maximumImageSize: Int {
		return 5 * 1024 * 1024
	}

	/// The part of an upload's progress bar that fills while the image is sent.
	private var sentImageProgressShare: Double {
		return 0.95
	}

	/// Opens the photo picker for an image list.
	///
	/// - Parameter key: The key of the image list.
	func openPhotoPicker(for key: String) {
		var configuration = PHPickerConfiguration(photoLibrary: .shared())
		configuration.filter = .images
		configuration.selectionLimit = self.remainingUploadCount(of: key)
		configuration.preferredAssetRepresentationMode = .current

		let pickerViewController = PHPickerViewController(configuration: configuration)
		pickerViewController.delegate = self
		self.imagePickerKey = key
		self.present(pickerViewController, animated: true)
	}

	/// Uploads images one after another so the changes can add them to an image list.
	///
	/// - Parameters:
	///    - images: The images to upload.
	///    - key: The key of the image list.
	func uploadImages(_ images: [UIImage], to key: String) {
		let uploads = images.prefix(self.remainingUploadCount(of: key)).map { CatalogEditorImageUpload(image: $0) }

		guard !uploads.isEmpty, !self.isUploadingImages(to: key) else { return }

		self.changeRows(of: key) {
			self.imageUploads[key] = uploads
		}

		self.imageUploadTasks[key] = Task { [weak self] in
			await self?.stageImages(uploads, in: key)
		}
	}

	/// Stops the uploads and deletes the uploaded images the changes didn't send.
	func discardImageUploads() {
		self.imageUploadTasks.values.forEach { $0.cancel() }
		self.imageUploadTasks = [:]

		guard let entryID = self.entryID else { return }

		let kind = self.kind
		let stagedUUIDs = self.stagedImageUUIDs.values.flatMap { $0 }

		Task {
			for uuid in stagedUUIDs {
				_ = try? await KService.removeStagedEditImage(of: kind, entryID: entryID, uuid: uuid).response()
			}
		}
	}

	/// Deletes an uploaded image the changes won't send.
	///
	/// - Parameter uuid: The identifier of the uploaded image.
	func removeStagedImage(_ uuid: String) {
		guard let entryID = self.entryID else { return }

		let kind = self.kind

		Task {
			_ = try? await KService.removeStagedEditImage(of: kind, entryID: entryID, uuid: uuid).response()
		}
	}

	/// Stages images on the server one after another.
	///
	/// - Parameters:
	///    - uploads: The uploads of the images.
	///    - key: The key of the image list.
	private func stageImages(_ uploads: [CatalogEditorImageUpload], in key: String) async {
		guard
			let entryID = self.entryID,
			let collectionName = key.split(separator: ".").last,
			let collection = MediaCollection(rawValue: String(collectionName))
		else {
			self.cancelImageUploads(to: key)
			return
		}

		let maximumSize = self.fields[key]?.maximumImageSize.map { CGSize(width: $0.width, height: $0.height) }
		let maximumByteCount = self.maximumImageSize

		for upload in uploads {
			let uploadID = upload.id

			guard !Task.isCancelled else { return }

			let encodedImage = await Task.detached(priority: .userInitiated) {
				upload.encoded(fitting: maximumSize, maximumByteCount: maximumByteCount)
			}.value

			guard let encodedImage else {
				self.changeRows(of: key) {
					self.imageUploads[key]?.removeAll { $0.id == uploadID }
				}
				continue
			}

			do {
				let stagedImage = try await KService.stageEditImage(of: self.kind, entryID: entryID, collection: collection, imageData: encodedImage.data, mimeType: encodedImage.mimeType)
					.onProgress { [weak self] progress in
						guard let self = self else { return }
						self.setProgress(progress * self.sentImageProgressShare, ofUpload: uploadID, in: key)
					}
					.response().data.first

				guard !Task.isCancelled else {
					if let stagedImage {
						self.removeStagedImage(stagedImage.uuid)
					}
					return
				}

				self.setProgress(1.0, ofUpload: uploadID, in: key)
				try? await Task.sleep(nanoseconds: 250_000_000)

				self.changeRowsInPlace(of: key) {
					self.imageUploads[key]?.removeAll { $0.id == uploadID }

					if let stagedImage {
						self.imageDetails[key, default: [:]][stagedImage.uuid] = stagedImage
						self.stagedImageUUIDs[key, default: []].append(stagedImage.uuid)
						self.uploadedImageThumbnails[stagedImage.uuid] = upload.thumbnail
					}
				}
			} catch let error as APIError {
				guard !Task.isCancelled else { return }
				self.cancelImageUploads(to: key)
				self.presentAlertController(title: L10n.error, message: error.message)
				return
			} catch {
				guard !Task.isCancelled else { return }
				self.cancelImageUploads(to: key)
				self.presentAlertController(title: L10n.error, message: error.localizedDescription)
				return
			}
		}

		self.imageUploadTasks[key] = nil
	}

	/// Removes the rows of the images still waiting to upload to an image list.
	///
	/// - Parameter key: The key of the image list.
	private func cancelImageUploads(to key: String) {
		self.imageUploadTasks[key] = nil
		self.changeRows(of: key) {
			self.imageUploads[key] = nil
		}
	}

	/// Shows how much of an upload was sent.
	///
	/// - Parameters:
	///    - progress: The fraction of the image sent.
	///    - id: The identifier of the upload.
	///    - key: The key of the image list.
	private func setProgress(_ progress: Double, ofUpload id: UUID, in key: String) {
		guard let index = self.imageUploads[key]?.firstIndex(where: { $0.id == id }) else { return }

		self.imageUploads[key]?[index].progress = progress

		guard
			let section = self.section(of: key),
			let row = self.rows(inSection: section).firstIndex(of: .imageUpload(key, id)),
			let cell = self.tableView.cellForRow(at: IndexPath(row: row, section: section)) as? CatalogEditorImageCell
		else { return }

		cell.setProgress(Float(progress), animated: true)
	}

	/// Whether images are uploading to an image list.
	///
	/// - Parameter key: The key of the image list.
	///
	/// - Returns: `true` while an image of the list uploads.
	func isUploadingImages(to key: String) -> Bool {
		return !(self.imageUploads[key] ?? []).isEmpty
	}

	/// The image list and image at a row, when the image can be moved.
	///
	/// - Parameter indexPath: The index path of the row.
	///
	/// - Returns: The key of the image list and the identifier of the image.
	func movableImage(at indexPath: IndexPath) -> (key: String, uuid: String)? {
		guard let (row, _) = self.row(at: indexPath) else { return nil }

		switch row {
		case .image(let key, let uuid):
			let isFixed = (self.stagedImageUUIDs[key] ?? []).contains(uuid) || (self.removedImageUUIDs[key] ?? []).contains(uuid)
			return isFixed ? nil : (key: key, uuid: uuid)
		default:
			return nil
		}
	}

	/// The image list that takes images dropped on a row.
	///
	/// - Parameter indexPath: The index path of the row.
	///
	/// - Returns: The key of the image list.
	func droppableImageListKey(at indexPath: IndexPath) -> String? {
		guard
			self.entryID != nil,
			let (row, field) = self.row(at: indexPath),
			field.kind == .images,
			!self.isUploadingImages(to: row.fieldKey),
			self.remainingUploadCount(of: row.fieldKey) > 0
		else { return nil }

		return row.fieldKey
	}

	/// The number of images an image list can still upload.
	///
	/// - Parameter key: The key of the image list.
	///
	/// - Returns: The number of images.
	func remainingUploadCount(of key: String) -> Int {
		return max(self.imageUploadLimit - (self.stagedImageUUIDs[key] ?? []).count, 0)
	}

	/// The look of an image row while it's lifted or dropped.
	///
	/// - Parameter indexPath: The index path of the row.
	///
	/// - Returns: The preview parameters of the row.
	func imageRowPreviewParameters(at indexPath: IndexPath) -> UIDragPreviewParameters? {
		guard let cell = self.tableView.cellForRow(at: indexPath) else { return nil }

		let parameters = UIDragPreviewParameters()
		parameters.visiblePath = UIBezierPath(roundedRect: cell.bounds, cornerRadius: 10.0)
		parameters.backgroundColor = KThemePicker.tableViewCellBackgroundColor.colorValue
		return parameters
	}
}

// MARK: - PHPickerViewControllerDelegate
extension CatalogEditorViewController: PHPickerViewControllerDelegate {
	func picker(_ picker: PHPickerViewController, didFinishPicking results: [PHPickerResult]) {
		picker.dismiss(animated: true)

		guard let key = self.imagePickerKey else { return }

		let itemProviders = results.map(\.itemProvider).filter { $0.canLoadObject(ofClass: UIImage.self) }

		Task { [weak self] in
			var images: [UIImage] = []

			do {
				for itemProvider in itemProviders {
					guard let image = try await itemProvider.loadImage() else { continue }
					images.append(image)
				}
			} catch {
				self?.presentAlertController(title: L10n.error, message: error.localizedDescription)
				return
			}

			self?.uploadImages(images, to: key)
		}
	}
}

// MARK: - UITableViewDragDelegate
extension CatalogEditorViewController: UITableViewDragDelegate {
	func tableView(_ tableView: UITableView, itemsForBeginning session: UIDragSession, at indexPath: IndexPath) -> [UIDragItem] {
		guard let movableImage = self.movableImage(at: indexPath) else { return [] }

		let dragItem = UIDragItem(itemProvider: NSItemProvider())
		dragItem.localObject = movableImage.uuid
		return [dragItem]
	}

	func tableView(_ tableView: UITableView, dragPreviewParametersForRowAt indexPath: IndexPath) -> UIDragPreviewParameters? {
		return self.imageRowPreviewParameters(at: indexPath)
	}
}

// MARK: - UITableViewDropDelegate
extension CatalogEditorViewController: UITableViewDropDelegate {
	func tableView(_ tableView: UITableView, canHandle session: UIDropSession) -> Bool {
		return session.localDragSession != nil || session.canLoadObjects(ofClass: UIImage.self)
	}

	func tableView(_ tableView: UITableView, dropSessionDidUpdate session: UIDropSession, withDestinationIndexPath destinationIndexPath: IndexPath?) -> UITableViewDropProposal {
		guard let destinationIndexPath else { return UITableViewDropProposal(operation: .forbidden) }

		guard let localDragSession = session.localDragSession else {
			let canUpload = self.droppableImageListKey(at: destinationIndexPath) != nil
			return UITableViewDropProposal(operation: canUpload ? .copy : .forbidden)
		}

		guard
			let draggedUUID = localDragSession.items.first?.localObject as? String,
			let destinationImage = self.movableImage(at: destinationIndexPath),
			self.shownImageUUIDs(of: destinationImage.key).contains(draggedUUID)
		else { return UITableViewDropProposal(operation: .forbidden) }

		return UITableViewDropProposal(operation: .move, intent: .insertAtDestinationIndexPath)
	}

	func tableView(_ tableView: UITableView, performDropWith coordinator: UITableViewDropCoordinator) {
		guard
			coordinator.session.localDragSession == nil,
			let destinationIndexPath = coordinator.destinationIndexPath,
			let key = self.droppableImageListKey(at: destinationIndexPath)
		else { return }

		coordinator.session.loadObjects(ofClass: UIImage.self) { [weak self] objects in
			guard let self = self else { return }
			self.uploadImages(objects.compactMap { $0 as? UIImage }, to: key)
		}
	}

	func tableView(_ tableView: UITableView, dropPreviewParametersForRowAt indexPath: IndexPath) -> UIDragPreviewParameters? {
		return self.imageRowPreviewParameters(at: indexPath)
	}
}

// MARK: - Moving Rows
extension CatalogEditorViewController {
	override func tableView(_ tableView: UITableView, canMoveRowAt indexPath: IndexPath) -> Bool {
		return self.movableImage(at: indexPath) != nil
	}

	override func tableView(_ tableView: UITableView, moveRowAt sourceIndexPath: IndexPath, to destinationIndexPath: IndexPath) {
		guard
			let movedImage = self.movableImage(at: sourceIndexPath),
			let firstImageRow = self.rows(inSection: sourceIndexPath.section).firstIndex(of: .image(movedImage.key, self.listedImageUUIDs(of: movedImage.key).first ?? ""))
		else { return }

		let stagedUUIDs = self.stagedImageUUIDs[movedImage.key] ?? []
		var savedUUIDs = self.listedImageUUIDs(of: movedImage.key).filter { !stagedUUIDs.contains($0) }
		savedUUIDs.removeAll { $0 == movedImage.uuid }

		let destinationIndex = min(max(destinationIndexPath.row - firstImageRow, 0), savedUUIDs.count)
		let nextUUID = savedUUIDs.indices.contains(destinationIndex) ? savedUUIDs[destinationIndex] : nil
		self.moveImage(movedImage.uuid, before: nextUUID, in: movedImage.key)
	}
}
