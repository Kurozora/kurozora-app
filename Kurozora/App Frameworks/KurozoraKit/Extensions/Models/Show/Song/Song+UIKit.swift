//
//  Song+UIKit.swift
//  Kurozora
//
//  Created by Khoren Katklian on 26/11/2022.
//  Copyright © 2022 Kurozora. All rights reserved.
//

import KurozoraKit
import MusicKit
import UIKit

@MainActor extension KKSong {
	/// The webpage URL of the song.
	var webpageURLString: String {
		return "https://kurozora.app/songs/\(self.id)"
	}

	/// Create a context menu configuration for the song.
	///
	/// - Parameters:
	///    - viewController: The view controller presenting the context menu.
	///    - userInfo: Additional information about the context menu.
	///    - sourceView: The `UIView` sending the request.
	///    - barButtonItem: The `UIBarButtonItem` sending the request.
	///
	/// - Returns: A `UIContextMenuConfiguration` representing the context menu for the song.
	///
	/// - NOTE: If both `sourceView` and `barButtonItem` are provided, `sourceView` will take precedence.
	func contextMenuConfiguration(in viewController: UIViewController, userInfo: [AnyHashable: Any]?, sourceView: UIView?, barButtonItem: UIBarButtonItem?) -> UIContextMenuConfiguration? {
		let identifier = userInfo?["indexPath"] as? NSCopying

		return UIContextMenuConfiguration(identifier: identifier, previewProvider: {
			SongDetailsCollectionViewController()(with: self.id)
		}) { _ in
			self.makeContextMenu(in: viewController, userInfo: userInfo, sourceView: sourceView, barButtonItem: barButtonItem)
		}
	}

