//
//  LibraryEntryProjection+UIKit.swift
//  Kurozora
//
//  Created by Khoren Katklian on 07/12/2026.
//  Copyright © 2026 Kurozora. All rights reserved.
//

import CoreSpotlight
import KurozoraKit
import UIKit

extension LibraryEntryProjection {
	// MARK: - Properties
	/// The webpage URL of the entry's catalog page.
	var webpageURLString: String {
		let identifier = self.slug ?? self.trackableID
		return "https://kurozora.app/\(self.kind.urlPathName)/\(identifier)"
	}

	/// The user activity that opens the entry's details.
	var openDetailUserActivity: NSUserActivity {
		let activityType: ActivityType
		switch self.kind {
		case .shows:
			activityType = .openShow
		case .literatures:
			activityType = .openLiterature
		case .games:
			activityType = .openGame
		}

		let entryTitle = self.title ?? ""
		let userActivity = NSUserActivity(activityType: activityType)
		userActivity.contentAttributeSet = self.contentAttributeSet
		userActivity.title = entryTitle
		try? userActivity.setTypedPayload(["id": KurozoraItemID(self.trackableID)])
		userActivity.requiredUserInfoKeys = ["id"]
		userActivity.suggestedInvocationPhrase = L10n.openTitle(entryTitle)
		userActivity.isEligibleForPrediction = true
		userActivity.isEligibleForSearch = true
		userActivity.isEligibleForHandoff = true
		userActivity.isEligibleForPublicIndexing = true
		userActivity.webpageURL = URL(string: self.webpageURLString)
		userActivity.persistentIdentifier = "\(self.persistentIdentifierPrefix):\(self.trackableID)"
		return userActivity
	}

	/// The metadata that describes the entry to the system.
	private var contentAttributeSet: CSSearchableItemAttributeSet {
		let contentType: UTType
		switch self.kind {
		case .shows:
			contentType = (self.mediaTypeName?.lowercased() == "movie") ? .movie : .audiovisualContent
		case .literatures, .games:
			contentType = .content
		}

		let attributeSet = CSSearchableItemAttributeSet(contentType: contentType)
		attributeSet.title = self.title
		attributeSet.contentDescription = self.tagline
		if let genres = self.genresLocalized, !genres.isEmpty {
			attributeSet.keywords = [self.title, genres].compactMap { $0 }
			attributeSet.genre = genres
		} else if let title = self.title {
			attributeSet.keywords = [title]
		}
		if let urlString = self.poster?.url {
			attributeSet.thumbnailURL = LibraryArtStore.storedFileURL(forURLString: urlString) ?? URL(string: urlString)
		}
		if let score = self.publicRating {
			attributeSet.rating = NSNumber(value: score)
		}
		attributeSet.url = URL(string: self.webpageURLString)
		attributeSet.domainIdentifier = self.persistentIdentifierPrefix
		return attributeSet
	}

	/// The prefix of the identifiers the entry's activities carry.
	private var persistentIdentifierPrefix: String {
		switch self.kind {
		case .shows:
			return "shows"
		case .literatures:
			return "literatures"
		case .games:
			return "games"
		}
	}

	/// The signed-in user's library status for the entry's trackable.
	private var viewerLibraryStatus: LibraryStatus {
		guard let slug = User.current?.attributes.slug else { return .none }
		return LibraryStore.shared.overlay(forTrackableID: self.trackableID, userSlug: slug, kind: self.kind)?.status ?? .none
	}

	// MARK: - Functions
	/// Builds a context-menu configuration for the library entry.
	///
	/// - Parameters:
	///    - viewController: The view controller presenting the context menu.
	///    - userInfo: Additional information about the context menu.
	///    - sourceView: The `UIView` sending the request.
	///    - barButtonItem: The `UIBarButtonItem` sending the request.
	///
	/// - Returns: A `UIContextMenuConfiguration` representing the context menu for the entry.
	///
	/// - NOTE: If both `sourceView` and `barButtonItem` are provided, `sourceView` takes precedence.
	func contextMenuConfiguration(in viewController: UIViewController, userInfo: [AnyHashable: Any]?, sourceView: UIView?, barButtonItem: UIBarButtonItem?) -> UIContextMenuConfiguration? {
		let identifier = userInfo?["indexPath"] as? NSCopying
		let itemID = KurozoraItemID(self.trackableID)
		let kind = self.kind

		return UIContextMenuConfiguration(identifier: identifier, previewProvider: {
			switch kind {
			case .shows:
				return ShowDetailsCollectionViewController()(with: itemID)
			case .literatures:
				return LiteratureDetailsCollectionViewController()(with: itemID)
			case .games:
				return GameDetailsCollectionViewController()(with: itemID)
			}
		}) { _ in
			self.makeContextMenu(in: viewController, sourceView: sourceView, barButtonItem: barButtonItem)
		}
	}

