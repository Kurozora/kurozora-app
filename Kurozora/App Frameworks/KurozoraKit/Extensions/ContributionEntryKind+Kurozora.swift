//
//  ContributionEntryKind+Kurozora.swift
//  Kurozora
//
//  Created by Khoren Katklian on 16/12/2026.
//  Copyright © 2026 Kurozora. All rights reserved.
//

import KurozoraKit
import UIKit

extension ContributionEntryKind {
	/// The kinds of entries people can suggest from a search.
	static let suggestibleKinds: [ContributionEntryKind] = [.show, .literature, .game, .person, .character]

	/// The title of the action that suggests a new entry of the kind.
	var suggestNewEntryTitle: String {
		switch self {
		case .show:
			return L10n.suggestNewAnime
		case .literature:
			return L10n.suggestNewManga
		case .game:
			return L10n.suggestNewGame
		case .person:
			return L10n.suggestNewPerson
		case .character:
			return L10n.suggestNewCharacter
		case .season:
			return L10n.suggestNewSeason
		case .episode:
			return L10n.suggestNewEpisode
		case .studio, .song, .franchise, .tag, .genre, .theme, .platform, .player, .provider:
			return L10n.suggestNewCatalogEntry
		}
	}

	/// Whether only editors can edit entries of the kind.
	var isEditorOnly: Bool {
		switch self {
		case .genre, .theme, .platform, .player, .provider:
			return true
		case .show, .literature, .game, .season, .episode, .person, .character, .studio, .song, .franchise, .tag:
			return false
		}
	}

	/// Whether staff can delete and merge entries of the kind.
	var isRemovable: Bool {
		switch self {
		case .show, .literature, .game, .season, .episode, .person, .character:
			return true
		case .studio, .song, .franchise, .tag, .genre, .theme, .platform, .player, .provider:
			return false
		}
	}

	/// The title of the editor of a new entry of the kind.
	var newEntryEditorTitle: String {
		switch self {
		case .show:
			return L10n.newAnimeEditorTitle
		case .literature:
			return L10n.newMangaEditorTitle
		case .game:
			return L10n.newGameEditorTitle
		case .person:
			return L10n.newPersonEditorTitle
		case .character:
			return L10n.newCharacterEditorTitle
		case .season:
			return L10n.newSeasonEditorTitle
		case .episode:
			return L10n.newEpisodeEditorTitle
		case .studio, .song, .franchise, .tag, .genre, .theme, .platform, .player, .provider:
			return L10n.newEntryEditorTitle
		}
	}

	/// The menu that opens the catalog editor for an entry.
	///
	/// - Parameters:
	///    - entryID: The identifier of the entry.
	///    - viewController: The view controller that presents the editor.
	///
	/// - Returns: The menu when the signed in user can suggest changes.
	func suggestEditMenu(entryID: KurozoraItemID, in viewController: UIViewController) -> UIMenu? {
		guard self.isEditorOnly ? User.current?.attributes.canEditCatalog == true : User.current?.attributes.canContribute == true else { return nil }

		let suggestEditAction = UIAction(title: L10n.suggestAnEdit, image: .Symbols.personAndPencilAndRulerFill) { _ in
			Self.presentCatalogEditor(for: .entry(self, entryID.rawValue), title: L10n.suggestAnEdit, in: viewController)
		}
		return UIMenu(title: "", options: .displayInline, children: [suggestEditAction])
	}

