//
//  UIViewController+Kurozora.swift
//  Kurozora
//
//  Created by Khoren Katklian on 24/04/2018.
//  Copyright © 2018 Kurozora. All rights reserved.
//

import AVKit
import UIKit

// MARK: - View
extension UIViewController {
	// MARK: - Functions
	/// Notifies the view controller that its view is about to be reloaded.
	///
	/// This method is called when there has been a change in the user's sign in status. You can override this method to perform custom tasks associated with displaying the view. For example, you might use this method to change the data presented by the view or style of the view being presented. If you override this method, you must call super at some point in your implementation.
	///
	/// - Tag: UIViewController-viewWillReload
	@objc @MainActor
	func viewWillReload() {}

	/// Notifies the view controller that the app's theme is about to be reloaded.
	///
	/// This method is called when there has been a change in the selected app theme. You can override this method to perform custom tasks associated with re-styling unthemeable views. For example, you might use this method to change the color of the view being presented. If you override this method, you must call super at some point in your implementation.
	///
	/// - Tag: UIViewController-themeWillReload
	@objc @MainActor
	func themeWillReload() {}
}

// MARK: - Present
extension UIViewController {
	// MARK: - Functions
	/// Present an `AVPlayerViewController` for the given video URL.
	///
	/// - Parameter videoURLString: The URL string of the video.
	@MainActor
	func presentVideoViewController(videoURLString: String) {
		let videoURL = URL(string: videoURLString)
		let player = AVPlayer(url: videoURL!)
		let playerViewController = AVPlayerViewController()
		playerViewController.player = player

		self.present(playerViewController, animated: true) {
			guard let player = playerViewController.player else { return }
			player.play()
		}
	}

	/// Present a `UIAlertController` of alert style with a default action button.
	///
	/// - Parameters:
	///    - title: The title of the alert. Use this string to get the user’s attention and communicate the reason for the alert.
	///    - message: Descriptive text that provides additional details about the reason for the alert.
	///    - defaultActionButtonTitle: The text to use for the default button's title. The value you specify should be localized for the user’s current language.
	///    - handler: A block to execute when the user selects the default action. This block has no return value and takes the selected action object as its only parameter.
	///    - actions: Other actions to add to the alert controller.
	///
	/// - Returns: the presented alert controller.
	@discardableResult @MainActor
	func presentAlertController(title: String?, message: String?, defaultActionButtonTitle: String = L10n.okay, handler: ((UIAlertAction) -> Void)? = nil, actions: [UIAlertAction] = []) -> UIAlertController {
		let alertController = UIAlertController(title: title, message: message, preferredStyle: .alert)

		// Add other actions if available.
		for action in actions {
			alertController.addAction(action)
		}

		// Add the default action to the alert controller
		let defaultAction = UIAlertAction(title: defaultActionButtonTitle, style: .cancel, handler: handler)
		alertController.addAction(defaultAction)

		self.present(alertController, animated: true, completion: nil)
		return alertController
	}

	/// Presents an alert asking the user to confirm an action.
	///
	/// - Parameters:
	///    - title: The title of the alert.
	///    - message: The message of the alert.
	///    - actionTitle: The title of the action.
	///    - actionStyle: The style of the action.
	///
	/// - Returns: Whether the user confirmed the action.
	@MainActor
	func presentConfirmation(title: String?, message: String?, actionTitle: String, actionStyle: UIAlertAction.Style = .default) async -> Bool {
		return await withCheckedContinuation { continuation in
			let alertController = self.presentAlertController(title: title, message: message, defaultActionButtonTitle: L10n.cancel) { _ in
				continuation.resume(returning: false)
			}
			alertController.addAction(UIAlertAction(title: actionTitle, style: actionStyle) { _ in
				continuation.resume(returning: true)
			})
		}
	}

	/// Presents an alert asking the user to confirm a destructive action.
	///
	/// - Parameters:
	///    - title: The title of the alert.
	///    - message: The message of the alert.
	///    - destructiveActionTitle: The title of the destructive action.
	///
	/// - Returns: Whether the user confirmed the action.
	@MainActor
	func presentDestructiveConfirmation(title: String?, message: String?, destructiveActionTitle: String) async -> Bool {
		return await self.presentConfirmation(title: title, message: message, actionTitle: destructiveActionTitle, actionStyle: .destructive)
	}

