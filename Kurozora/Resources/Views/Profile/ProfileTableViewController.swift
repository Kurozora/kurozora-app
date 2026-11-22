//
//  ProfileTableViewController.swift
//  Kurozora
//
//  Created by Khoren Katklian on 14/05/2018.
//  Copyright © 2018 Kurozora. All rights reserved.
//

import Kingfisher
import KurozoraKit
import UIKit

class ProfileTableViewController: KTableViewController, TypedSegueHandling {
	// MARK: - Enums
	enum SegueIdentifiers: String, SegueIdentifier {
		case achievementsSegue
		case reputationLeaderboardSegue
		case followingSegue
		case followersSegue
		case userReviewsListSegue
		case feedMessageDetailsSegue
		case editProfileSegue
	}

	// MARK: - Views
	private var postMessageButton: UIBarButtonItem!
	private var moreBarButtonItem: UIBarButtonItem!

	private let profileHeaderView = ProfileTableHeaderView()

	var sidebarBottomProfileView: KSidebarBottomProfileView?

	// MARK: - Properties
	private var pendingLayoutUpdate: DispatchWorkItem?
	private var statusObserver: Task<Void, Never>?

	var heightCache: [IndexPath: CGFloat] = [:]
	var userIdentity: UserIdentity?
	var user: User! = User.current {
		didSet {
			self._prefersActivityIndicatorHidden = true
			self.userIdentity = UserIdentity(id: self.user.id)

			self._prefersActivityIndicatorHidden = true
			#if targetEnvironment(macCatalyst)
			self.touchBar = nil
			#endif

			#if DEBUG
			#if !targetEnvironment(macCatalyst)
			self.refreshControl?.endRefreshing()
			#endif
			#endif
		}
	}

	var feedMessages: [FeedMessage] = []

	var revealBlockedPosts: Bool = false
	var hasCompletedInitialFeedFetch: Bool = false
	/// Whether the blocked-by banner should currently render above the posts section.
	///
	/// Mutually exclusive with the opt-in placeholder: when the auth user has also blocked
	/// this profile's user, the banner is deferred until the auth user reveals the posts.
	private var shouldShowBlockedByBanner: Bool {
		guard self.hasCompletedInitialFeedFetch else { return false }
		guard self.user?.attributes.isBlockedBy == true else { return false }

		if self.user?.attributes.blockStatus == .blocked, !self.revealBlockedPosts {
			return false
		}
		return true
	}

	/// Whether the blocked opt-in placeholder should currently render in the posts section.
	private var shouldShowBlockedOptIn: Bool {
		guard self.hasCompletedInitialFeedFetch else { return false }
		return self.user?.attributes.blockStatus == .blocked && !self.revealBlockedPosts
	}

	weak var mediaViewerDelegate: MediaViewerViewDelegate?

	/// The next page url of the pagination.
	var nextPageCursor: PageCursor?

	/// Whether a fetch request is currently in progress.
	var isRequestInProgress: Bool = false

	// Activity indicator
	var _prefersActivityIndicatorHidden = false {
		didSet {
			self.setNeedsActivityIndicatorAppearanceUpdate()
		}
	}

	override var prefersActivityIndicatorHidden: Bool {
		return self._prefersActivityIndicatorHidden
	}

	// MARK: - Initializers
	init() {
		super.init(style: .plain)
	}

	@available(*, unavailable)
	required init?(coder: NSCoder) {
		fatalError("init(coder:) has not been implemented")
	}

	isolated deinit {
		self.statusObserver?.cancel()
	}

	/// Initialize a new instance of ProfileTableViewController with the given user id.
	///
	/// - Parameter userID: The user id to use when initializing the view.
	///
	/// - Returns: an initialized instance of ProfileTableViewController.
	func callAsFunction(with userID: KurozoraItemID) -> ProfileTableViewController {
		let profileTableViewController = ProfileTableViewController()
		profileTableViewController.userIdentity = UserIdentity(id: userID)
		return profileTableViewController
	}

	/// Initialize a new instance of ProfileTableViewController with the given user object.
	///
	/// - Parameter user: The `User` object to use when initializing the view controller.
	///
	/// - Returns: an initialized instance of ProfileTableViewController.
	func callAsFunction(with user: User) -> ProfileTableViewController {
		let profileTableViewController = ProfileTableViewController()
		profileTableViewController.user = user
		return profileTableViewController
	}

	// MARK: - View
	override func viewWillReload() {
		super.viewWillReload()

		self.handleRefreshControl()
	}