	/// Builds the context menu shown for the library entry.
	///
	/// - Parameters:
	///    - viewController: The view controller presenting the context menu.
	///    - sourceView: The `UIView` sending the request.
	///    - barButtonItem: The `UIBarButtonItem` sending the request.
	///
	/// - Returns: A `UIMenu` representing the context menu for the entry.
	///
	/// - NOTE: If both `sourceView` and `barButtonItem` are provided, `sourceView` takes precedence.
	func makeContextMenu(in viewController: UIViewController, sourceView: UIView?, barButtonItem: UIBarButtonItem?) -> UIMenu {
		var menuElements: [UIMenuElement] = []
		let viewerLibraryStatus = self.viewerLibraryStatus

		if User.isSignedIn {
			menuElements.append(self.addToLibrary(currentStatus: viewerLibraryStatus))
		}

		let copyTitleAction = UIAction(title: L10n.copyTitle, image: UIImage(systemName: "document.on.document.fill")) { _ in
			UIPasteboard.general.string = self.title
		}
		let copyLinkAction = UIAction(title: L10n.copyLink, image: UIImage(systemName: "document.on.document.fill")) { _ in
			UIPasteboard.general.string = self.webpageURLString
		}
		let copyMenu = UIMenu(title: L10n.copy, image: UIImage(systemName: "doc.on.doc.fill"), children: [copyTitleAction, copyLinkAction])

		let shareAction = UIAction(title: L10n.share, image: UIImage(systemName: "square.and.arrow.up.fill")) { _ in
			self.openShareSheet(on: viewController, sourceView: sourceView, barButtonItem: barButtonItem)
		}

		let shareMenu = UIMenu(title: "", options: .displayInline, children: [copyMenu, shareAction])
		menuElements.append(shareMenu)

		if User.isSignedIn, viewerLibraryStatus != .none {
			let removeFromLibraryAction = UIAction(title: L10n.removeFromLibrary, image: UIImage(systemName: "minus.circle"), attributes: .destructive) { _ in
				Task {
					let isSignedIn = await WorkflowController.shared.isSignedIn()
					guard isSignedIn else { return }
					await self.removeFromLibrary()
				}
			}
			let subMenu = UIMenu(title: "", options: .displayInline, children: [removeFromLibraryAction])
			menuElements.append(subMenu)
		}

		return UIMenu(title: "", children: menuElements)
	}

	/// Presents the share sheet for the library entry.
	///
	/// - Parameters:
	///    - viewController: The view controller presenting the share sheet.
	///    - sourceView: The `UIView` sending the request.
	///    - barButtonItem: The `UIBarButtonItem` sending the request.
	///
	/// - NOTE: If both `sourceView` and `barButtonItem` are provided, `sourceView` takes precedence.
	func openShareSheet(on viewController: UIViewController? = UIApplication.topViewController, sourceView: UIView?, barButtonItem: UIBarButtonItem?) {
		let entryTitle = self.title ?? ""
		var activityItems: [Any] = []
		activityItems.append(self.webpageURLString)
		switch self.kind {
		case .shows:
			activityItems.append(L10n.shareShow(entryTitle))
		case .literatures:
			activityItems.append(L10n.shareLiterature(entryTitle))
		case .games:
			activityItems.append(L10n.shareGame(entryTitle))
		}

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

	/// Builds the menu that sets the signed-in user's library status for the entry's trackable.
	///
	/// - Parameter currentStatus: The signed-in user's current library status for the trackable.
	///
	/// - Returns: The status menu.
	private func addToLibrary(currentStatus: LibraryStatus) -> UIMenu {
		let addToLibraryMenuTitle = currentStatus == .none ? L10n.addToLibrary : L10n.updateLibraryStatus
		let addToLibraryMenuImage = currentStatus == .none ? UIImage(systemName: "plus") : UIImage(systemName: "arrow.left.arrow.right")

		let menuElements: [UIMenuElement] = LibraryStatus.all.map { actionLibraryStatus in
			let actionTitle: String
			switch self.kind {
			case .shows:
				actionTitle = actionLibraryStatus.showStringValue
			case .literatures:
				actionTitle = actionLibraryStatus.literatureStringValue
			case .games:
				actionTitle = actionLibraryStatus.gameStringValue
			}

			return UIAction(title: actionTitle, image: currentStatus == actionLibraryStatus ? UIImage(systemName: "checkmark") : nil) { _ in
				Task {
					let isSignedIn = await WorkflowController.shared.isSignedIn()
					guard isSignedIn else { return }
					await self.addToLibrary(status: actionLibraryStatus)
				}
			}
		}

		return UIMenu(title: addToLibraryMenuTitle, image: addToLibraryMenuImage, children: menuElements)
	}

	/// Adds the entry's trackable to the signed-in user's library with the given status.
	///
	/// - Parameter status: The library status to assign.
	private func addToLibrary(status: LibraryStatus) async {
		guard let slug = User.current?.attributes.slug else { return }

		await LibraryOutbox.shared.enqueueSetStatus(status, trackableID: self.trackableID, userSlug: slug, kind: self.kind, seed: LibraryOutboxSeed(projection: self))
		ReviewManager.shared.requestReview(for: .itemAddedToLibrary(status: status))
	}

	/// Removes the entry's trackable from the signed-in user's library.
	private func removeFromLibrary() async {
		guard let slug = User.current?.attributes.slug else { return }
		await LibraryOutbox.shared.enqueueRemove(trackableID: self.trackableID, userSlug: slug, kind: self.kind)
	}
}

// MARK: - LibraryOutboxSeed
extension LibraryOutboxSeed {
	/// Builds the display snapshot for a library entry projection being added to the library.
	///
	/// - Parameter projection: The projection the snapshot describes.
	init(projection: LibraryEntryProjection) {
		self.init(
			title: projection.title,
			sortTitle: projection.sortTitle,
			tagline: projection.tagline,
			poster: projection.poster,
			banner: projection.banner,
			genresLocalized: projection.genresLocalized,
			statusName: projection.statusName,
			airingDate: projection.airingDate,
			durationCount: projection.durationCount,
			mediaTypeName: projection.mediaTypeName,
			popularityRank: projection.popularityRank,
			publicRating: projection.publicRating,
			slug: projection.slug
		)
	}
}