	/// Present a `UIAlertController` of alert style with an activity indicator.
	///
	/// - Parameters:
	///    - title: The title of the alert. Use this string to get the user’s attention and communicate the reason for the alert.
	///    - message: Descriptive text that provides additional details about the reason for the alert.
	///
	/// - Returns: the presented alert controller.
	@discardableResult @MainActor
	func presentActivityAlertController(title: String? = nil, message: String? = nil) -> UIAlertController {
		let alertController = UIAlertController(title: title, message: message, preferredStyle: .alert)

		// Prepare the activity indicator
		let activityIndicator = UIActivityIndicatorView(frame: alertController.view.bounds)
		activityIndicator.style = .large
		activityIndicator.isUserInteractionEnabled = false
		activityIndicator.translatesAutoresizingMaskIntoConstraints = false

		// Add the activity indicator to the alert controller
		alertController.view.addSubview(activityIndicator)

		let xConstraint = NSLayoutConstraint(item: activityIndicator, attribute: .centerX, relatedBy: .equal, toItem: alertController.view, attribute: .centerX, multiplier: 1, constant: 0)
		let yConstraint = NSLayoutConstraint(item: activityIndicator, attribute: .centerY, relatedBy: .equal, toItem: alertController.view, attribute: .centerY, multiplier: 1.6, constant: 0)

		NSLayoutConstraint.activate([xConstraint, yConstraint])
		activityIndicator.isUserInteractionEnabled = false
		activityIndicator.startAnimating()

		if let alertControllerView = alertController.view {
			let height = NSLayoutConstraint(item: alertControllerView, attribute: NSLayoutConstraint.Attribute.height, relatedBy: NSLayoutConstraint.Relation.equal, toItem: nil, attribute: NSLayoutConstraint.Attribute.notAnAttribute, multiplier: 1, constant: 100)
			alertController.view.addConstraint(height)
		}

		activityIndicator.startAnimating()

		self.present(alertController, animated: true, completion: nil)
		return alertController
	}
}

// MARK: - RatingDelete
extension UIViewController {
	/// Present a destructive confirmation alert for deleting the user's rating/review.
	///
	/// - Parameters:
	///    - onConfirm: Called when the user taps the destructive action.
	///    - onCancel: Called when the user dismisses the alert.
	@MainActor
	func confirmDeleteRating(onConfirm: @escaping () -> Void, onCancel: @escaping () -> Void) {
		let alertController = UIAlertController.alert(
			title: L10n.deleteRatingConfirmationTitle,
			message: L10n.deleteRatingConfirmationMessage,
			handler: { _ in onCancel() }
		) { alertController in
			let deleteAction = UIAlertAction(title: L10n.deleteRating, style: .destructive) { _ in
				onConfirm()
			}
			alertController.addAction(deleteAction)
		}

		if (self.navigationController?.visibleViewController as? UIAlertController) == nil {
			self.present(alertController, animated: true, completion: nil)
		}
	}
}

// MARK: - ReviewEditor
extension UIViewController {
	/// Presents the review editor matching the user's rating style.
	///
	/// - Parameters:
	///    - context: The editor's initial state.
	///    - delegate: The receiver of the editor's outcome.
	@MainActor
	func presentReviewEditor(using context: ReviewEditorContext, delegate: (any ReviewEditorCollectionViewControllerDelegate)?) async {
		let ratingCategories = UserSettings.ratingStyle == .detailed
			? (try? await context.kind.ratingCategories()) ?? []
			: []

		let reviewEditorCollectionViewController = ReviewEditorCollectionViewController()
		reviewEditorCollectionViewController.delegate = delegate
		reviewEditorCollectionViewController.kind = context.kind
		reviewEditorCollectionViewController.rating = context.rating
		reviewEditorCollectionViewController.review = context.review
		reviewEditorCollectionViewController.note = context.note
		reviewEditorCollectionViewController.isSpoiler = context.isSpoiler
		reviewEditorCollectionViewController.recommendation = context.recommendation
		reviewEditorCollectionViewController.ratingCategories = ratingCategories

		let navigationController = KNavigationController(rootViewController: reviewEditorCollectionViewController)
		navigationController.presentationController?.delegate = reviewEditorCollectionViewController
		self.present(navigationController, animated: true)
	}
}
