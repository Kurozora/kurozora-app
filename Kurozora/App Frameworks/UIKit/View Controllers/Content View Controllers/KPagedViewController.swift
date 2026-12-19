//
//  KPagedViewController.swift
//  Kurozora
//
//  Created by Khoren Katklian on 19/12/2026.
//  Copyright © 2026 Kurozora. All rights reserved.
//

import UIKit

/// A container view controller that pages between child view controllers listed in a pill bar.
class KPagedViewController: UIViewController {
	// MARK: - Views
	/// The scroll view paging between the pages.
	let pagingScrollView = UIScrollView()

	/// The bar listing the titles of the pages.
	let pillBar = KPillBar()

	// MARK: - Properties
	/// The view controllers shown as pages.
	private(set) var viewControllers: [UIViewController] = []

	/// The index of the current page.
	private(set) var currentIndex: Int = 0

	/// The current page.
	var currentViewController: UIViewController? {
		return self.viewControllers[safe: self.currentIndex]
	}

	/// A Boolean value that indicates whether the person can swipe between pages.
	var isScrollEnabled: Bool {
		get {
			return self.pagingScrollView.isScrollEnabled
		}
		set {
			self.pagingScrollView.isScrollEnabled = newValue
		}
	}

	#if targetEnvironment(macCatalyst)
	/// The Touch Bar picker listing the pages.
	var tabBarTouchBarItem: NSPickerTouchBarItem?
	#endif

	/// The page that has appeared or is appearing.
	private weak var appearedViewController: UIViewController?

	/// The page whose appearance transition has begun without ending.
	private weak var transitioningViewController: UIViewController?

	/// A Boolean value that indicates whether the container is appearing or visible.
	private var forwardsPageAppearance: Bool = false

	/// The page width, page count and layout direction the offset was last pinned for.
	private var pinnedPageLayout: (width: CGFloat, count: Int, isRightToLeft: Bool)?

	/// A Boolean value that indicates whether the pages run right to left.
	private var isRightToLeft: Bool {
		return self.view.effectiveUserInterfaceLayoutDirection == .rightToLeft
	}

	/// The continuous index of the page in view.
	private var pagePosition: CGFloat {
		let pageWidth = self.pagingScrollView.bounds.width
		guard pageWidth > 0.0, !self.viewControllers.isEmpty else { return CGFloat(self.currentIndex) }

		let offsetPosition = self.pagingScrollView.contentOffset.x / pageWidth
		return self.isRightToLeft ? CGFloat(self.viewControllers.count - 1) - offsetPosition : offsetPosition
	}

	override var shouldAutomaticallyForwardAppearanceMethods: Bool {
		return false
	}

	// MARK: - View
	override func viewWillReload() {
		super.viewWillReload()

		Task { @MainActor [weak self] in
			guard let self = self else { return }
			self.reloadData()
		}
	}

