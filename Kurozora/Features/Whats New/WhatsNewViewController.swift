//
//  WhatsNewViewController.swift
//  Kurozora
//
//  Created by Khoren Katklian on 19/12/2026.
//  Copyright © 2026 Kurozora. All rights reserved.
//

import UIKit

/// A screen presenting the features added in the current version of the app.
final class WhatsNewViewController: KViewController {
	// MARK: - Enums
	/// The ways the screen arranges its content.
	private enum Layout: Equatable {
		/// The app icon, title and features in one column.
		case list

		/// The app icon and title above the features in two columns.
		case grid

		/// The app icon and title on one side of the fold and the features on the other.
		case pages(division: CGRect, size: CGSize, safeAreaInsets: UIEdgeInsets)
	}

	// MARK: - Views
	/// The scroll view holding the features.
	private let scrollView = UIScrollView()

	/// The stack view holding the scrolling content.
	private let contentStackView = UIStackView()

	/// The stack view holding the app icon and title.
	private let headerStackView = UIStackView()

	/// The image view showing the app icon in use.
	private let appIconImageView = IconImageView(frame: .zero)

	/// The label showing the screen's title.
	private let titleLabel = KLabel()

	/// The stack view holding the rows of features.
	private let itemsStackView = UIStackView()

	/// The view showing a Kuro-chan sticker after the last feature.
	private let endOfListView = EndOfListView()

	/// The view holding the privacy policy link and the continue button at the bottom of the screen.
	private let buttonContainerView = UIView()

	/// The button showing the privacy policy.
	private let privacyPolicyButton = KButton()

	/// The button dismissing the screen.
	private let continueButton = KTintedButton()

	// MARK: - Properties
	/// The key of the last app version that showed What's New.
	private static let presentedVersionKey = "LatestAppVersionPresented"

	/// The version of the app.
	private static var appVersion: String? {
		return Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String
	}

	/// Whether the app moved to a new major version since What's New was last shown.
	static var shouldPresent: Bool {
		guard let appVersion = Self.appVersion else { return false }
		guard let presentedVersion = UserDefaults.standard.string(forKey: Self.presentedVersionKey) else { return true }

		guard
			let appMajorVersion = appVersion.split(separator: ".").first.flatMap({ Int($0) }),
			let presentedMajorVersion = presentedVersion.split(separator: ".").first.flatMap({ Int($0) })
		else {
			return false
		}

		return appMajorVersion > presentedMajorVersion
	}

	/// The views showing the features.
	private let itemViews: [WhatsNewItemView]

	/// The arrangement of the content on screen.
	private var layout: Layout?

	/// The constraints placing the content for the current layout.
	private var layoutConstraints: [NSLayoutConstraint] = []

	/// The constraint setting the preferred width of the scrolling content.
	private lazy var contentWidthConstraint: NSLayoutConstraint = {
		let contentWidthConstraint = self.contentStackView.widthAnchor.constraint(equalToConstant: 480.0)
		contentWidthConstraint.priority = .defaultHigh
		return contentWidthConstraint
	}()

	// MARK: - Initializers
	/// Creates a screen presenting the given features.
	///
	/// - Parameter items: The features to present.
	init(items: [WhatsNewItem]) {
		self.itemViews = items.map { item in
			let itemView = WhatsNewItemView()
			itemView.configure(using: item)
			return itemView
		}
		super.init(nibName: nil, bundle: nil)

		self.modalPresentationStyle = .formSheet
		self.preferredContentSize = CGSize(width: 880.0, height: 880.0)
	}

	required init?(coder: NSCoder) {
		fatalError("init(coder:) has not been implemented")
	}

	// MARK: - View
	override func viewDidLoad() {
		super.viewDidLoad()

		self.configureScrollView()
		self.configureHeaderView()
		self.configureButtonContainerView()
	}

	override func viewWillLayoutSubviews() {
		super.viewWillLayoutSubviews()

		self.updateLayout()
	}

	override func viewDidLayoutSubviews() {
		super.viewDidLayoutSubviews()

		self.updateScrollViewBottomInset()
	}