	override func viewDidLoad() {
		super.viewDidLoad()
		NotificationCenter.default.addObserver(self, selector: #selector(self.updateFeedMessageTranslation(_:)), name: .KTranslationDidUpdate, object: nil)

		// Setup refresh control
		#if !targetEnvironment(macCatalyst)
		self.refreshControl?.attributedTitle = NSAttributedString(string: L10n.pullToRefreshItems(L10n.profileDetails.lowercased(with: Locale.current)))
		#endif

		if self.userIdentity == nil, let user = self.user {
			self.userIdentity = UserIdentity(id: user.id)
		}

		self.mediaViewerDelegate = self
		self.profileHeaderView.delegate = self
		self.profileHeaderView.bioTextViewDelegate = self
		self.tableView.setTableHeaderView(headerView: self.profileHeaderView)

		self.configureNavigationItems()

		// Pre-fill from the user model when available
		if let user = self.user, user.id == self.userIdentity?.id {
			self.configureProfile()
		}

		// Fetch user details
		Task { [weak self] in
			guard let self = self else { return }
			await self.fetchUserDetails()
		}
	}

	override func viewWillAppear(_ animated: Bool) {
		super.viewWillAppear(animated)
		NotificationCenter.default.addObserver(self, selector: #selector(self.updateFeedMessage(_:)), name: .KFMDidUpdate, object: nil)
		NotificationCenter.default.addObserver(self, selector: #selector(self.deleteFeedMessage(_:)), name: .KFMDidDelete, object: nil)
		NotificationCenter.default.addObserver(self, selector: #selector(self.handleProfileDidUpdate(_:)), name: .KUserProfileDidUpdate, object: nil)
		NotificationCenter.default.addObserver(self, selector: #selector(self.handleBlockStatusDidChange(_:)), name: .KUserBlockStatusDidChange, object: nil)
		NotificationCenter.default.addObserver(self, selector: #selector(self.handleTimeoutDidChange(_:)), name: .KUserTimeoutDidChange, object: nil)
	}

	override func viewWillTransition(to size: CGSize, with coordinator: UIViewControllerTransitionCoordinator) {
		super.viewWillTransition(to: size, with: coordinator)

		coordinator.animate(alongsideTransition: nil) { [weak self] _ in
			guard let self = self else { return }
			self.tableView.updateHeaderViewFrame()
		}
	}

	override func viewDidDisappear(_ animated: Bool) {
		super.viewDidDisappear(animated)
		NotificationCenter.default.removeObserver(self, name: .KFMDidUpdate, object: nil)
		NotificationCenter.default.removeObserver(self, name: .KFMDidDelete, object: nil)
		NotificationCenter.default.removeObserver(self, name: .KUserProfileDidUpdate, object: nil)
		NotificationCenter.default.removeObserver(self, name: .KUserBlockStatusDidChange, object: nil)
		NotificationCenter.default.removeObserver(self, name: .KUserTimeoutDidChange, object: nil)

		if self.isMovingFromParent || self.isBeingDismissed, self.user == User.current {
			self.sidebarBottomProfileView?.isSelected = false
		}
	}

	@objc private func handleTimeoutDidChange(_ notification: Notification) {
		guard let changedUserID = notification.object as? KurozoraItemID, changedUserID == self.user?.id else { return }

		Task { [weak self] in
			guard let self = self else { return }
			await self.refreshProfileDetails()
		}
	}

	/// Re-fetches the user's profile to reflect a timeout change.
	@MainActor
	private func refreshProfileDetails() async {
		guard let userIdentity = self.userIdentity else { return }

		do {
			let userResponse = try await KService.detail(userIdentity).response()
			self.user = userResponse.data.first
			self.configureProfile()
		} catch {
			print(error.localizedDescription)
		}
	}

	@objc private func handleProfileDidUpdate(_ notification: Notification) {
		guard self.user.id == User.current?.id else { return }
		self.user = User.current
		self.configureProfile()

		self.profileHeaderView.overrideImages(
			profileImage: notification.userInfo?["profileImage"] as? UIImage,
			bannerImage: notification.userInfo?["bannerImage"] as? UIImage
		)
	}

	@objc private func handleBlockStatusDidChange(_ notification: Notification) {
		guard let changedUserID = notification.object as? KurozoraItemID,
			  changedUserID == self.user?.id
		else { return }

		// Reset opt-in state and rebuild the table to reflect the new block status.
		self.revealBlockedPosts = false
		self.profileHeaderView.updateFollowButton(for: self.user)
		self.tableView.reloadData()
	}

	// MARK: - Functions
	override func handleRefreshControl() {
		self.nextPageCursor = nil
		self.heightCache.removeAll()

		Task { [weak self] in
			guard let self = self else { return }
			await self.fetchUserDetails()
		}
	}

	override func configureEmptyDataView() {
		var detailString: String

		if self.userIdentity?.id == User.current?.id {
			detailString = L10n.feedEmptyDetailSelf
		} else {
			detailString = L10n.feedEmptyDetailOther
		}

		emptyBackgroundView.configureImageView(image: .Empty.message2)
		emptyBackgroundView.configureLabels(title: L10n.noItemsTitle(L10n.posts), detail: detailString)

		tableView.backgroundView?.alpha = 0
	}

	/// Fades in and out the empty data view according to the number of sections.
	func toggleEmptyDataView() {
		if self.tableView.numberOfSections == 0 {
			self.tableView.backgroundView?.animateFadeIn()
		} else {
			self.tableView.backgroundView?.animateFadeOut()
		}
	}

	/// Configures the more bar button item.
	private func configureMoreBarButtonItem() {
		self.moreBarButtonItem = UIBarButtonItem(title: L10n.more, image: UIImage(systemName: "ellipsis.circle"))
		self.navigationItem.rightBarButtonItem = self.moreBarButtonItem
	}

	/// Configures the post message bar button item.
	private func configurePostMessageBarButtonItem() {
		self.postMessageButton = UIBarButtonItem(
			title: L10n.postMessage,
			image: UIImage(systemName: "pencil.circle"),
			primaryAction: UIAction { [weak self] _ in
				guard let self = self else { return }
				self.postNewMessage()
			},
			menu: self.makeDraftsMenu()
		)
		self.navigationItem.rightBarButtonItems?.append(self.postMessageButton)
	}

	/// Configures the navigation items.
	fileprivate func configureNavigationItems() {
		self.configureMoreBarButtonItem()
		self.configurePostMessageBarButtonItem()
	}

	/// Reloads the rows whose translation state changed.
	///
	/// - Parameter notification: An object containing information broadcast to registered observers.
	@objc func updateFeedMessageTranslation(_ notification: NSNotification) {
		Task { @MainActor [weak self] in
			guard let self = self else { return }

			guard let identities = notification.object as? Set<TranslationIdentity> else {
				self.heightCache.removeAll()
				self.tableView.reloadData()
				return
			}

			if let user = self.user, identities.contains(user.translationIdentity) {
				self.profileHeaderView.updateBio(for: user)
				self.tableView.updateHeaderViewFrame()
			}

			let indexPaths = self.tableView.indexPathsForVisibleRows?.filter { indexPath in
				guard let identity = self.feedMessages[safe: indexPath.row]?.translationIdentity else { return false }
				return identities.contains(identity)
			}

			guard let indexPaths = indexPaths, !indexPaths.isEmpty else { return }

			indexPaths.forEach { self.heightCache.removeValue(forKey: $0) }
			self.tableView.reloadRows(at: indexPaths, with: .none)
		}
	}

	/// Returns the index path of the row that shows the given message.
	///
	/// - Parameter feedMessageID: The identifier of the message.
	///
	/// - Returns: The index path of the message's row.
	private func indexPath(forFeedMessageID feedMessageID: KurozoraItemID) -> IndexPath? {
		guard
			!self.shouldShowBlockedOptIn,
			let row = self.feedMessages.firstIndex(where: { $0.id == feedMessageID })
		else { return nil }

		return IndexPath(row: row, section: self.shouldShowBlockedByBanner ? 1 : 0)
	}

	/// Updates the feed message with the received information.
	///
	/// - Parameter notification: An object containing information broadcast to registered observers.
	@objc func updateFeedMessage(_ notification: NSNotification) {
		Task { @MainActor [weak self] in
			guard
				let self = self,
				let feedMessageID = notification.userInfo?["feedMessageID"] as? KurozoraItemID,
				let indexPath = self.indexPath(forFeedMessageID: feedMessageID)
			else { return }

			self.tableView.reloadRows(at: [indexPath], with: .none)
		}
	}

	/// Deletes the feed message with the received information.
	///
	/// - Parameter notification: An object containing information broadcast to registered observers.
	@objc func deleteFeedMessage(_ notification: NSNotification) {
		Task { @MainActor [weak self] in
			guard
				let self = self,
				let feedMessageID = notification.userInfo?["feedMessageID"] as? KurozoraItemID,
				let indexPath = self.indexPath(forFeedMessageID: feedMessageID)
			else { return }

			self.tableView.performBatchUpdates({
				self.feedMessages.remove(at: indexPath.row)
				self.tableView.deleteRows(at: [indexPath], with: .automatic)
			}, completion: nil)
		}
	}

	func configureNavBarButtons() {
		self.moreBarButtonItem.menu = self.user?.makeContextMenu(in: self, userInfo: [:], sourceView: nil, barButtonItem: self.moreBarButtonItem)
	}

	/// Fetches user detail.
	@MainActor
	private func fetchUserDetails() async {
		guard let userIdentity = self.userIdentity else { return }

		#if !targetEnvironment(macCatalyst)
		self.refreshControl?.attributedTitle = NSAttributedString(string: L10n.refreshingItems(L10n.profileDetails.lowercased(with: Locale.current)))
		#endif

		do {
			let userResponse = try await KService.detail(userIdentity).response()

			self.user = userResponse.data.first
			self.configureProfile()
			self.observeActivityStatus()

			// Donate suggestion to Siri
			self.userActivity = self.user.openDetailUserActivity
		} catch {
			print(error.localizedDescription)
		}

		await self.fetchFeedMessages()
	}

	/// Subscribes to live activity status updates for the currently displayed user.
	private func observeActivityStatus() {
		self.statusObserver?.cancel()

		let userID = self.user.id
		guard let numericID = Int(userID.rawValue) else { return }

		self.statusObserver = Task { [weak self] in
			for await event in KService.userStatusEvents(for: numericID) {
				guard let self = self else { return }

				await MainActor.run {
					guard self.user.id == userID else { return }
					self.profileHeaderView.updateActivityStatus(event.status)
				}
			}
		}
	}

	func endFetch() {
		self.hasCompletedInitialFeedFetch = true
		self.tableView.reloadData {
			self.isRequestInProgress = false
			self._prefersActivityIndicatorHidden = true
			self.toggleEmptyDataView()
		}

		#if !targetEnvironment(macCatalyst)
		self.refreshControl?.endRefreshing()
		self.refreshControl?.attributedTitle = NSAttributedString(string: L10n.pullToRefreshItems(L10n.profileDetails.lowercased(with: Locale.current)))
		#endif
	}

	/// Fetches posts for the user whose page is being viewed.
	@MainActor
	func fetchFeedMessages() async {
		guard
			!self.isRequestInProgress,
			let userIdentity = self.userIdentity
		else {
			return
		}

		// Set request in progress
		self.isRequestInProgress = true

		do {
			let feedMessageResponse = try await KService.feedMessages(forUser: userIdentity).cursor(self.nextPageCursor).limit(self.nextPageCursor != nil ? 100 : 25).response()

			// Reset data if necessary
			if self.nextPageCursor == nil {
				self.feedMessages = []
			}

			// Save next page url and append new data
			self.nextPageCursor = feedMessageResponse.nextCursor
			self.feedMessages.append(contentsOf: feedMessageResponse.data)

			// The table's prefetching never covers the first screen, so start the page
			// translating here instead of letting it swap in under the reader.
			if #available(iOS 26.4, macCatalyst 26.4, *) {
				TranslationService.shared.prefetch(feedMessageResponse.data + [self.user].compactMap { $0 })
			}
		} catch {
			print(error.localizedDescription)
		}

		self.endFetch()
	}

	/// Configure the profile view with the details of the user whose page is being viewed.
	private func configureProfile() {
		guard let user = self.user else { return }
		self.configureNavBarButtons()
		self.profileHeaderView.configure(with: user)

		// Configure AutoLayout
		self.tableView.setTableHeaderView(headerView: self.tableView.tableHeaderView)

		// First layout update
		self.tableView.updateHeaderViewFrame()
	}

	/// Updated the `followButton` with the follow status of the user.
	fileprivate func updateFollowButton() {
		self.profileHeaderView.updateFollowButton(for: self.user)
	}

	/// Shows the text editor for posting a new message.
	func postNewMessage() {
		Task { [weak self] in
			guard let self = self else { return }
			let signedIn = await WorkflowController.shared.isSignedIn(on: self)
			guard signedIn else { return }

			let kFeedMessageTextEditorViewController = KFeedMessageTextEditorViewController()
			kFeedMessageTextEditorViewController.delegate = self
			kFeedMessageTextEditorViewController.dmToUser = self.user

			let kurozoraNavigationController = KNavigationController(rootViewController: kFeedMessageTextEditorViewController)
			kurozoraNavigationController.presentationController?.delegate = kFeedMessageTextEditorViewController
			kurozoraNavigationController.navigationBar.prefersLargeTitles = false
			kurozoraNavigationController.sheetPresentationController?.detents = [.medium(), .large()]
			kurozoraNavigationController.sheetPresentationController?.selectedDetentIdentifier = .large
			kurozoraNavigationController.sheetPresentationController?.prefersEdgeAttachedInCompactHeight = true
			kurozoraNavigationController.sheetPresentationController?.prefersGrabberVisible = true
			self.present(kurozoraNavigationController, animated: true)
		}
	}

	func revealBlockedPostsSection(at section: Int) {
		self.revealBlockedPosts = true
		self.tableView.reloadData()
	}

	// MARK: - Actions
	private func followButtonPressed() {
		guard let user = self.user else { return }

		if user.attributes.blockStatus == .blocked {
			user.confirmBlock(via: self, userInfo: nil)
			return
		}

		let userIdentity = UserIdentity(id: user.id)

		Task { [weak self] in
			guard let self = self else { return }
			let signedIn = await WorkflowController.shared.isSignedIn(on: self)
			guard signedIn else { return }

			do {
				let followUpdateResponse = try await KService.toggleFollow(userIdentity).response()
				self.user?.attributes.update(using: followUpdateResponse.data)
				self.updateFollowButton()
			} catch let error as APIError {
				self.presentAlertController(title: nil, message: error.message)
				print("-----", error.localizedDescription)
			} catch {
				print("-----", error.localizedDescription)
			}
		}
	}

	// MARK: - Segue
	override func makeDestination(for identifier: any SegueIdentifier) -> UIViewController? {
		guard let identifier = identifier as? SegueIdentifiers else { return nil }

		switch identifier {
		case .achievementsSegue: return UserAchievementsCollectionViewController()
		case .reputationLeaderboardSegue: return UsersListCollectionViewController()
		case .followingSegue: return UsersListCollectionViewController()
		case .followersSegue: return UsersListCollectionViewController()
		case .feedMessageDetailsSegue: return FMDetailsTableViewController()
		case .editProfileSegue: return KNavigationController(rootViewController: EditProfileViewController(user: self.user))
		case .userReviewsListSegue: return UserReviewsListCollectionViewController()
		}
	}

	override func prepare(for identifier: any SegueIdentifier, destination: UIViewController, sender: Any?) {
		guard let identifier = identifier as? SegueIdentifiers else { return }

		switch identifier {
		case .achievementsSegue:
			guard let userAchievementsCollectionViewController = destination as? UserAchievementsCollectionViewController else { return }
			userAchievementsCollectionViewController.user = self.user
		case .reputationLeaderboardSegue:
			guard let leaderboardViewController = destination as? UsersListCollectionViewController else { return }
			leaderboardViewController.usersListFetchType = .reputation
		case .followingSegue:
			guard let followTableViewController = destination as? UsersListCollectionViewController else { return }
			followTableViewController.user = self.user
			followTableViewController.usersListType = .following
			followTableViewController.usersListFetchType = .follow
		case .followersSegue:
			guard let followTableViewController = destination as? UsersListCollectionViewController else { return }
			followTableViewController.user = self.user
			followTableViewController.usersListType = .followers
			followTableViewController.usersListFetchType = .follow
		case .feedMessageDetailsSegue:
			guard
				let fmDetailsTableViewController = destination as? FMDetailsTableViewController,
				let feedMessage = sender as? FeedMessage
			else { return }
			fmDetailsTableViewController.feedMessageID = feedMessage.id
			fmDetailsTableViewController.fmDetailsTableViewControllerDelegate = self
		case .userReviewsListSegue:
			guard let reviewsListCollectionViewController = destination as? UserReviewsListCollectionViewController else { return }
			reviewsListCollectionViewController.user = self.user
		case .editProfileSegue:
			break
		}
	}
}

// MARK: - UITableViewDataSource
extension ProfileTableViewController {
	override func numberOfSections(in tableView: UITableView) -> Int {
		guard self.user != nil else { return 1 }

		var sections = 0
		if self.shouldShowBlockedByBanner {
			sections += 1
		}
		sections += 1 // posts (or its placeholder)
		return sections
	}

	override func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int {
		if self.shouldShowBlockedByBanner, section == 0 {
			return 1
		}

		if self.shouldShowBlockedOptIn {
			return 1
		}

		return self.feedMessages.count
	}

	override func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
		if self.shouldShowBlockedByBanner, indexPath.section == 0 {
			guard let cell = tableView.dequeueReusableCell(withIdentifier: ProfileBlockedByBannerTableViewCell.self, for: indexPath) else {
				return UITableViewCell()
			}

			cell.configure(with: self.user.attributes.username)
			return cell
		}

		if self.shouldShowBlockedOptIn {
			guard let cell = tableView.dequeueReusableCell(withIdentifier: ProfileBlockedOptInTableViewCell.self, for: indexPath) else {
				return UITableViewCell()
			}

			cell.delegate = self
			cell.configure(with: self.user.attributes.username)
			return cell
		}

		let feedMessageCell: BaseFeedMessageCell?
		let feedMessage = self.feedMessages[indexPath.row]
		let isSimpleReShare = feedMessage.attributes.isReShare && feedMessage.attributes.content.isEmpty
		let isQuoteReShare = feedMessage.attributes.isReShare && !feedMessage.attributes.content.isEmpty

		if isQuoteReShare {
			feedMessageCell = tableView.dequeueReusableCell(withIdentifier: FeedMessageReShareCell.self, for: indexPath)
		} else {
			feedMessageCell = tableView.dequeueReusableCell(withIdentifier: FeedMessageCell.self, for: indexPath)
		}

		feedMessageCell?.delegate = self
		feedMessageCell?.liveReplyEnabled = User.current?.id == self.userIdentity?.id
		feedMessageCell?.liveReShareEnabled = User.current?.id == self.userIdentity?.id

		if let reShareCell = feedMessageCell as? FeedMessageReShareCell {
			reShareCell.configureCell(using: feedMessage, isOnProfile: true, isExpanded: true, isOPExpanded: true)
		} else if isSimpleReShare {
			let parent = feedMessage.relationships.parent?.data.first ?? feedMessage
			let resharer = feedMessage.relationships.users.data.first
			feedMessageCell?.configureCell(using: parent, isOnProfile: true, isExpanded: true, attributedTo: resharer)
		} else {
			feedMessageCell?.configureCell(using: feedMessage, isOnProfile: true, isExpanded: true)
		}

		feedMessageCell?.moreButton.menu = feedMessage.makeContextMenu(in: self, userInfo: [
			"liveReplyEnabled": feedMessageCell?.liveReplyEnabled ?? false,
			"liveReShareEnabled": feedMessageCell?.liveReShareEnabled ?? false
		], sourceView: feedMessageCell?.moreButton, barButtonItem: nil)
		return feedMessageCell ?? UITableViewCell()
	}
}

// MARK: - KTableViewDataSource
extension ProfileTableViewController {
	override func registerCells(for tableView: UITableView) -> [UITableViewCell.Type] {
		return [
			FeedMessageCell.self,
			FeedMessageReShareCell.self,
			ProfileBlockedOptInTableViewCell.self,
			ProfileBlockedByBannerTableViewCell.self
		]
	}
}

// MARK: - MediaTransitionDelegate
extension ProfileTableViewController: MediaTransitionDelegate {
	func imageViewForMedia(at index: Int) -> UIImageView? {
		return index == 0 ? self.profileHeaderView.profileImageView : self.profileHeaderView.bannerImageView
	}

	func scrollThumbnailIntoView(for index: Int, animated: Bool) {
		// The profile header is always on screen, so there is nothing to scroll into view.
	}
}

// MARK: - MediaViewerCellViewDelegate
extension ProfileTableViewController: MediaViewerViewDelegate {
	func mediaViewerViewDelegate(_ view: UIView, didTapImage imageView: UIImageView, at index: Int) {
		guard let user = self.user else { return }

		let profileURL = URL(string: user.attributes.profile?.url ?? "")
		let bannerURL = URL(string: user.attributes.banner?.url ?? "")
		var items: [MediaItem] = []

		if let profileURL = profileURL {
			items.append(MediaItem(
				url: profileURL,
				type: .image,
				title: user.attributes.username,
				description: nil,
				author: nil,
				provider: nil,
				embedHTML: nil,
				extraInfo: nil
			))
		}
		if let bannerURL = bannerURL {
			items.append(MediaItem(
				url: bannerURL,
				type: .image,
				title: user.attributes.username,
				description: nil,
				author: nil,
				provider: nil,
				embedHTML: nil,
				extraInfo: nil
			))
		}

		guard items.indices.contains(index) else { return }
		let albumVC = MediaAlbumViewController(items: items, startIndex: index)
		albumVC.transitionDelegateForThumbnail = self

		self.present(albumVC, animated: true)
	}
}

// MARK: - UITableViewDataSourcePrefetching
extension ProfileTableViewController {
	override func tableView(_ tableView: UITableView, prefetchRowsAt indexPaths: [IndexPath]) {
		var imageURLs: [URL] = []

		for indexPath in indexPaths {
			self.feedMessages[safe: indexPath.row]?.collectPrefetchURLs(into: &imageURLs)
		}

		if !imageURLs.isEmpty {
			ImagePrefetcher(urls: imageURLs).start()
		}

		if #available(iOS 26.4, macCatalyst 26.4, *) {
			TranslationService.shared.prefetch(indexPaths.compactMap { self.feedMessages[safe: $0.row] })
		}
	}
}

// MARK: - ProfileBlockedOptInTableViewCellDelegate
extension ProfileTableViewController: ProfileBlockedOptInTableViewCellDelegate {
	func profileBlockedOptInTableViewCellDidPressViewPosts(_ cell: ProfileBlockedOptInTableViewCell) {
		guard let indexPath = self.tableView.indexPath(for: cell) else { return }
		self.revealBlockedPostsSection(at: indexPath.section)
	}
}

// MARK: - BaseFeedMessageCellDelegate
extension ProfileTableViewController: BaseFeedMessageCellDelegate {
	func baseFeedMessageCell(_ cell: BaseFeedMessageCell, didPressHeartButton button: UIButton) async {
		if let indexPath = self.tableView.indexPath(for: cell) {
			await self.feedMessages[indexPath.row].heartMessage(via: self)
		}
	}

	func baseFeedMessageCell(_ cell: BaseFeedMessageCell, didPressReplyButton button: UIButton) async {
		if let indexPath = self.tableView.indexPath(for: cell) {
			await self.feedMessages[indexPath.row].replyToMessage(via: self, userInfo: ["liveReplyEnabled": cell.liveReplyEnabled])
		}
	}

	func baseFeedMessageCellReShareMenu(_ cell: BaseFeedMessageCell) -> UIMenu? {
		guard let indexPath = self.tableView.indexPath(for: cell) else { return nil }
		let feedMessage = self.feedMessages[indexPath.row]

		return feedMessage.reShareMenu(in: self, userInfo: [
			"liveReShareEnabled": cell.liveReShareEnabled
		])
	}

	func baseFeedMessageCellDidTapAttribution(_ cell: BaseFeedMessageCell) {
		guard let indexPath = self.tableView.indexPath(for: cell) else { return }
		guard let resharer = self.feedMessages[indexPath.row].relationships.users.data.first else { return }
		let profileTableViewController = ProfileTableViewController()(with: resharer)
		self.show(profileTableViewController, sender: nil)
	}

	func baseFeedMessageCellDidTapTranslation(_ cell: BaseFeedMessageCell) {
		guard #available(iOS 26.4, macCatalyst 26.4, *) else { return }
		guard let indexPath = self.tableView.indexPath(for: cell) else { return }
		TranslationService.shared.toggleTranslation(for: self.feedMessages[indexPath.row])
	}

	func baseFeedMessageCell(_ cell: BaseFeedMessageCell, didTapTranslationSettings button: UIButton) {
		guard #available(iOS 26.4, macCatalyst 26.4, *) else { return }
		guard let indexPath = self.tableView.indexPath(for: cell) else { return }

		TranslationSettingsViewController.present(for: self.feedMessages[indexPath.row], from: button, in: self)
	}

	func baseFeedMessageCell(_ cell: BaseFeedMessageCell, didPressUserName sender: AnyObject) async {
		if let indexPath = self.tableView.indexPath(for: cell) {
			let feedMessage = self.feedMessages[indexPath.row]

			guard let feedMessageUser = feedMessage.relationships.users.data.first else { return }
			guard feedMessageUser != self.user else {
				self.view.animateShake()
				return
			}

			feedMessage.visitOriginalPosterProfile(from: self)
		}
	}

	func baseFeedMessageCell(_ cell: BaseFeedMessageCell, didPressProfileBadge button: UIButton, for profileBadge: ProfileBadge) async {
		let badgeViewController = BadgeViewController()
		badgeViewController.profileBadge = profileBadge
		badgeViewController.popoverPresentationController?.sourceView = button
		badgeViewController.popoverPresentationController?.sourceRect = button.bounds

		self.present(badgeViewController, animated: true, completion: nil)
	}

	func baseFeedMessageCell(_ cell: BaseFeedMessageCell, didUpdateContentLayout sender: AnyObject) {
		self.pendingLayoutUpdate?.cancel()
		let work = DispatchWorkItem { [weak self] in
			guard let self else { return }
			self.tableView.performBatchUpdates(nil)
		}
		self.pendingLayoutUpdate = work
		DispatchQueue.main.asyncAfter(deadline: .now() + 0.1, execute: work)
	}

	func feedMessageReShareCell(_ cell: FeedMessageReShareCell, didPressUserName sender: AnyObject) async {
		if let indexPath = self.tableView.indexPath(for: cell) {
			let feedMessage = self.feedMessages[indexPath.row].relationships.parent?.data.first

			guard let feedMessageUser = feedMessage?.relationships.users.data.first else { return }
			guard feedMessageUser != self.user else {
				self.view.animateShake()
				return
			}

			feedMessage?.visitOriginalPosterProfile(from: self)
		}
	}

	func feedMessageReShareCell(_ cell: FeedMessageReShareCell, didPressOPMessage sender: AnyObject) async {
		guard let indexPath = self.tableView.indexPath(for: cell) else { return }
		guard let feedMessage = self.feedMessages[indexPath.row].relationships.parent?.data.first else { return }

		self.show(.feedMessageDetailsSegue, sender: feedMessage)
	}
}

// MARK: - KRichTextEditorViewDelegate
extension ProfileTableViewController: KFeedMessageTextEditorViewDelegate {
	func kFeedMessageTextEditorView(updateMessagesWith feedMessages: [FeedMessage]) {
		for feedMessage in feedMessages {
			self.feedMessages.insert(feedMessage, at: 0)
		}

		self.tableView.reloadData()
	}

	func segueToOPFeedDetails(_ feedMessage: FeedMessage) {
		self.show(.feedMessageDetailsSegue, sender: feedMessage)
	}
}

// MARK: - FeedMessageDraftsTableViewControllerDelegate
extension ProfileTableViewController: FeedMessageDraftsTableViewControllerDelegate {}

// MARK: - UITextViewDelegate
extension ProfileTableViewController: UITextViewDelegate {
	func getUserIdentity(username: String) async -> UserIdentity? {
		do {
			let userIdentityResponse = try await KService.searchUsers(username).response()
			return userIdentityResponse.data.first
		} catch {
			print("-----", error.localizedDescription)
			return nil
		}
	}

	func textView(_ textView: UITextView, shouldInteractWith url: URL, in characterRange: NSRange, interaction: UITextItemInteraction) -> Bool {
		if url.absoluteString.starts(with: "https://kurozora.app/profile") {
			Task { [weak self] in
				guard let self = self else { return }
				let username = url.lastPathComponent
				guard let userIdentity = await self.getUserIdentity(username: username) else { return }
				let deeplink = url.absoluteString
					.replacingOccurrences(of: "https://kurozora.app/", with: "kurozora://")
					.replacingOccurrences(of: username, with: "\(userIdentity.id)")

				UIApplication.shared.kOpen(nil, deepLink: URL(string: deeplink))
			}

			return false
		}

		return true
	}
}

// MARK: - ProfileTableHeaderViewDelegate
extension ProfileTableViewController: ProfileTableHeaderViewDelegate {
	func profileTableHeaderView(_ headerView: ProfileTableHeaderView, didTapImageView imageView: UIImageView, at index: Int) {
		self.mediaViewerDelegate?.mediaViewerViewDelegate(self.view, didTapImage: imageView, at: index)
	}

	func profileTableHeaderViewDidPressFollowButton(_ headerView: ProfileTableHeaderView) {
		self.followButtonPressed()
	}

	func profileTableHeaderViewDidPressEditProfile(_ headerView: ProfileTableHeaderView) {
		self.present(.editProfileSegue, sender: self)
	}

	func profileTableHeaderView(_ headerView: ProfileTableHeaderView, didPressReputationButton button: UIButton) {
		self.show(.reputationLeaderboardSegue, sender: self)
	}

	func profileTableHeaderView(_ headerView: ProfileTableHeaderView, didPressAchievementsButton button: UIButton) {
		self.show(.achievementsSegue, sender: self)
	}

	func profileTableHeaderView(_ headerView: ProfileTableHeaderView, didPressFollowingButton button: UIButton) {
		self.show(.followingSegue, sender: self)
	}

	func profileTableHeaderView(_ headerView: ProfileTableHeaderView, didPressFollowersButton button: UIButton) {
		self.show(.followersSegue, sender: self)
	}

	func profileTableHeaderView(_ headerView: ProfileTableHeaderView, didPressReviewsButton button: UIButton) {
		self.show(.userReviewsListSegue, sender: self)
	}

	func profileTableHeaderView(_ headerView: ProfileTableHeaderView, didPressBadge profileBadge: ProfileBadge, from button: UIButton) {
		let badgeViewController = BadgeViewController()
		badgeViewController.profileBadge = profileBadge

		badgeViewController.popoverPresentationController?.sourceView = button
		badgeViewController.popoverPresentationController?.sourceRect = button.bounds

		self.present(badgeViewController, animated: true, completion: nil)
	}

	func profileTableHeaderViewDidTapBioTranslation(_ headerView: ProfileTableHeaderView) {
		guard #available(iOS 26.4, macCatalyst 26.4, *) else { return }
		guard let user = self.user else { return }

		TranslationService.shared.toggleTranslation(for: user)
	}

	func profileTableHeaderView(_ headerView: ProfileTableHeaderView, didTapBioTranslationSettings button: UIButton) {
		guard #available(iOS 26.4, macCatalyst 26.4, *) else { return }
		guard let user = self.user else { return }

		TranslationSettingsViewController.present(for: user, from: button, in: self)
	}

	func profileTableHeaderViewDidPressTimeoutBanner(_ headerView: ProfileTableHeaderView) {
		guard let user = self.user, let timeout = user.relationships?.timeout?.data.first else { return }

		let isAdminView = user.id != User.current?.id && User.current?.attributes.isModerator == true

		let detailsViewController = UserTimeoutDetailsViewController()
		detailsViewController.user = user
		detailsViewController.timeout = timeout
		detailsViewController.isAdminView = isAdminView
		let navigationController = UINavigationController(rootViewController: detailsViewController)
		self.present(navigationController, animated: true)
	}
}

// MARK: - FMDetailsTableViewControllerDelegate
extension ProfileTableViewController: FMDetailsTableViewControllerDelegate {
	func fmDetailsTableViewController(delete messageID: KurozoraItemID) {
		self.feedMessages.removeFirst { feedMessage in
			feedMessage.id == messageID
		}
		self.tableView.reloadData()
	}
}