	override func viewDidLoad() {
		super.viewDidLoad()

		NotificationCenter.default.addObserver(self, selector: #selector(self.viewWillReload), name: .KUserIsSignedInDidChange, object: nil)
		NotificationCenter.default.addObserver(self, selector: #selector(self.themeWillReload), name: .ThemeUpdateNotification, object: nil)

		self.view.theme_backgroundColor = KThemePicker.backgroundColor.rawValue
		self.navigationItem.hidesSearchBarWhenScrolling = false

		self.configurePagingScrollView()
		self.configurePillBar()
		self.installViewControllers()
	}

	override func viewWillAppear(_ animated: Bool) {
		super.viewWillAppear(animated)

		self.endPageAppearance()
		self.forwardsPageAppearance = true

		guard let currentViewController = self.currentViewController, self.appearedViewController !== currentViewController else { return }
		currentViewController.beginAppearanceTransition(true, animated: animated)
		self.appearedViewController = currentViewController
		self.transitioningViewController = currentViewController
	}

	override func viewDidAppear(_ animated: Bool) {
		super.viewDidAppear(animated)

		self.endPageAppearance()
	}

	override func viewWillDisappear(_ animated: Bool) {
		super.viewWillDisappear(animated)

		self.endPageAppearance()
		self.forwardsPageAppearance = false

		guard let appearedViewController = self.appearedViewController else { return }
		appearedViewController.beginAppearanceTransition(false, animated: animated)
		self.appearedViewController = nil
		self.transitioningViewController = appearedViewController
	}

	override func viewDidDisappear(_ animated: Bool) {
		super.viewDidDisappear(animated)

		self.endPageAppearance()
	}

	override func viewDidLayoutSubviews() {
		super.viewDidLayoutSubviews()

		self.layoutPages()
	}

	// MARK: - Functions
	/// Returns the view controllers shown as pages.
	///
	/// - Parameter count: The number of view controllers to create.
	///
	/// - Returns: The view controllers shown as pages.
	func initializeViewControllers(with count: Int) -> [UIViewController] {
		return []
	}

	/// Returns the number of pages.
	///
	/// - Returns: The number of pages.
	func numberOfViewControllers() -> Int {
		return 0
	}

	/// Returns the index of the page shown first.
	///
	/// - Returns: The index of the page shown first.
	func defaultPageIndex() -> Int {
		return 0
	}

	/// Returns the pill bar title of the page at the given index.
	///
	/// - Parameter index: The index of the page.
	///
	/// - Returns: The title of the page.
	func pillBarTitle(at index: Int) -> String {
		return ""
	}

	/// Hides the pill bar when there is one page or none.
	func configurePillBarVisibility() {
		self.pillBar.isHidden = self.viewControllers.count <= 1
	}

	/// Tells the controller that the page at the given index became the current page.
	///
	/// - Parameter index: The index of the current page.
	func pagedViewController(didSelectPageAt index: Int) {}

	/// Returns the safe area insets added to every page.
	///
	/// - Returns: The safe area insets added to every page.
	func pageSafeAreaInsets() -> UIEdgeInsets {
		return .zero
	}

	/// Reapplies ``pageSafeAreaInsets()`` to every installed page.
	func setNeedsPageSafeAreaUpdate() {
		let pageSafeAreaInsets = self.pageSafeAreaInsets()

		for viewController in self.viewControllers where viewController.parent === self && viewController.additionalSafeAreaInsets != pageSafeAreaInsets {
			viewController.additionalSafeAreaInsets = pageSafeAreaInsets
		}
	}

	/// Activates the constraints placing the pill bar.
	func configurePillBarLayout() {
		NSLayoutConstraint.activate([
			self.pillBar.leadingAnchor.constraint(equalTo: self.view.readableContentGuide.leadingAnchor),
			self.pillBar.trailingAnchor.constraint(equalTo: self.view.readableContentGuide.trailingAnchor),
			self.pillBar.centerXAnchor.constraint(equalTo: self.view.safeAreaLayoutGuide.centerXAnchor),
			self.pillBar.bottomAnchor.constraint(equalTo: self.view.safeAreaLayoutGuide.bottomAnchor, constant: -8.0),
			self.pillBar.heightAnchor.constraint(equalToConstant: 44.0),
		])
	}

	/// Retitles the pill bar items.
	func reloadPillBarTitles() {
		self.pillBar.setTitles(self.viewControllers.indices.map { self.pillBarTitle(at: $0) })
	}

	/// Replaces every page with freshly initialized view controllers.
	func reloadData() {
		guard self.isViewLoaded else { return }

		self.endPageAppearance()

		if let appearedViewController = self.appearedViewController {
			appearedViewController.beginAppearanceTransition(false, animated: false)
			appearedViewController.endAppearanceTransition()
			self.appearedViewController = nil
		}

		for viewController in self.viewControllers where viewController.parent === self {
			viewController.willMove(toParent: nil)
			viewController.view.removeFromSuperview()
			viewController.removeFromParent()
		}

		self.pinnedPageLayout = nil
		self.installViewControllers()
		self.view.setNeedsLayout()
		self.view.layoutIfNeeded()
	}

	/// Scrolls to the page at the given index.
	///
	/// - Parameters:
	///    - index: The index of the page.
	///    - animated: A Boolean value that indicates whether the scroll is animated.
	func scrollToPage(at index: Int, animated: Bool) {
		guard self.viewControllers.indices.contains(index) else { return }

		guard self.pagingScrollView.bounds.width > 0.0 else {
			self.becomeCurrent(index)
			return
		}

		let targetOffset = CGPoint(x: self.pageFrame(at: index).minX, y: 0.0)

		if animated, targetOffset != self.pagingScrollView.contentOffset {
			self.pagingScrollView.setContentOffset(targetOffset, animated: true)
		} else {
			self.pagingScrollView.contentOffset = targetOffset
			self.pagePositionDidChange()
			self.commitPage()
		}
	}

	/// Configures the scroll view paging between the pages.
	private func configurePagingScrollView() {
		self.pagingScrollView.translatesAutoresizingMaskIntoConstraints = false
		self.pagingScrollView.delegate = self
		self.pagingScrollView.isPagingEnabled = true
		self.pagingScrollView.contentInsetAdjustmentBehavior = .never
		self.pagingScrollView.scrollsToTop = false
		self.pagingScrollView.delaysContentTouches = false
		self.pagingScrollView.showsHorizontalScrollIndicator = false
		self.pagingScrollView.showsVerticalScrollIndicator = false
		self.pagingScrollView.alwaysBounceVertical = false
		self.view.addSubview(self.pagingScrollView)

		NSLayoutConstraint.activate([
			self.pagingScrollView.topAnchor.constraint(equalTo: self.view.topAnchor),
			self.pagingScrollView.bottomAnchor.constraint(equalTo: self.view.bottomAnchor),
			self.pagingScrollView.leadingAnchor.constraint(equalTo: self.view.leadingAnchor),
			self.pagingScrollView.trailingAnchor.constraint(equalTo: self.view.trailingAnchor),
		])
	}

	/// Configures the bar listing the titles of the pages.
	private func configurePillBar() {
		self.pillBar.translatesAutoresizingMaskIntoConstraints = false
		self.pillBar.delegate = self
		self.view.addSubview(self.pillBar)

		self.configurePillBarLayout()
	}

	/// Creates the pages and makes the default page current.
	private func installViewControllers() {
		self.viewControllers = self.initializeViewControllers(with: self.numberOfViewControllers())
		self.currentIndex = self.clampedPageIndex(self.defaultPageIndex())

		self.reloadPillBarTitles()
		self.configurePillBarVisibility()
		self.becomeCurrent(self.currentIndex)
	}

	/// Adds the page at the given index as a child when it is not one yet.
	///
	/// - Parameter index: The index of the page.
	private func installPage(at index: Int) {
		guard let viewController = self.viewControllers[safe: index], viewController.parent !== self else { return }

		self.addChild(viewController)
		viewController.additionalSafeAreaInsets = self.pageSafeAreaInsets()
		viewController.view.frame = self.pageFrame(at: index)
		(viewController.view as? UIScrollView)?.scrollsToTop = index == self.currentIndex
		self.pagingScrollView.addSubview(viewController.view)
		viewController.didMove(toParent: self)
	}

	/// Makes the page at the given index the current page.
	///
	/// - Parameter index: The index of the page.
	private func becomeCurrent(_ index: Int) {
		guard let viewController = self.viewControllers[safe: index] else { return }

		self.currentIndex = index

		for pageIndex in (index - 1) ... (index + 1) {
			self.installPage(at: pageIndex)
		}

		if self.forwardsPageAppearance, self.appearedViewController !== viewController {
			self.endPageAppearance()

			let previousViewController = self.appearedViewController
			previousViewController?.beginAppearanceTransition(false, animated: false)
			viewController.beginAppearanceTransition(true, animated: false)
			previousViewController?.endAppearanceTransition()
			viewController.endAppearanceTransition()
			self.appearedViewController = viewController
		}

		self.setContentScrollView(viewController.view as? UIScrollView, for: [.top, .bottom])

		for (pageIndex, page) in self.viewControllers.enumerated() where page.parent === self {
			(page.view as? UIScrollView)?.scrollsToTop = pageIndex == index
		}

		#if targetEnvironment(macCatalyst)
		self.tabBarTouchBarItem?.selectedIndex = index
		#endif

		self.pagedViewController(didSelectPageAt: index)
	}

	/// Ends the pending page appearance transition.
	private func endPageAppearance() {
		self.transitioningViewController?.endAppearanceTransition()
		self.transitioningViewController = nil
	}

	/// Lays the pages side by side and pins the offset to the current page when the page geometry changes.
	private func layoutPages() {
		let pageSize = self.pagingScrollView.bounds.size
		let pageCount = self.viewControllers.count

		for (index, viewController) in self.viewControllers.enumerated() where viewController.parent === self {
			viewController.view.frame = self.pageFrame(at: index)
		}

		self.pagingScrollView.contentSize = CGSize(width: pageSize.width * CGFloat(pageCount), height: pageSize.height)

		let pageLayout = (width: pageSize.width, count: pageCount, isRightToLeft: self.isRightToLeft)
		let isPinned = self.pinnedPageLayout.map { $0 == pageLayout } ?? false

		if !isPinned {
			self.pinnedPageLayout = pageLayout
			self.pagingScrollView.contentOffset = CGPoint(x: self.pageFrame(at: self.currentIndex).minX, y: 0.0)
			self.pagePositionDidChange()
		}

		self.commitPageIfSettled()
	}

	/// Returns the frame of the page at the given index in the paging scroll view.
	///
	/// - Parameter index: The index of the page.
	///
	/// - Returns: The frame of the page.
	private func pageFrame(at index: Int) -> CGRect {
		let pageSize = self.pagingScrollView.bounds.size
		let column = self.isRightToLeft ? self.viewControllers.count - 1 - index : index

		return CGRect(x: CGFloat(column) * pageSize.width, y: 0.0, width: pageSize.width, height: pageSize.height)
	}

	/// Returns the given page index clamped to the existing pages.
	///
	/// - Parameter index: The page index to clamp.
	///
	/// - Returns: The clamped page index.
	private func clampedPageIndex(_ index: Int) -> Int {
		return min(max(index, 0), max(self.viewControllers.count - 1, 0))
	}

	/// Moves the pill bar and installs every page in view.
	private func pagePositionDidChange() {
		self.pillBar.setPosition(self.pagePosition)

		let visibleRect = self.pagingScrollView.bounds

		for index in self.viewControllers.indices where self.pageFrame(at: index).intersects(visibleRect) {
			self.installPage(at: index)
		}
	}

	/// Makes the page nearest to the offset the current page.
	private func commitPage() {
		guard !self.viewControllers.isEmpty else { return }

		let index = self.clampedPageIndex(Int(self.pagePosition.rounded()))
		guard index != self.currentIndex else { return }

		self.becomeCurrent(index)
	}

	/// Commits the page when the offset rests exactly on one.
	private func commitPageIfSettled() {
		let pageWidth = self.pagingScrollView.bounds.width
		guard pageWidth > 0.0, !self.pagingScrollView.isTracking, !self.pagingScrollView.isDecelerating else { return }

		let offsetPosition = self.pagingScrollView.contentOffset.x / pageWidth
		guard abs(offsetPosition - offsetPosition.rounded()) < 0.001 else { return }

		self.commitPage()
	}
}

// MARK: - UIScrollViewDelegate
extension KPagedViewController: UIScrollViewDelegate {
	func scrollViewDidScroll(_ scrollView: UIScrollView) {
		self.pagePositionDidChange()
	}

	func scrollViewDidEndDragging(_ scrollView: UIScrollView, willDecelerate decelerate: Bool) {
		guard !decelerate else { return }
		self.commitPage()
	}

	func scrollViewDidEndDecelerating(_ scrollView: UIScrollView) {
		self.commitPage()
	}

	func scrollViewDidEndScrollingAnimation(_ scrollView: UIScrollView) {
		self.commitPage()
	}
}

// MARK: - KPillBarDelegate
extension KPagedViewController: KPillBarDelegate {
	func pillBar(_ pillBar: KPillBar, didSelectItemAt index: Int) {
		self.scrollToPage(at: index, animated: true)
	}
}