	// MARK: - Functions
	/// Sets up the scroll view holding the features and the sticker.
	private func configureScrollView() {
		self.scrollView.translatesAutoresizingMaskIntoConstraints = false
		self.scrollView.alwaysBounceVertical = true
		self.view.addSubview(self.scrollView)

		self.itemsStackView.axis = .vertical
		self.itemsStackView.spacing = 24.0

		self.contentStackView.translatesAutoresizingMaskIntoConstraints = false
		self.contentStackView.axis = .vertical
		self.contentStackView.spacing = 24.0
		self.contentStackView.addArrangedSubview(self.itemsStackView)
		self.contentStackView.addArrangedSubview(self.endOfListView)
		self.scrollView.addSubview(self.contentStackView)

		let horizontalMargin: CGFloat = 20.0

		NSLayoutConstraint.activate([
			self.scrollView.leadingAnchor.constraint(equalTo: self.view.leadingAnchor),
			self.scrollView.trailingAnchor.constraint(equalTo: self.view.trailingAnchor),
			self.scrollView.contentLayoutGuide.widthAnchor.constraint(equalTo: self.scrollView.frameLayoutGuide.widthAnchor),

			self.contentStackView.topAnchor.constraint(equalTo: self.scrollView.contentLayoutGuide.topAnchor, constant: 48.0),
			self.contentStackView.bottomAnchor.constraint(equalTo: self.scrollView.contentLayoutGuide.bottomAnchor),
			self.contentStackView.leadingAnchor.constraint(greaterThanOrEqualTo: self.scrollView.safeAreaLayoutGuide.leadingAnchor, constant: horizontalMargin),
			self.contentStackView.trailingAnchor.constraint(lessThanOrEqualTo: self.scrollView.safeAreaLayoutGuide.trailingAnchor, constant: -horizontalMargin),
			self.contentWidthConstraint,
		])
	}

	/// Sets up the app icon in use above the screen's title.
	private func configureHeaderView() {
		self.appIconImageView.translatesAutoresizingMaskIntoConstraints = false
		self.appIconImageView.image = .appIconPreview(named: UserSettings.appIcon)
		self.appIconImageView.contentMode = .scaleAspectFill
		self.appIconImageView.layerCornerRadius = 16.0
		self.appIconImageView.isAccessibilityElement = false

		let appIconContainerView = UIView()
		appIconContainerView.addSubview(self.appIconImageView)

		self.titleLabel.text = L10n.whatsNew
		self.titleLabel.font = UIFontMetrics(forTextStyle: .title2).scaledFont(for: .systemFont(ofSize: 22.0, weight: .bold))
		self.titleLabel.adjustsFontForContentSizeCategory = true
		self.titleLabel.textAlignment = .center
		self.titleLabel.numberOfLines = 0
		self.titleLabel.accessibilityTraits = .header

		self.headerStackView.translatesAutoresizingMaskIntoConstraints = false
		self.headerStackView.axis = .vertical
		self.headerStackView.spacing = 24.0
		self.headerStackView.addArrangedSubview(appIconContainerView)
		self.headerStackView.addArrangedSubview(self.titleLabel)

		let appIconSize: CGFloat = 72.0

		NSLayoutConstraint.activate([
			self.appIconImageView.topAnchor.constraint(equalTo: appIconContainerView.topAnchor),
			self.appIconImageView.bottomAnchor.constraint(equalTo: appIconContainerView.bottomAnchor),
			self.appIconImageView.centerXAnchor.constraint(equalTo: appIconContainerView.centerXAnchor),
			self.appIconImageView.widthAnchor.constraint(equalToConstant: appIconSize),
			self.appIconImageView.heightAnchor.constraint(equalToConstant: appIconSize),
		])
	}

