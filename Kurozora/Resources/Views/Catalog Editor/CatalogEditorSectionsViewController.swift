//
//  CatalogEditorSectionsViewController.swift
//  Kurozora
//
//  Created by Khoren Katklian on 16/12/2026.
//  Copyright © 2026 Kurozora. All rights reserved.
//

import UIKit

/// The delegate of the sidebar of the catalog editor's sections.
protocol CatalogEditorSectionsViewControllerDelegate: AnyObject {
	/// Tells the delegate a section was picked.
	///
	/// - Parameters:
	///    - viewController: The sidebar.
	///    - index: The index of the picked section.
	func catalogEditorSectionsViewController(_ viewController: CatalogEditorSectionsViewController, didSelectSectionAt index: Int)
}

/// The sidebar that lists the catalog editor's sections.
class CatalogEditorSectionsViewController: KCollectionViewController {
	// MARK: - Properties
	override var prefersRefreshControlDisabled: Bool {
		return true
	}

	override var prefersActivityIndicatorHidden: Bool {
		return true
	}

	/// The names of the sections.
	private var sectionNames: [String] = []

	/// The index of the section in view.
	private var selectedIndex = 0

	/// The object told when a section is picked.
	weak var delegate: CatalogEditorSectionsViewControllerDelegate?

	/// The data source of the sections.
	private var dataSource: UICollectionViewDiffableDataSource<Int, Int>!

	// MARK: - Initializers
	/// Creates an empty sidebar.
	override init() {
		super.init()
		self.title = L10n.catalogEditorSections
	}

	@available(*, unavailable)
	required init?(coder: NSCoder) {
		fatalError("init(coder:) has not been implemented")
	}

	// MARK: - View
	override func viewDidLoad() {
		super.viewDidLoad()

		self.clearsSelectionOnViewWillAppear = false
		self.navigationItem.largeTitleDisplayMode = .never
		self.configureBackground()
		self.configureDataSource()
	}

	override func themeWillReload() {
		super.themeWillReload()

		DispatchQueue.main.async { [weak self] in
			guard let self = self else { return }

			if let collectionViewLayout = self.createLayout() {
				self.collectionView.collectionViewLayout = collectionViewLayout
			}

			self.configureBackground()
			self.reconfigureSections()
		}
	}

	// MARK: - Functions
	/// Lets the sidebar's glass show through on systems that draw it.
	private func configureBackground() {
		if #available(iOS 26.0, macOS 26.0, tvOS 26.0, visionOS 26.0, watchOS 26.0, *) {
			self.view.theme_backgroundColor = nil
			self.view.backgroundColor = .clear
			self.collectionView.backgroundColor = .clear
		}
	}

	/// Shows the given sections.
	///
	/// - Parameter sectionNames: The names of the sections.
	func show(_ sectionNames: [String]) {
		self.sectionNames = sectionNames
		self.selectedIndex = 0

		var snapshot = NSDiffableDataSourceSnapshot<Int, Int>()
		snapshot.appendSections([0])
		snapshot.appendItems(Array(sectionNames.indices))
		self.dataSource.applySnapshotUsingReloadData(snapshot) { [weak self] in
			guard let self = self else { return }
			self.markSelectedSection()
		}
	}

	/// Marks a section as the one in view.
	///
	/// - Parameter index: The index of the section.
	func select(sectionAt index: Int) {
		guard self.sectionNames.indices.contains(index), index != self.selectedIndex else { return }

		self.selectedIndex = index
		self.markSelectedSection()
	}

	/// Selects the row of the section in view.
	private func markSelectedSection() {
		guard self.sectionNames.indices.contains(self.selectedIndex) else { return }
		self.collectionView.selectItem(at: IndexPath(item: self.selectedIndex, section: 0), animated: false, scrollPosition: [])
	}

	/// Redraws the rows with the current theme.
	private func reconfigureSections() {
		var snapshot = self.dataSource.snapshot()
		snapshot.reconfigureItems(snapshot.itemIdentifiers)
		self.dataSource.apply(snapshot, animatingDifferences: false) { [weak self] in
			guard let self = self else { return }
			self.markSelectedSection()
		}
	}
}

// MARK: - KCollectionViewDataSource
extension CatalogEditorSectionsViewController {
	override func configureDataSource() {
		let cellRegistration = UICollectionView.CellRegistration<UICollectionViewListCell, Int> { [weak self] cell, _, index in
			let name = self?.sectionNames[safe: index] ?? ""

			cell.configurationUpdateHandler = { cell, state in
				let isMarked = state.isSelected || state.isHighlighted

				var contentConfiguration = UIListContentConfiguration.sidebarCell().updated(for: state)
				contentConfiguration.text = name
				contentConfiguration.textProperties.numberOfLines = 0
				contentConfiguration.textProperties.color = isMarked ? KThemePicker.tintedButtonTextColor.colorValue : KThemePicker.textColor.colorValue
				contentConfiguration.directionalLayoutMargins = NSDirectionalEdgeInsets(top: 10.0, leading: 10.0, bottom: 10.0, trailing: 10.0)
				cell.contentConfiguration = contentConfiguration

				var backgroundConfiguration = UIBackgroundConfiguration.listSidebarCell().updated(for: state)
				backgroundConfiguration.backgroundColor = isMarked ? KThemePicker.tintColor.colorValue : .clear
				backgroundConfiguration.cornerRadius = max(cell.bounds.height, 44.0) / 2
				cell.backgroundConfiguration = backgroundConfiguration
			}
		}

		self.dataSource = UICollectionViewDiffableDataSource<Int, Int>(collectionView: self.collectionView) { collectionView, indexPath, index in
			return collectionView.dequeueConfiguredReusableCell(using: cellRegistration, for: indexPath, item: index)
		}
	}
}

// MARK: - KCollectionViewDelegateLayout
extension CatalogEditorSectionsViewController {
	override func createLayout() -> UICollectionViewLayout? {
		return UICollectionViewCompositionalLayout { _, layoutEnvironment in
			var listConfiguration = UICollectionLayoutListConfiguration(appearance: .sidebar)
			listConfiguration.showsSeparators = false

			if #available(iOS 26.0, macOS 26.0, tvOS 26.0, visionOS 26.0, watchOS 26.0, *) {
				listConfiguration.backgroundColor = .clear
			} else {
				listConfiguration.backgroundColor = KThemePicker.backgroundColor.colorValue
			}

			let section = NSCollectionLayoutSection.list(using: listConfiguration, layoutEnvironment: layoutEnvironment)
			section.contentInsets.top = 10.0
			return section
		}
	}
}

// MARK: - UICollectionViewDelegate
extension CatalogEditorSectionsViewController {
	override func collectionView(_ collectionView: UICollectionView, didSelectItemAt indexPath: IndexPath) {
		self.selectedIndex = indexPath.item
		self.delegate?.catalogEditorSectionsViewController(self, didSelectSectionAt: indexPath.item)
	}
}