	/// Create a context menu for the song.
	///
	/// - Parameters:
	///    - viewController: The view controller presenting the context menu.
	///    - userInfo: Additional information about the context menu.
	///    - sourceView: The `UIView` sending the request.
	///    - barButtonItem: The `UIBarButtonItem` sending the request.
	///
	/// - Returns: A `UIMenu` representing the context menu for the song.
	///
	/// - NOTE: If both `sourceView` and `barButtonItem` are provided, `sourceView` will take precedence.
	func makeContextMenu(in viewController: UIViewController, userInfo: [AnyHashable: Any]?, sourceView: UIView?, barButtonItem: UIBarButtonItem?) -> UIMenu {
		var menuElements: [UIMenuElement] = []

		// Create "Play" element
		if let song = userInfo?["song"] as? MKSong {
			let isPlaying = MusicManager.shared.currentSong == song && MusicManager.shared.isPlaying
			let title = isPlaying ? "Pause" : "Play"
			let image = isPlaying ? UIImage(systemName: "pause.fill") : UIImage(systemName: "play.fill")
			let playAction = UIAction(title: title, image: image) { _ in
				self.playSong(song: song)
			}
			menuElements.append(playAction)
		}

		if MusicManager.shared.hasAMSubscription {
			var addElements: [UIMenuElement] = []
			// Create "Add to Apple Music" element
			if let song = userInfo?["song"] as? MKSong {
				let title = song.isInLibrary ? L10n.inAppleMusicLibrary : L10n.addToAppleMusic
				let image = song.isInLibrary ? UIImage(systemName: "checkmark") : UIImage(systemName: "plus")
				let addAction = UIAction(title: title, image: image) { _ in
					if song.isInLibrary {
						Task { @MainActor in
							self.showRemoveFromLibraryAlert(for: song, on: viewController)
						}
					} else {
						Task {
							_ = await self.addToLibrary(song: song)
						}
					}
				}
				addElements.append(addAction)
			}
			menuElements.append(UIMenu(title: "", options: .displayInline, children: addElements))
		}

		var navigationElements: [UIMenuElement] = []
		// Create "Go to Song" element
		let isOnSongDetails = (viewController as? SongDetailsCollectionViewController)?.songIdentity?.id == self.id

		if !isOnSongDetails {
			let songID = self.id
			let goToSongAction = UIAction(title: L10n.goToSong, image: UIImage(systemName: "music.note")) { _ in
				viewController.show(SongDetailsCollectionViewController()(with: songID), sender: nil)
			}
			navigationElements.append(goToSongAction)
		}

		var viewOnElements: [UIMenuElement] = []
		// Create "View on Amazon Music" element
		if let amazonID = self.attributes.amazonID, let amazonMusicLink = URL.amazonMusicURL(amazonID: amazonID) {
			let amazonMusicAction = UIAction(title: L10n.viewOnAmazonMusic, image: .Symbols.musicSmileCircleFill) { _ in
				UIApplication.shared.kOpen(amazonMusicLink)
			}
			viewOnElements.append(amazonMusicAction)
		}

		// Create "View on Apple Music" element
		if let song = userInfo?["song"] as? MKSong,
		   let appleMusicLink = song.song.url {
			let amAction = UIAction(title: L10n.viewOnAppleMusic, image: .Symbols.musicNoteCircleFill) { _ in
				UIApplication.shared.kOpen(appleMusicLink)
			}
			viewOnElements.append(amAction)
		}

		// Create "View on Deezer" element
		if let deezerID = self.attributes.deezerID, let deezerLink = URL.deezerURL(deezerID: deezerID) {
			let deezerAction = UIAction(title: L10n.viewOnDeezer, image: .Symbols.musicWaveformCircleFill) { _ in
				UIApplication.shared.kOpen(deezerLink)
			}
			viewOnElements.append(deezerAction)
		}

		// Create "View on Spotify" element
		if let spotifyID = self.attributes.spotifyID, let spotifyLink = URL.spotifyURL(spotifyID: spotifyID) {
			let spotifyAction = UIAction(title: L10n.viewOnSpotify, image: .Symbols.wave3UpCircleFill) { _ in
				UIApplication.shared.kOpen(spotifyLink)
			}
			viewOnElements.append(spotifyAction)
		}

		// Create "View on YouTube Music" element
		if let youtubeID = self.attributes.youtubeID, let youtubeLink = URL.youtubeURL(youtubeID: youtubeID) {
			let spotifyAction = UIAction(title: L10n.viewOnYouTube, image: .Symbols.playCircleCircleFill) { _ in
				UIApplication.shared.kOpen(youtubeLink)
			}
			viewOnElements.append(spotifyAction)
		}

		if !viewOnElements.isEmpty {
			navigationElements.append(UIMenu(title: L10n.viewOn, image: UIImage(systemName: "arrow.up.forward"), children: viewOnElements))
		}

		if !navigationElements.isEmpty {
			menuElements.append(UIMenu(title: "", options: .displayInline, children: navigationElements))
		}

		// Create "share" menu
		var shareMenuChildren: [UIMenuElement] = []

		// Create "copy" action
		let copyTitleAction = UIAction(title: L10n.copyTitle, image: UIImage(systemName: "document.on.document.fill")) { _ in
			UIPasteboard.general.string = self.attributes.title
		}
		let copyLinkAction = UIAction(title: L10n.copyLink, image: UIImage(systemName: "document.on.document.fill")) { _ in
			UIPasteboard.general.string = self.webpageURLString
		}
		let copyMenu = UIMenu(title: L10n.copy, image: UIImage(systemName: "doc.on.doc.fill"), children: [copyTitleAction, copyLinkAction])

		// Create "share" action
		let shareAction = UIAction(title: L10n.share, image: UIImage(systemName: "square.and.arrow.up.fill")) { _ in
			self.openShareSheet(on: viewController, sourceView: sourceView, barButtonItem: barButtonItem)
		}
		shareMenuChildren.append(copyMenu)
		shareMenuChildren.append(shareAction)

		let shareMenu = UIMenu(title: "", options: .displayInline, children: shareMenuChildren)
		menuElements.append(shareMenu)

		if let suggestEditMenu = ContributionEntryKind.song.suggestEditMenu(entryID: self.id, in: viewController) {
			menuElements.append(suggestEditMenu)
		}

		// Create and return a UIMenu with the share action
		return UIMenu(title: "", children: menuElements)
	}