	/// The menu of the catalog editor with the tools for an entry.
	///
	/// - Parameters:
	///    - entryID: The identifier of the entry.
	///    - viewController: The editor of the entry.
	///
	/// - Returns: The menu.
	func editorMenu(entryID: String, in viewController: UIViewController) -> UIMenu {
		var newEntryActions: [UIAction] = []
		var episodeActions: [UIAction] = []
		var entryActions: [UIAction] = []
		var removalActions: [UIAction] = []

		switch self {
		case .show:
			newEntryActions.append(UIAction(title: L10n.suggestNewSeason, image: UIImage(systemName: "plus.rectangle.on.rectangle")) { [weak viewController] _ in
				guard let viewController = viewController else { return }
				Self.presentCatalogEditor(for: .newSeason(showID: entryID), title: L10n.newSeasonEditorTitle, in: viewController)
			})
		case .season:
			newEntryActions.append(UIAction(title: L10n.suggestNewEpisode, image: UIImage(systemName: "plus.rectangle.on.rectangle")) { [weak viewController] _ in
				guard let viewController = viewController else { return }
				Self.presentCatalogEditor(for: .newEpisode(seasonID: entryID), title: L10n.newEpisodeEditorTitle, in: viewController)
			})
		default:
			break
		}

		if User.current?.attributes.canEditCatalog == true {
			switch self {
			case .season:
				episodeActions.append(UIAction(title: L10n.episodeTools, image: UIImage(systemName: "wrench.and.screwdriver")) { [weak viewController] _ in
					viewController?.show(EpisodeToolsViewController(seasonID: entryID), sender: nil)
				})
				episodeActions.append(UIAction(title: L10n.renumberEpisodes, image: UIImage(systemName: "list.number")) { [weak viewController] _ in
					viewController?.show(RenumberEpisodesViewController(seasonID: entryID), sender: nil)
				})
			default:
				break
			}

			entryActions.append(UIAction(title: L10n.entryHistory, image: UIImage(systemName: "clock.arrow.circlepath")) { [weak viewController] _ in
				viewController?.show(StaffContributionsViewController(list: .history(self, entryID)), sender: nil)
			})
			entryActions.append(UIAction(title: L10n.entryLocks, image: UIImage(systemName: "lock")) { [weak viewController] _ in
				viewController?.show(EntryLocksViewController(kind: self, entryID: entryID), sender: nil)
			})

			switch self {
			case .show, .literature, .game, .person, .character, .studio:
				entryActions.append(UIAction(title: L10n.refreshFromSources, image: UIImage(systemName: "arrow.clockwise")) { [weak viewController] _ in
					viewController?.show(RefreshSourcesViewController(kind: self, entryID: entryID), sender: nil)
				})
			default:
				break
			}
		} else {
			entryActions.append(UIAction(title: L10n.yourContributions, image: UIImage(systemName: "checkmark.seal")) { [weak viewController] _ in
				viewController?.show(YourContributionsViewController(), sender: nil)
			})
		}

		if User.current?.attributes.canAdminister == true, self.isRemovable {
			removalActions.append(UIAction(title: L10n.mergeEntry, image: UIImage(systemName: "arrow.triangle.merge")) { [weak viewController] _ in
				viewController?.show(EntryRemovalViewController(action: .merge, kind: self, entryID: entryID), sender: nil)
			})
			removalActions.append(UIAction(title: L10n.deleteEntry, image: UIImage(systemName: "trash"), attributes: .destructive) { [weak viewController] _ in
				viewController?.show(EntryRemovalViewController(action: .delete, kind: self, entryID: entryID), sender: nil)
			})
		}

		let sections = [newEntryActions, episodeActions, entryActions, removalActions]
			.filter { !$0.isEmpty }
			.map { UIMenu(title: "", options: .displayInline, children: $0) }
		return UIMenu(title: "", children: sections)
	}

	/// Presents the catalog editor for the given target.
	///
	/// - Parameters:
	///    - target: What the editor suggests changes to.
	///    - title: The title of the editor.
	///    - viewController: The view controller that presents the editor.
	static func presentCatalogEditor(for target: CatalogEditorTarget, title: String, in viewController: UIViewController) {
		let catalogEditorViewController = CatalogEditorViewController(target: target, title: title)

		switch viewController.traitCollection.horizontalSizeClass {
		case .regular:
			let catalogEditorSplitViewController = CatalogEditorSplitViewController(editorViewController: catalogEditorViewController)
			catalogEditorSplitViewController.modalPresentationStyle = .fullScreen
			viewController.present(catalogEditorSplitViewController, animated: true)
		default:
			viewController.present(KNavigationController(rootViewController: catalogEditorViewController), animated: true)
		}
	}
}
