//
//  FeedMessageActivityViewController.swift
//  Kurozora
//
//  Created by Khoren Katklian on 30/04/2026.
//  Copyright © 2026 Kurozora. All rights reserved.
//

import KurozoraKit
import UIKit

final class FeedMessageActivityViewController: KPagedViewController {
	// MARK: - Properties
	/// The feed message whose activity is being shown.
	private let feedMessage: FeedMessage

	/// The currently selected sort.
	private var currentSort: ReSharesSortType = .default

	/// Cached child view controllers.
	private var quotesViewController: FeedMessageQuotesViewController?
	private var reSharesViewController: FeedMessageReSharesViewController?

	// MARK: - Initializers
	init(feedMessage: FeedMessage) {
		self.feedMessage = feedMessage
		super.init(nibName: nil, bundle: nil)
	}

	required init?(coder aDecoder: NSCoder) {
		fatalError("init(coder:) has not been implemented")
	}

	// MARK: - View
	override func viewDidLoad() {
		super.viewDidLoad()

		self.title = L10n.postActivity
		self.navigationItem.largeTitleDisplayMode = .never
		self.pillBar.centersTitles = true
		self.pillBar.contentInsets = NSDirectionalEdgeInsets(top: 4.0, leading: 8.0, bottom: 4.0, trailing: 8.0)
		self.configureSortMenu()
	}

	override func viewDidLayoutSubviews() {
		super.viewDidLayoutSubviews()

		self.setNeedsPageSafeAreaUpdate()
	}

	// MARK: - Functions
	private func configureSortMenu() {
		let sortButton = UIBarButtonItem(
			image: UIImage(systemName: "arrow.up.arrow.down.circle"),
			style: .plain,
			target: nil,
			action: nil
		)
		sortButton.menu = self.makeSortMenu()
		self.navigationItem.rightBarButtonItem = sortButton
	}

	private func makeSortMenu() -> UIMenu {
		let topAction = UIAction(
			title: L10n.top,
			image: UIImage(systemName: "flame"),
			state: self.currentSort == .top ? .on : .off
		) { [weak self] _ in
			self?.applySort(.top)
		}

		let recentAction = UIAction(
			title: L10n.recent,
			image: UIImage(systemName: "clock"),
			state: self.currentSort == .recent ? .on : .off
		) { [weak self] _ in
			self?.applySort(.recent)
		}

		return UIMenu(title: L10n.sort, children: [topAction, recentAction])
	}

	private func applySort(_ sort: ReSharesSortType) {
		guard self.currentSort != sort else { return }
		self.currentSort = sort
		self.navigationItem.rightBarButtonItem?.menu = self.makeSortMenu()

		NotificationCenter.default.post(
			name: .KFMActivitySortDidChange,
			object: nil,
			userInfo: ["sort": sort]
		)
	}

	// MARK: - KPagedViewController
	override func initializeViewControllers(with count: Int) -> [UIViewController] {
		let quotes = FeedMessageQuotesViewController(feedMessage: self.feedMessage, sort: self.currentSort)
		let reShares = FeedMessageReSharesViewController(feedMessage: self.feedMessage, sort: self.currentSort)

		self.quotesViewController = quotes
		self.reSharesViewController = reShares

		return [quotes, reShares]
	}

	override func numberOfViewControllers() -> Int {
		return 2
	}

	override func pillBarTitle(at index: Int) -> String {
		switch index {
		case 0: return L10n.quotes
		case 1: return L10n.reShares
		default: return ""
		}
	}

	override func configurePillBarLayout() {
		NSLayoutConstraint.activate([
			self.pillBar.topAnchor.constraint(equalTo: self.view.safeAreaLayoutGuide.topAnchor),
			self.pillBar.leadingAnchor.constraint(equalTo: self.view.leadingAnchor),
			self.pillBar.trailingAnchor.constraint(equalTo: self.view.trailingAnchor),
			self.pillBar.heightAnchor.constraint(equalToConstant: 54.0),
		])
	}

	override func pageSafeAreaInsets() -> UIEdgeInsets {
		return UIEdgeInsets(top: self.pillBar.bounds.height, left: 0.0, bottom: 0.0, right: 0.0)
	}
}