	/// Present share sheet for the song.
	///
	/// Make sure to send either the view or the bar button item that's sending the request.
	///
	/// - Parameters:
	///    - viewController: The view controller presenting the share sheet.
	///    - sourceView: The `UIView` sending the request.
	///    - barButtonItem: The `UIBarButtonItem` sending the request.
	///
	/// - NOTE: If both `sourceView` and `barButtonItem` are provided, `sourceView` will take precedence.
	func openShareSheet(on viewController: UIViewController? = UIApplication.topViewController, sourceView: UIView?, barButtonItem: UIBarButtonItem?) {
		var activityItems: [Any] = []
		activityItems.append(self.webpageURLString)
		activityItems.append(L10n.shareSong(self.attributes.title, self.attributes.artist))

		let activityViewController = UIActivityViewController(activityItems: activityItems, applicationActivities: [])

		if let popoverController = activityViewController.popoverPresentationController {
			if let sourceView = sourceView {
				popoverController.sourceView = sourceView
				popoverController.sourceRect = sourceView.frame
			} else {
				popoverController.barButtonItem = barButtonItem
			}
		}

		viewController?.present(activityViewController, animated: true, completion: nil)
	}

	/// Plays the song, resolving its Apple Music catalog entry first.
	func play() {
		guard let appleMusicID = self.attributes.amID else { return }

		Task {
			guard let song = await MusicManager.shared.getSong(for: appleMusicID) else { return }
			MusicManager.shared.play(song: song, kkSong: self)
		}
	}

	/// Play the given song.
	///
	/// - Parameters:
	///    - song: The song to play.
	func playSong(song: MKSong) {
		MusicManager.shared.play(song: song, playButton: nil, kkSong: self)
	}

	/// Rate the song with the given rating.
	///
	/// - Parameters:
	///    - rating: The rating given by the user.
	///    - description: The review given by the user.
	///
	/// - Returns: the rating applied to the song if rated successfully.
	func rate(using rating: Double, description: String?) async throws(APIError) -> Double? {
		let songIdentity = SongIdentity(id: self.id)

		do {
			_ = try await KService.rate(songIdentity, score: rating).description(description).response()

			return rating
		} catch let error as APIError {
			print(error.localizedDescription)
			throw error
		} catch {
			print(error.localizedDescription)
			return nil
		}
	}

	/// Delete the user's rating and review for this song.
	///
	/// - Returns: `true` if the backend accepted the deletion.
	func deleteRating() async throws(APIError) -> Bool {
		let songIdentity = SongIdentity(id: self.id)

		do {
			// The identity lets the open lists drop that one row.
			if let reviewIdentity = try await KService.deleteRating(songIdentity).response().data.first {
				NotificationCenter.default.post(name: .KReviewDidDelete, object: nil, userInfo: ["reviewID": reviewIdentity.id])
			}

			return true
		} catch let error as APIError {
			print(error.localizedDescription)
			throw error
		} catch {
			print(error.localizedDescription)
			return false
		}
	}

	/// Add song to Apple Music Library.
	///
	/// - Parameters:
	///    - song: The song to add.
	func addToLibrary(song: MKSong) async -> Bool {
		return await MusicManager.shared.add(song: song)
	}

	/// Present an alert to the user that the song cannot be removed from the library.
	///
	/// - Parameters:
	///   - viewController: The view controller to present the alert on.
	@MainActor
	private func showRemoveFromLibraryAlert(for song: MKSong, on viewController: UIViewController?) {
		var actions: [UIAlertAction] = []

		// Add "Open Apple Music Library" action
		actions.append(UIAlertAction(title: L10n.openAppleMusicLibrary, style: .default, handler: { _ in
			guard let url = URL(string: "music://music.apple.com/library") else { return }
			UIApplication.shared.kOpen(nil, deepLink: url)
		}))

		viewController?.presentAlertController(title: L10n.howToRemove, message: L10n.songRemovalMessage, actions: actions)
	}
}
