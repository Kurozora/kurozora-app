//
//  LibraryViewController+Views.swift
//  Kurozora
//
//  Created by Khoren Katklian on 19/04/2026.
//  Copyright © 2026 Kurozora. All rights reserved.
//

import KurozoraKit
import UIKit

// MARK: - Configuration
extension LibraryViewController {
	/// Builds and wires every view owned by the controller.
	func configureView() {
		self.configureNavigationItems()
		self.configureViews()
		self.configureViewHierarchy()
		self.configureViewConstraints()
	}

	/// Configures the content-region views that sit below the navigation bar.
	private func configureViews() {
		self.configureSectionIndexScrubber()
		self.configureLibraryKindSegmentedControl()
		self.configureLibraryKindBarButtonItem()
		self.configureToolbar()
		self.configureBatchEditBarButtonItems()
		self.configureBottomActionContainer()
	}

	/// Configures the sort type bar button item.
	private func configureSortTypeBarButtonItem() {
		self.sortTypeBarButtonItem.title = L10n.sort
		self.sortTypeBarButtonItem.image = UIImage(systemName: "line.3.horizontal.decrease.circle")
	}

	/// Configures the search bar button item that presents library-scoped search.
	private func configureSearchBarButtonItem() {
		self.searchBarButtonItem.title = L10n.searchLibrary
		self.searchBarButtonItem.image = UIImage(systemName: "magnifyingglass")
		self.searchBarButtonItem.accessibilityLabel = L10n.searchLibrary
		self.searchBarButtonItem.primaryAction = UIAction { [weak self] _ in
			guard let self = self else { return }
			self.presentLibrarySearch()
		}
	}

	/// Configures the more bar button item.
	private func configureMoreBarButtonItem() {
		self.moreBarButtonItem.title = L10n.more
		self.moreBarButtonItem.image = UIImage(systemName: "ellipsis.circle")
	}

	/// Configures the profile bar button item.
	private func configureProfileBarButtonItem() {
		self.profileBarButtonItem = ProfileBarButtonItem(primaryAction: UIAction { [weak self] _ in
			guard let self = self else { return }

			guard KNetworkManager.isConnected else {
				self.presentOfflineSettings()
				return
			}

			Task {
				await self.segueToProfile()
			}
		})

		self.updateProfileBarButtonItemLabel()

		if let profileBarButtonItem = self.profileBarButtonItem {
			self.navigationItem.rightBarButtonItems?.insert(profileBarButtonItem, at: 0)
		}

		self.configureUserDetails()
	}

	/// Labels the profile bar button item for what it opens.
	func updateProfileBarButtonItemLabel() {
		self.profileBarButtonItem?.accessibilityLabel = KNetworkManager.isConnected ? L10n.profile : L10n.settings
	}

	/// Configures the navigation items hosted by the view's navigation bar.
	fileprivate func configureNavigationItems() {
		self.configureSortTypeBarButtonItem()
		self.configureSearchBarButtonItem()
		self.configureMoreBarButtonItem()
		self.configureProfileBarButtonItem()
	}

	/// Configures the secondary toolbar that holds the library-kind segmented control.
	private func configureToolbar() {
		self.toolbar.translatesAutoresizingMaskIntoConstraints = false
		self.toolbar.delegate = self
		self.toolbar.isTranslucent = false
		self.toolbar.backgroundColor = .clear
		self.toolbar.barStyle = .default
		self.toolbar.theme_tintColor = KThemePicker.tintColor.rawValue
		self.toolbar.theme_barTintColor = KThemePicker.barTintColor.rawValue
	}

	/// Configures the bar-button items that participate in batch-edit chrome.
	private func configureBatchEditBarButtonItems() {
		self.cancelEditingBarButtonItem.image = UIImage(systemName: "xmark")
		self.cancelEditingBarButtonItem.style = .plain
		self.cancelEditingBarButtonItem.accessibilityLabel = L10n.cancel
		self.cancelEditingBarButtonItem.primaryAction = UIAction(image: UIImage(systemName: "xmark")) { [weak self] _ in
			self?.setEditing(false, animated: true)
		}

		self.selectAllBarButtonItem.title = L10n.selectAll
		self.selectAllBarButtonItem.style = .plain

		self.batchOverflowBarButtonItem.image = UIImage(systemName: "ellipsis.circle")
		self.batchOverflowBarButtonItem.accessibilityLabel = L10n.more
	}