	/// Pins the privacy policy link and the continue button to the bottom of the screen.
	private func configureButtonContainerView() {
		self.buttonContainerView.translatesAutoresizingMaskIntoConstraints = false
		self.view.addSubview(self.buttonContainerView)

		self.privacyPolicyButton.translatesAutoresizingMaskIntoConstraints = false
		self.privacyPolicyButton.setTitle(L10n.aboutKurozoraAndPrivacy, for: .normal)
		self.privacyPolicyButton.titleLabel?.font = .preferredFont(forTextStyle: .body)
		self.privacyPolicyButton.titleLabel?.adjustsFontForContentSizeCategory = true
		self.privacyPolicyButton.titleLabel?.numberOfLines = 0
		self.privacyPolicyButton.titleLabel?.lineBreakMode = .byWordWrapping
		self.privacyPolicyButton.titleLabel?.textAlignment = .center
		self.privacyPolicyButton.addAction(UIAction { [weak self] _ in
			guard let self = self else { return }
			self.showPrivacyPolicy()
		}, for: .primaryActionTriggered)
		self.buttonContainerView.addSubview(self.privacyPolicyButton)

		self.continueButton.translatesAutoresizingMaskIntoConstraints = false
		self.continueButton.setTitle(L10n.continue, for: .normal)
		self.continueButton.addAction(UIAction { [weak self] _ in
			guard let self = self else { return }
			self.dismissWhatsNew()
		}, for: .primaryActionTriggered)
		self.buttonContainerView.addSubview(self.continueButton)

		let scrollViewBottomConstraint: NSLayoutConstraint

		if #available(iOS 26.0, macCatalyst 26.0, *) {
			self.continueButton.configuration?.cornerStyle = .capsule
			self.scrollView.bottomEdgeEffect.style = .soft

			let interaction = UIScrollEdgeElementContainerInteraction()
			interaction.scrollView = self.scrollView
			interaction.edge = .bottom
			self.buttonContainerView.addInteraction(interaction)

			scrollViewBottomConstraint = self.scrollView.bottomAnchor.constraint(equalTo: self.view.bottomAnchor)
		} else {
			self.continueButton.layerCornerRadius = 25.0

			scrollViewBottomConstraint = self.scrollView.bottomAnchor.constraint(equalTo: self.buttonContainerView.topAnchor)
		}

		let continueButtonWidthConstraint = self.continueButton.widthAnchor.constraint(equalTo: self.contentStackView.widthAnchor)
		continueButtonWidthConstraint.priority = .defaultHigh

