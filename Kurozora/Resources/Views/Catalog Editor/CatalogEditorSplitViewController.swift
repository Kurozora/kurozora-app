//
//  CatalogEditorSplitViewController.swift
//  Kurozora
//
//  Created by Khoren Katklian on 16/12/2026.
//  Copyright © 2026 Kurozora. All rights reserved.
//

import UIKit

/// The catalog editor with a sidebar of its sections on wide screens.
class CatalogEditorSplitViewController: UISplitViewController {
	// MARK: - Properties
	/// The editor.
	let editorViewController: CatalogEditorViewController

	/// The sidebar of the editor's sections.
	private let sectionsViewController = CatalogEditorSectionsViewController()

	// MARK: - Initializers
	/// Creates a split view around the given editor.
	///
	/// - Parameter editorViewController: The editor.
	init(editorViewController: CatalogEditorViewController) {
		self.editorViewController = editorViewController
		super.init(style: .doubleColumn)
		self.sectionsViewController.delegate = self
		self.editorViewController.delegate = self
		self.setViewController(KNavigationController(rootViewController: self.sectionsViewController), for: .primary)
		self.setViewController(KNavigationController(rootViewController: editorViewController), for: .secondary)
	}

	@available(*, unavailable)
	required init?(coder: NSCoder) {
		fatalError("init(coder:) has not been implemented")
	}

	// MARK: - View
	override func viewDidLoad() {
		super.viewDidLoad()
		self.view.theme_backgroundColor = KThemePicker.backgroundColor.rawValue
		self.delegate = self
		self.preferredDisplayMode = .oneBesideSecondary
		self.preferredSplitBehavior = .tile
		self.displayModeButtonVisibility = .never
		self.presentsWithGesture = false
	}
}

// MARK: - UISplitViewControllerDelegate
extension CatalogEditorSplitViewController: UISplitViewControllerDelegate {
	func splitViewController(_ svc: UISplitViewController, topColumnForCollapsingToProposedTopColumn proposedTopColumn: UISplitViewController.Column) -> UISplitViewController.Column {
		return .secondary
	}
}

// MARK: - CatalogEditorSectionsViewControllerDelegate
extension CatalogEditorSplitViewController: CatalogEditorSectionsViewControllerDelegate {
	func catalogEditorSectionsViewController(_ viewController: CatalogEditorSectionsViewController, didSelectSectionAt index: Int) {
		self.editorViewController.scrollToSection(at: index)
	}
}

// MARK: - CatalogEditorViewControllerDelegate
extension CatalogEditorSplitViewController: CatalogEditorViewControllerDelegate {
	func catalogEditorViewControllerDidLoadSections(_ viewController: CatalogEditorViewController) {
		self.sectionsViewController.show(viewController.editorSections.map(\.name))
	}

	func catalogEditorViewController(_ viewController: CatalogEditorViewController, didScrollToSectionAt index: Int) {
		self.sectionsViewController.select(sectionAt: index)
	}

	func catalogEditorViewController(_ viewController: CatalogEditorViewController, isShowingTool: Bool) {
		guard !self.isCollapsed else { return }

		if isShowingTool {
			self.hide(.primary)
		} else {
			self.show(.primary)
		}
	}
}