	/// Configures the selection count label and the batch action items shown in the bottom toolbar.
	private func configureBottomActionContainer() {
		self.selectionCountLabel.font = .preferredFont(forTextStyle: .subheadline).bold
		self.selectionCountLabel.textAlignment = .center
		self.selectionCountLabel.theme_textColor = KThemePicker.textColor.rawValue
		self.selectionCountLabel.text = L10n.selectItems

		self.statusBatchBarButtonItem.title = L10n.moveTo
		self.statusBatchBarButtonItem.image = UIImage(systemName: "folder")

		self.deleteBatchBarButtonItem.title = L10n.delete
		self.deleteBatchBarButtonItem.image = UIImage(systemName: "trash")
		self.deleteBatchBarButtonItem.tintColor = .systemRed
	}

	/// Configures the bar button item that hosts the library-kind segmented control.
	private func configureLibraryKindBarButtonItem() {
		self.libraryKindBarButtonItem.customView = self.libraryKindSegmentedControl

		if #available(iOS 26.0, macOS 26.0, tvOS 26.0, visionOS 26.0, watchOS 26.0, *) {
			self.libraryKindBarButtonItem.hidesSharedBackground = true
		}
	}

	/// Configures the library-kind segmented control with one segment per ``LibraryKind``.
	private func configureLibraryKindSegmentedControl() {
		let items = LibraryKind.allCases.map { libraryKind in
			UIAction(title: libraryKind.stringValue) { [weak self] _ in
				guard let self = self else { return }
				self.libraryKindSegmentedControlDidChange(to: libraryKind)
			}
		}
		self.libraryKindSegmentedControl = UISegmentedControl(items: items)
		self.libraryKindSegmentedControl.selectedSegmentIndex = self.libraryKind.rawValue
	}

	/// Configures the strip of status symbols for jumping between the sections of the list.
	private func configureSectionIndexScrubber() {
		self.sectionIndexScrubber.translatesAutoresizingMaskIntoConstraints = false
		self.sectionIndexScrubber.accessibilityLabel = L10n.status
		self.sectionIndexScrubber.indexSelectedHandler = { [weak self] index in
			guard let self = self, let status = LibraryStatus.all[safe: index] else { return }
			(self.currentViewController as? LibraryListCollectionViewController)?.scrollToSection(of: status)
		}

		self.updateSectionIndexScrubberSections()
	}

	/// Adds the kind toolbar and the section index above the pages.
	private func configureViewHierarchy() {
		self.toolbar.setItems([self.libraryKindBarButtonItem], animated: false)
		self.view.addSubview(self.toolbar)
		self.view.addSubview(self.sectionIndexScrubber)
	}

	/// Activates the Auto Layout constraints for the kind toolbar and the section index.
	private func configureViewConstraints() {
		let listAreaLayoutGuide = UILayoutGuide()
		self.view.addLayoutGuide(listAreaLayoutGuide)

		let sectionIndexCenterYConstraint = self.sectionIndexScrubber.centerYAnchor.constraint(equalTo: listAreaLayoutGuide.centerYAnchor)
		sectionIndexCenterYConstraint.priority = .defaultHigh

		NSLayoutConstraint.activate([
			listAreaLayoutGuide.topAnchor.constraint(equalTo: self.toolbar.bottomAnchor),
			listAreaLayoutGuide.bottomAnchor.constraint(equalTo: self.view.safeAreaLayoutGuide.bottomAnchor),

			self.sectionIndexScrubber.trailingAnchor.constraint(equalTo: self.view.safeAreaLayoutGuide.trailingAnchor, constant: -4.0),
			self.sectionIndexScrubber.topAnchor.constraint(greaterThanOrEqualTo: self.toolbar.bottomAnchor, constant: 8.0),
			self.sectionIndexScrubber.bottomAnchor.constraint(lessThanOrEqualTo: self.view.safeAreaLayoutGuide.bottomAnchor, constant: -8.0),
			sectionIndexCenterYConstraint,
		])

		NSLayoutConstraint.activate([
			self.toolbar.topAnchor.constraint(equalTo: self.view.safeAreaLayoutGuide.topAnchor),
			self.toolbar.leadingAnchor.constraint(equalTo: self.view.safeAreaLayoutGuide.leadingAnchor),
			self.toolbar.trailingAnchor.constraint(equalTo: self.view.safeAreaLayoutGuide.trailingAnchor),
		])
	}
}

// MARK: - UIToolbarDelegate
extension LibraryViewController: UIToolbarDelegate {
	func position(for bar: UIBarPositioning) -> UIBarPosition {
		return .topAttached
	}
}