		NSLayoutConstraint.activate([
			scrollViewBottomConstraint,

			self.buttonContainerView.leadingAnchor.constraint(equalTo: self.view.leadingAnchor),
			self.buttonContainerView.trailingAnchor.constraint(equalTo: self.view.trailingAnchor),
			self.buttonContainerView.bottomAnchor.constraint(equalTo: self.view.bottomAnchor),

			self.privacyPolicyButton.topAnchor.constraint(equalTo: self.buttonContainerView.topAnchor, constant: 12.0),
			self.privacyPolicyButton.centerXAnchor.constraint(equalTo: self.contentStackView.centerXAnchor),
			self.privacyPolicyButton.widthAnchor.constraint(lessThanOrEqualTo: self.continueButton.widthAnchor),

			self.continueButton.topAnchor.constraint(equalTo: self.privacyPolicyButton.bottomAnchor, constant: 8.0),
			self.continueButton.centerXAnchor.constraint(equalTo: self.contentStackView.centerXAnchor),
			self.continueButton.widthAnchor.constraint(lessThanOrEqualToConstant: 480.0),
			continueButtonWidthConstraint,
			self.continueButton.bottomAnchor.constraint(equalTo: self.view.safeAreaLayoutGuide.bottomAnchor, constant: -20.0),
			self.continueButton.heightAnchor.constraint(equalToConstant: 50.0),
		])
	}

	/// Fills the display with the screen when the display has a fold.
	///
	/// - Parameter viewController: The view controller presenting the screen.
	func adaptPresentation(to viewController: UIViewController) {
		guard #available(iOS 27.1, macCatalyst 27.1, *), !viewController.view.reservedRegions(kind: .division, options: .includeInactive).isEmpty else { return }

		self.modalPresentationStyle = .fullScreen
	}

	/// Rearranges the content when its space or the fold it spans changes.
	private func updateLayout() {
		let layout = self.fittingLayout()
		guard layout != self.layout else { return }

		self.layout = layout
		NSLayoutConstraint.deactivate(self.layoutConstraints)

		switch layout {
		case .list:
			self.placeHeader(onOwnPage: false)
			self.arrangeItems(inColumns: 1)
			self.contentWidthConstraint.constant = 480.0
			self.layoutConstraints = self.singlePageLayoutConstraints()
		case .grid:
			self.placeHeader(onOwnPage: false)
			self.arrangeItems(inColumns: 2)
			self.contentWidthConstraint.constant = 880.0
			self.layoutConstraints = self.singlePageLayoutConstraints()
		case .pages(let division, let size, let safeAreaInsets):
			self.placeHeader(onOwnPage: true)
			self.arrangeItems(inColumns: 1)
			self.contentWidthConstraint.constant = 480.0
			self.layoutConstraints = self.twoPageLayoutConstraints(division: division, size: size, safeAreaInsets: safeAreaInsets)
		}

		NSLayoutConstraint.activate(self.layoutConstraints)
	}

	/// The layout fitting the screen's width and the fold it spans.
	///
	/// - Returns: The layout for the screen.
	private func fittingLayout() -> Layout {
		let size = self.view.bounds.size

		if #available(iOS 27.1, macCatalyst 27.1, *), self.modalPresentationStyle == .fullScreen, let division = self.view.reservedRegions(kind: .division, options: .includeInactive).first {
			let minimumPageLength: CGFloat = 320.0
			let isFoldVertical = division.frame.height > division.frame.width
			let firstPageLength = isFoldVertical ? division.frame.minX : division.frame.minY
			let secondPageLength = isFoldVertical ? size.width - division.frame.maxX : size.height - division.frame.maxY

			if min(firstPageLength, secondPageLength) >= minimumPageLength {
				return .pages(division: division.frame, size: size, safeAreaInsets: self.view.safeAreaInsets)
			}
		}

		return self.traitCollection.horizontalSizeClass == .regular ? .grid : .list
	}

	/// Moves the app icon and title above the features or onto their own page.
	///
	/// - Parameter isOnOwnPage: Whether the app icon and title get their own page.
	private func placeHeader(onOwnPage isOnOwnPage: Bool) {
		if isOnOwnPage {
			guard self.headerStackView.superview !== self.view else { return }

			self.contentStackView.removeArrangedSubview(self.headerStackView)
			self.headerStackView.removeFromSuperview()
			self.view.addSubview(self.headerStackView)
		} else {
			guard self.headerStackView.superview !== self.contentStackView else { return }

			self.headerStackView.removeFromSuperview()
			self.contentStackView.insertArrangedSubview(self.headerStackView, at: 0)
			self.contentStackView.setCustomSpacing(40.0, after: self.headerStackView)
		}
	}

	/// Lays out the features in rows of the given number of columns.
	///
	/// - Parameter columns: The number of features in each row.
	private func arrangeItems(inColumns columns: Int) {
		for rowView in self.itemsStackView.arrangedSubviews {
			self.itemsStackView.removeArrangedSubview(rowView)
			rowView.removeFromSuperview()
		}

		for rowStartIndex in stride(from: 0, to: self.itemViews.count, by: columns) {
			let rowStackView = UIStackView()
			rowStackView.axis = .horizontal
			rowStackView.alignment = .top
			rowStackView.distribution = .fillEqually
			rowStackView.spacing = 32.0

			for index in rowStartIndex ..< rowStartIndex + columns {
				rowStackView.addArrangedSubview(index < self.itemViews.count ? self.itemViews[index] : UIView())
			}

			self.itemsStackView.addArrangedSubview(rowStackView)
		}
	}

	/// The constraints centering the scrolling content on the whole screen.
	///
	/// - Returns: The constraints for a single page.
	private func singlePageLayoutConstraints() -> [NSLayoutConstraint] {
		return [
			self.scrollView.topAnchor.constraint(equalTo: self.view.topAnchor),
			self.contentStackView.centerXAnchor.constraint(equalTo: self.scrollView.safeAreaLayoutGuide.centerXAnchor),
		]
	}

	/// The constraints placing the app icon and title and the features on opposite sides of the fold.
	///
	/// - Parameters:
	///    - division: The frame of the fold.
	///    - size: The size of the screen.
	///    - safeAreaInsets: The insets of the screen's safe area.
	///
	/// - Returns: The constraints for both pages.
	private func twoPageLayoutConstraints(division: CGRect, size: CGSize, safeAreaInsets: UIEdgeInsets) -> [NSLayoutConstraint] {
		let horizontalMargin: CGFloat = 20.0

		if division.width > division.height {
			return [
				self.headerStackView.centerXAnchor.constraint(equalTo: self.view.centerXAnchor),
				self.headerStackView.centerYAnchor.constraint(equalTo: self.view.topAnchor, constant: division.minY / 2.0),
				self.headerStackView.widthAnchor.constraint(lessThanOrEqualToConstant: min(480.0, size.width - horizontalMargin * 2.0)),

				self.scrollView.topAnchor.constraint(equalTo: self.view.topAnchor, constant: division.maxY),
				self.contentStackView.centerXAnchor.constraint(equalTo: self.scrollView.safeAreaLayoutGuide.centerXAnchor),
			]
		}

		let isRightToLeft = self.view.effectiveUserInterfaceLayoutDirection == .rightToLeft
		let leftPageMinX = safeAreaInsets.left
		let leftPageMaxX = division.minX
		let rightPageMinX = division.maxX
		let rightPageMaxX = size.width - safeAreaInsets.right
		let headerPageMinX = isRightToLeft ? rightPageMinX : leftPageMinX
		let headerPageMaxX = isRightToLeft ? rightPageMaxX : leftPageMaxX
		let listPageMinX = isRightToLeft ? leftPageMinX : rightPageMinX
		let listPageMaxX = isRightToLeft ? leftPageMaxX : rightPageMaxX

		return [
			self.headerStackView.centerXAnchor.constraint(equalTo: self.view.leftAnchor, constant: (headerPageMinX + headerPageMaxX) / 2.0),
			self.headerStackView.centerYAnchor.constraint(equalTo: self.view.centerYAnchor),
			self.headerStackView.widthAnchor.constraint(lessThanOrEqualToConstant: max(0.0, headerPageMaxX - headerPageMinX - horizontalMargin * 2.0)),

			self.scrollView.topAnchor.constraint(equalTo: self.view.topAnchor),
			self.contentStackView.centerXAnchor.constraint(equalTo: self.view.leftAnchor, constant: (listPageMinX + listPageMaxX) / 2.0),
			self.contentStackView.widthAnchor.constraint(lessThanOrEqualToConstant: max(0.0, listPageMaxX - listPageMinX - horizontalMargin * 2.0)),
		]
	}

	/// Keeps the last feature and sticker clear of the continue button.
	private func updateScrollViewBottomInset() {
		let bottomInset = max(0.0, self.scrollView.frame.maxY - self.buttonContainerView.frame.minY - self.scrollView.safeAreaInsets.bottom)

		guard self.scrollView.contentInset.bottom != bottomInset else { return }

		self.scrollView.contentInset.bottom = bottomInset
		self.scrollView.verticalScrollIndicatorInsets.bottom = bottomInset
	}

	/// Shows the privacy policy over the screen.
	private func showPrivacyPolicy() {
		let kNavigationController = KNavigationController(rootViewController: LegalViewController())
		self.present(kNavigationController, animated: true)
	}

	/// Saves the app version as presented and dismisses the screen.
	private func dismissWhatsNew() {
		UserDefaults.standard.set(Self.appVersion, forKey: Self.presentedVersionKey)
		self.dismiss(animated: true)
	}
}
