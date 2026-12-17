//
//  L10n+Contributions.swift
//  Kurozora
//
//  Created by Khoren Katklian on 16/12/2026.
//  Copyright © 2026 Kurozora. All rights reserved.
//

import Foundation

extension L10n {
	// MARK: - Catalog Editor
	/// The title of the action that opens the catalog editor.
	///
	/// - Tag: L10n-suggestAnEdit
	static var suggestAnEdit: String {
		L10n.resolve {
			String(
				localized: "Suggest an Edit",
				table: "Contributions",
				bundle: LanguageManager.shared.bundle,
				locale: LanguageManager.shared.locale,
				comment: "The title of the action that opens the editor of an anime, manga, game, season, episode, person, or character."
			)
		}
	}

	/// The title of the action that suggests a new season of a show.
	///
	/// - Tag: L10n-suggestNewSeason
	static var suggestNewSeason: String {
		L10n.resolve {
			String(
				localized: "Suggest a New Season",
				table: "Contributions",
				bundle: LanguageManager.shared.bundle,
				locale: LanguageManager.shared.locale,
				comment: "The title of the action that opens the editor of a new season of an anime."
			)
		}
	}

	/// The title of the action that suggests a new episode of a season.
	///
	/// - Tag: L10n-suggestNewEpisode
	static var suggestNewEpisode: String {
		L10n.resolve {
			String(
				localized: "Suggest a New Episode",
				table: "Contributions",
				bundle: LanguageManager.shared.bundle,
				locale: LanguageManager.shared.locale,
				comment: "The title of the action that opens the editor of a new episode of a season."
			)
		}
	}

	/// The title of the editor of a new season.
	///
	/// - Tag: L10n-newSeasonEditorTitle
	static var newSeasonEditorTitle: String {
		L10n.resolve {
			String(
				localized: "New Season",
				table: "Contributions",
				bundle: LanguageManager.shared.bundle,
				locale: LanguageManager.shared.locale,
				comment: "The title of the editor of a new season of an anime."
			)
		}
	}

	/// The title of the editor of a new episode.
	///
	/// - Tag: L10n-newEpisodeEditorTitle
	static var newEpisodeEditorTitle: String {
		L10n.resolve {
			String(
				localized: "New Episode",
				table: "Contributions",
				bundle: LanguageManager.shared.bundle,
				locale: LanguageManager.shared.locale,
				comment: "The title of the editor of a new episode of a season."
			)
		}
	}

	// MARK: - Contributor Badge
	/// The title shown on the contributor profile badge.
	///
	/// - Tag: L10n-badgeContributorTitle
	static var badgeContributorTitle: String {
		L10n.resolve {
			String(localized: "Contributor", table: "Contributions", bundle: LanguageManager.shared.bundle, locale: LanguageManager.shared.locale, comment: "The title shown on the profile badge of someone whose change to the catalog was accepted.")
		}
	}

	/// The contributor badge description.
	///
	/// - Parameter username: The display name of the user.
	///
	/// - Returns: The description of the badge.
	///
	/// - Tag: L10n-badgeContributorDescription
	static func badgeContributorDescription(_ username: String) -> String {
		L10n.resolve {
			String(localized: "\(username) contributes to the Kurozora catalog.", table: "Contributions", bundle: LanguageManager.shared.bundle, locale: LanguageManager.shared.locale, comment: "The contributor badge description. The placeholder is the user's display name.")
		}
	}

	/// The action button on the contributor badge that opens the guide to contributing.
	///
	/// - Tag: L10n-badgeStartContributing
	static var badgeStartContributing: String {
		L10n.resolve {
			String(localized: "Start Contributing", table: "Contributions", bundle: LanguageManager.shared.bundle, locale: LanguageManager.shared.locale, comment: "The button on the contributor badge that opens the guide explaining how to contribute to the catalog.")
		}
	}

	// MARK: - Staff Tools
	/// The title of the action and screen that show an entry's history.
	///
	/// - Tag: L10n-entryHistory
	static var entryHistory: String {
		L10n.resolve {
			String(localized: "catalogEditor.history", defaultValue: "History", table: "Contributions", bundle: LanguageManager.shared.bundle, locale: LanguageManager.shared.locale, comment: "The title of the action and screen that list every change made to an anime, manga, game, season, episode, person, or character.")
		}
	}

	/// The title of the action and screen that show an entry's locks.
	///
	/// - Tag: L10n-entryLocks
	static var entryLocks: String {
		L10n.resolve {
			String(localized: "catalogEditor.locks", defaultValue: "Locks", table: "Contributions", bundle: LanguageManager.shared.bundle, locale: LanguageManager.shared.locale, comment: "The title of the action and screen that list the fields of an entry that importers or contributors can't change.")
		}
	}

	/// The title of the action that suggests a new entry of a catalog list.
	///
	/// - Tag: L10n-suggestNewCatalogEntry
	static var suggestNewCatalogEntry: String {
		L10n.resolve {
			String(localized: "Suggest a New Entry", table: "Contributions", bundle: LanguageManager.shared.bundle, locale: LanguageManager.shared.locale, comment: "The title of the action that suggests a new studio, song, tag, or other catalog list entry.")
		}
	}

	/// The title of the editor of a new entry of a catalog list.
	///
	/// - Tag: L10n-newEntryEditorTitle
	static var newEntryEditorTitle: String {
		L10n.resolve {
			String(localized: "New Entry", table: "Contributions", bundle: LanguageManager.shared.bundle, locale: LanguageManager.shared.locale, comment: "The title of the editor that adds a new studio, song, tag, or other catalog list entry.")
		}
	}

	/// The title of the action and screen that refresh an entry from its sources.
	///
	/// - Tag: L10n-refreshFromSources
	static var refreshFromSources: String {
		L10n.resolve {
			String(localized: "Refresh from Sources", table: "Contributions", bundle: LanguageManager.shared.bundle, locale: LanguageManager.shared.locale, comment: "The title of the action and screen where staff update an anime, manga, game, person, or character from MyAnimeList, TVDB, and other sources.")
		}
	}

	/// The title of the button that starts refreshing an entry.
	///
	/// - Tag: L10n-refreshEntry
	static var refreshEntry: String {
		L10n.resolve {
			String(localized: "catalogEditor.refresh", defaultValue: "Refresh", table: "Contributions", bundle: LanguageManager.shared.bundle, locale: LanguageManager.shared.locale, comment: "The title of the button that starts updating an entry from the picked sources.")
		}
	}

	/// The explanation at the top of the refresh screen.
	///
	/// - Tag: L10n-refreshSourcesFooter
	static var refreshSourcesFooter: String {
		L10n.resolve {
			String(localized: "The sources run in the background and update the fields nobody locked. Every change shows in History.", table: "Contributions", bundle: LanguageManager.shared.bundle, locale: LanguageManager.shared.locale, comment: "The explanation on the screen where staff refresh an entry from its sources.")
		}
	}

	/// The message shown once a refresh started.
	///
	/// - Tag: L10n-refreshStartedMessage
	static var refreshStartedMessage: String {
		L10n.resolve {
			String(localized: "It’s refreshing in the background. The changes show in History as they arrive.", table: "Contributions", bundle: LanguageManager.shared.bundle, locale: LanguageManager.shared.locale, comment: "The message shown after staff start refreshing an entry from its sources.")
		}
	}

	/// The title of the screen that lists contributions waiting for staff review.
	///
	/// - Tag: L10n-reviewQueue
	static var reviewQueue: String {
		L10n.resolve {
			String(localized: "Review Queue", table: "Contributions", bundle: LanguageManager.shared.bundle, locale: LanguageManager.shared.locale, comment: "The title of the screen where staff approve or reject changes waiting for review.")
		}
	}

	/// The title of the screen that lists values importers found for locked fields.
	///
	/// - Tag: L10n-importerSuggestions
	static var importerSuggestions: String {
		L10n.resolve {
			String(localized: "catalogEditor.suggestions", defaultValue: "Suggestions", table: "Contributions", bundle: LanguageManager.shared.bundle, locale: LanguageManager.shared.locale, comment: "The title of the screen where staff accept or dismiss values importers found for locked fields.")
		}
	}

	/// The title of the screen that lists deleted entries.
	///
	/// - Tag: L10n-deletedEntries
	static var deletedEntries: String {
		L10n.resolve {
			String(localized: "Deleted Entries", table: "Contributions", bundle: LanguageManager.shared.bundle, locale: LanguageManager.shared.locale, comment: "The title of the screen where staff see and restore deleted anime, manga, games, seasons, episodes, people, and characters.")
		}
	}

	/// The title of the action that reverts a change.
	///
	/// - Tag: L10n-revertChange
	static var revertChange: String {
		L10n.resolve {
			String(localized: "Revert", table: "Contributions", bundle: LanguageManager.shared.bundle, locale: LanguageManager.shared.locale, comment: "The title of the swipe action that sets a field back to the value a change replaced.")
		}
	}

	/// The title of the action that releases a lock.
	///
	/// - Tag: L10n-releaseLock
	static var releaseLock: String {
		L10n.resolve {
			String(localized: "catalogEditor.releaseLock", defaultValue: "Release", table: "Contributions", bundle: LanguageManager.shared.bundle, locale: LanguageManager.shared.locale, comment: "The title of the swipe action that releases a lock on a field.")
		}
	}

	/// The title of the action that applies an importer's value.
	///
	/// - Tag: L10n-acceptSuggestion
	static var acceptSuggestion: String {
		L10n.resolve {
			String(localized: "Accept", table: "Contributions", bundle: LanguageManager.shared.bundle, locale: LanguageManager.shared.locale, comment: "The title of the swipe action that applies a value an importer found.")
		}
	}

	/// The title of the action that restores a deleted entry.
	///
	/// - Tag: L10n-restoreEntry
	static var restoreEntry: String {
		L10n.resolve {
			String(localized: "Restore", table: "Contributions", bundle: LanguageManager.shared.bundle, locale: LanguageManager.shared.locale, comment: "The title of the swipe action that restores a deleted entry.")
		}
	}

	/// The title of the prompt that asks why a change is reverted.
	///
	/// - Tag: L10n-revertReasonTitle
	static var revertReasonTitle: String {
		L10n.resolve {
			String(localized: "Why are you reverting this change?", table: "Contributions", bundle: LanguageManager.shared.bundle, locale: LanguageManager.shared.locale, comment: "The title of the prompt that asks staff for the reason of a revert.")
		}
	}

	/// The title of the prompt that asks why a change is rejected.
	///
	/// - Tag: L10n-rejectReasonTitle
	static var rejectReasonTitle: String {
		L10n.resolve {
			String(localized: "Why are you rejecting this change?", table: "Contributions", bundle: LanguageManager.shared.bundle, locale: LanguageManager.shared.locale, comment: "The title of the prompt that asks staff for the reason of a rejection. The author sees the reason.")
		}
	}

	/// The placeholder of the field that holds a reason.
	///
	/// - Tag: L10n-reasonPlaceholder
	static var reasonPlaceholder: String {
		L10n.resolve {
			String(localized: "catalogEditor.reason", defaultValue: "Reason", table: "Contributions", bundle: LanguageManager.shared.bundle, locale: LanguageManager.shared.locale, comment: "The placeholder of the field that holds the reason for a revert or a rejection.")
		}
	}

	/// The placeholder of the note of a delete without duplicates.
	///
	/// - Tag: L10n-deleteNotePlaceholder
	static var deleteNotePlaceholder: String {
		L10n.resolve {
			String(localized: "Why should it be deleted?", table: "Contributions", bundle: LanguageManager.shared.bundle, locale: LanguageManager.shared.locale, comment: "The placeholder of the note when deleting an entry for a reason other than being a duplicate.")
		}
	}

	/// The placeholder of the note of a delete with duplicates.
	///
	/// - Tag: L10n-duplicateNotePlaceholder
	static var duplicateNotePlaceholder: String {
		L10n.resolve {
			String(localized: "What makes it a duplicate?", table: "Contributions", bundle: LanguageManager.shared.bundle, locale: LanguageManager.shared.locale, comment: "The placeholder of the note when deleting an entry that duplicates other entries.")
		}
	}

	/// The placeholder of the note of a merge.
	///
	/// - Tag: L10n-mergeNotePlaceholder
	static var mergeNotePlaceholder: String {
		L10n.resolve {
			String(localized: "Why are they the same?", table: "Contributions", bundle: LanguageManager.shared.bundle, locale: LanguageManager.shared.locale, comment: "The placeholder of the note when merging an entry into the one that stays.")
		}
	}

	/// The placeholder of the note of an episode tool.
	///
	/// - Tag: L10n-episodeToolNotePlaceholder
	static var episodeToolNotePlaceholder: String {
		L10n.resolve {
			String(localized: "Why is this needed?", table: "Contributions", bundle: LanguageManager.shared.bundle, locale: LanguageManager.shared.locale, comment: "The placeholder of the note when using an episode tool.")
		}
	}

	/// The placeholder of the note when moving episodes.
	///
	/// - Tag: L10n-moveEpisodesNotePlaceholder
	static var moveEpisodesNotePlaceholder: String {
		L10n.resolve {
			String(localized: "Why do they belong there?", table: "Contributions", bundle: LanguageManager.shared.bundle, locale: LanguageManager.shared.locale, comment: "The placeholder of the note when moving episodes to another season.")
		}
	}

	/// The placeholder of the note when moving a season.
	///
	/// - Tag: L10n-moveSeasonNotePlaceholder
	static var moveSeasonNotePlaceholder: String {
		L10n.resolve {
			String(localized: "Why does it belong to that anime?", table: "Contributions", bundle: LanguageManager.shared.bundle, locale: LanguageManager.shared.locale, comment: "The placeholder of the note when moving a season to another anime.")
		}
	}

	/// The title of the prompt that asks why an entry is restored.
	///
	/// - Tag: L10n-restoreReasonTitle
	static var restoreReasonTitle: String {
		L10n.resolve {
			String(localized: "Why are you restoring this entry?", table: "Contributions", bundle: LanguageManager.shared.bundle, locale: LanguageManager.shared.locale, comment: "The title of the prompt that asks staff for the reason of restoring a deleted entry.")
		}
	}

	/// The status of a change staff just reviewed or reverted.
	///
	/// - Tag: L10n-changeDone
	static var changeDone: String {
		L10n.resolve {
			String(localized: "catalogEditor.done", defaultValue: "Done", table: "Contributions", bundle: LanguageManager.shared.bundle, locale: LanguageManager.shared.locale, comment: "The status shown on a change right after staff approve, reject, revert, accept, dismiss, release, or restore it.")
		}
	}

	/// The title of the action and screen that delete an entry.
	///
	/// - Tag: L10n-deleteEntry
	static var deleteEntry: String {
		L10n.resolve {
			String(localized: "catalogEditor.deleteEntry", defaultValue: "Delete", table: "Contributions", bundle: LanguageManager.shared.bundle, locale: LanguageManager.shared.locale, comment: "The title of the action and screen that delete an anime, manga, game, season, episode, person, or character.")
		}
	}

	/// The title of the action and screen that merge an entry into another.
	///
	/// - Tag: L10n-mergeEntry
	static var mergeEntry: String {
		L10n.resolve {
			String(localized: "catalogEditor.mergeEntry", defaultValue: "Merge", table: "Contributions", bundle: LanguageManager.shared.bundle, locale: LanguageManager.shared.locale, comment: "The title of the action and screen that merge a duplicate entry into the one that stays.")
		}
	}

	/// The title of the list of entries a deleted entry duplicates.
	///
	/// - Tag: L10n-duplicates
	static var duplicates: String {
		L10n.resolve {
			String(localized: "Duplicates", table: "Contributions", bundle: LanguageManager.shared.bundle, locale: LanguageManager.shared.locale, comment: "The title of the list of entries the deleted entry duplicates.")
		}
	}

	/// The text under the duplicates of a deletion.
	///
	/// - Tag: L10n-deleteEntryFooter
	static var deleteEntryFooter: String {
		L10n.resolve {
			String(localized: "Name what it duplicates, or leave this empty and say why in the note. The entry is deleted after 48 hours, and it can be restored later.", table: "Contributions", bundle: LanguageManager.shared.bundle, locale: LanguageManager.shared.locale, comment: "The text under the list of duplicates when deleting an entry.")
		}
	}

	/// The title of the entry a merge keeps.
	///
	/// - Tag: L10n-mergeKeeper
	static var mergeKeeper: String {
		L10n.resolve {
			String(localized: "The One That Stays", table: "Contributions", bundle: LanguageManager.shared.bundle, locale: LanguageManager.shared.locale, comment: "The title of the section that picks the entry a merge keeps.")
		}
	}

	/// The title of the row that picks the entry a merge keeps.
	///
	/// - Tag: L10n-pickMergeKeeper
	static var pickMergeKeeper: String {
		L10n.resolve {
			String(localized: "Pick the One That Stays", table: "Contributions", bundle: LanguageManager.shared.bundle, locale: LanguageManager.shared.locale, comment: "The title of the row that opens the search for the entry a merge keeps.")
		}
	}

	/// The title of the list of what a merge moves.
	///
	/// - Tag: L10n-mergeMoves
	static var mergeMoves: String {
		L10n.resolve {
			String(localized: "What Moves", table: "Contributions", bundle: LanguageManager.shared.bundle, locale: LanguageManager.shared.locale, comment: "The title of the list of library entries, ratings, and more that move when an entry is merged.")
		}
	}

	/// The title of the action and screen that change a season's episodes at once.
	///
	/// - Tag: L10n-episodeTools
	static var episodeTools: String {
		L10n.resolve {
			String(localized: "Episode Tools", table: "Contributions", bundle: LanguageManager.shared.bundle, locale: LanguageManager.shared.locale, comment: "The title of the action and screen that add, renumber, mark, or move many episodes of a season at once.")
		}
	}

	/// The title of the row that picks an episode tool.
	///
	/// - Tag: L10n-episodeTool
	static var episodeTool: String {
		L10n.resolve {
			String(localized: "catalogEditor.tool", defaultValue: "Tool", table: "Contributions", bundle: LanguageManager.shared.bundle, locale: LanguageManager.shared.locale, comment: "The title of the row that picks which episode tool to use.")
		}
	}

	/// The title of the button that runs an episode tool.
	///
	/// - Tag: L10n-applyTool
	static var applyTool: String {
		L10n.resolve {
			String(localized: "catalogEditor.apply", defaultValue: "Apply", table: "Contributions", bundle: LanguageManager.shared.bundle, locale: LanguageManager.shared.locale, comment: "The title of the button that runs an episode tool on a season.")
		}
	}

	/// The title of the action and screen that renumber a season's episodes.
	///
	/// - Tag: L10n-renumberEpisodes
	static var renumberEpisodes: String {
		L10n.resolve {
			String(localized: "Renumber Episodes", table: "Contributions", bundle: LanguageManager.shared.bundle, locale: LanguageManager.shared.locale, comment: "The title of the action and screen that number a season's episodes 1, 2, 3 and on with no gaps.")
		}
	}

	/// The text that explains renumbering.
	///
	/// - Tag: L10n-renumberEpisodesExplanation
	static var renumberEpisodesExplanation: String {
		L10n.resolve {
			String(localized: "The episodes are numbered 1, 2, 3 and on with no gaps. Each change shows in the episode's history and locks its numbers against importers.", table: "Contributions", bundle: LanguageManager.shared.bundle, locale: LanguageManager.shared.locale, comment: "The text under the options of Renumber Episodes.")
		}
	}

	/// The title of the row that picks the order of a renumbering.
	///
	/// - Tag: L10n-renumberOrder
	static var renumberOrder: String {
		L10n.resolve {
			String(localized: "catalogEditor.order", defaultValue: "Order", table: "Contributions", bundle: LanguageManager.shared.bundle, locale: LanguageManager.shared.locale, comment: "The title of the row that picks whether episodes are renumbered in their current order or by air date.")
		}
	}

	/// The order of episodes as they're numbered now.
	///
	/// - Tag: L10n-currentOrder
	static var currentOrder: String {
		L10n.resolve {
			String(localized: "Current Order", table: "Contributions", bundle: LanguageManager.shared.bundle, locale: LanguageManager.shared.locale, comment: "The choice that renumbers episodes in the order they're numbered now.")
		}
	}

	/// The order of episodes by air date.
	///
	/// - Tag: L10n-airDateOrder
	static var airDateOrder: String {
		L10n.resolve {
			String(localized: "catalogEditor.airDate", defaultValue: "Air Date", table: "Contributions", bundle: LanguageManager.shared.bundle, locale: LanguageManager.shared.locale, comment: "The choice that renumbers episodes in the order they aired.")
		}
	}

	/// The title of the switch that renumbers the overall numbers too.
	///
	/// - Tag: L10n-numberOverallToo
	static var numberOverallToo: String {
		L10n.resolve {
			String(localized: "Number overall too, continuing from the earlier seasons", table: "Contributions", bundle: LanguageManager.shared.bundle, locale: LanguageManager.shared.locale, comment: "The title of the switch that renumbers the episodes' overall numbers along with their numbers in the season.")
		}
	}

	/// The text shown when a renumbering changes nothing.
	///
	/// - Tag: L10n-alreadyNumbered
	static var alreadyNumbered: String {
		L10n.resolve {
			String(localized: "The episodes are already numbered this way.", table: "Contributions", bundle: LanguageManager.shared.bundle, locale: LanguageManager.shared.locale, comment: "The text shown on Renumber Episodes when no number changes.")
		}
	}

	/// The change of an episode's number.
	///
	/// - Parameters:
	///    - oldNumber: The number before the renumbering.
	///    - newNumber: The number after the renumbering.
	///
	/// - Returns: The change.
	///
	/// - Tag: L10n-numberChange
	static func numberChange(_ oldNumber: Int, _ newNumber: Int) -> String {
		L10n.resolve {
			String(localized: "\(oldNumber) to \(newNumber)", table: "Contributions", bundle: LanguageManager.shared.bundle, locale: LanguageManager.shared.locale, comment: "The change of an episode's number in its season, like 3 to 4.")
		}
	}

	/// The change of an episode's overall number.
	///
	/// - Parameters:
	///    - oldNumber: The number before the renumbering.
	///    - newNumber: The number after the renumbering.
	///
	/// - Returns: The change.
	///
	/// - Tag: L10n-overallNumberChange
	static func overallNumberChange(_ oldNumber: Int, _ newNumber: Int) -> String {
		L10n.resolve {
			String(localized: "overall \(oldNumber) to \(newNumber)", table: "Contributions", bundle: LanguageManager.shared.bundle, locale: LanguageManager.shared.locale, comment: "The change of an episode's overall number, shown after the change of its number in the season.")
		}
	}

	/// The title of the button that renumbers the episodes.
	///
	/// - Tag: L10n-renumber
	static var renumber: String {
		L10n.resolve {
			String(localized: "Renumber", table: "Contributions", bundle: LanguageManager.shared.bundle, locale: LanguageManager.shared.locale, comment: "The title of the button that renumbers a season's episodes.")
		}
	}

	/// The title of the sidebar that lists the editor's sections.
	///
	/// - Tag: L10n-catalogEditorSections
	static var catalogEditorSections: String {
		L10n.resolve {
			String(localized: "catalogEditor.sections", defaultValue: "Sections", table: "Contributions", bundle: LanguageManager.shared.bundle, locale: LanguageManager.shared.locale, comment: "The title of the sidebar that lists the sections of the editor on iPad and Mac.")
		}
	}

	/// The title of the screen that changes an image's colors and size.
	///
	/// - Tag: L10n-imageDetails
	static var imageDetails: String {
		L10n.resolve {
			String(localized: "Image Details", table: "Contributions", bundle: LanguageManager.shared.bundle, locale: LanguageManager.shared.locale, comment: "The title of the screen that changes the colors and size recorded for an image.")
		}
	}

	/// The title of the section with an image's colors.
	///
	/// - Tag: L10n-imageColors
	static var imageColors: String {
		L10n.resolve {
			String(localized: "Colors", table: "Contributions", bundle: LanguageManager.shared.bundle, locale: LanguageManager.shared.locale, comment: "The header of the section with the colors recorded for an image.")
		}
	}

	/// The title of the row with an image's background color.
	///
	/// - Tag: L10n-imageBackgroundColor
	static var imageBackgroundColor: String {
		L10n.resolve {
			String(localized: "Background Color", table: "Contributions", bundle: LanguageManager.shared.bundle, locale: LanguageManager.shared.locale, comment: "The title of the row with the background color recorded for an image.")
		}
	}

	/// The title of the row with one of an image's text colors.
	///
	/// - Parameter number: The number of the text color.
	///
	/// - Returns: The title.
	///
	/// - Tag: L10n-imageTextColor
	static func imageTextColor(_ number: Int) -> String {
		L10n.resolve {
			String(localized: "Text Color \(number)", table: "Contributions", bundle: LanguageManager.shared.bundle, locale: LanguageManager.shared.locale, comment: "The title of the row with one of the four text colors recorded for an image.")
		}
	}

	/// The title of the section and row with an image's size in pixels.
	///
	/// - Tag: L10n-imageDimensions
	static var imageDimensions: String {
		L10n.resolve {
			String(localized: "Dimensions", table: "Contributions", bundle: LanguageManager.shared.bundle, locale: LanguageManager.shared.locale, comment: "The header of the section with the width and height recorded for an image.")
		}
	}

	/// The title of the row with an image's width.
	///
	/// - Tag: L10n-imageWidth
	static var imageWidth: String {
		L10n.resolve {
			String(localized: "Width", table: "Contributions", bundle: LanguageManager.shared.bundle, locale: LanguageManager.shared.locale, comment: "The title of the row with the width recorded for an image.")
		}
	}

	/// The title of the row with an image's height.
	///
	/// - Tag: L10n-imageHeight
	static var imageHeight: String {
		L10n.resolve {
			String(localized: "Height", table: "Contributions", bundle: LanguageManager.shared.bundle, locale: LanguageManager.shared.locale, comment: "The title of the row with the height recorded for an image.")
		}
	}

	/// The title of the row with an image's file size.
	///
	/// - Tag: L10n-imageFileSize
	static var imageFileSize: String {
		L10n.resolve {
			String(localized: "catalogEditor.imageFileSize", defaultValue: "Size", table: "Contributions", bundle: LanguageManager.shared.bundle, locale: LanguageManager.shared.locale, comment: "The title of the row with the file size of an image.")
		}
	}

	/// The title of the row with an image's file type.
	///
	/// - Tag: L10n-imageFileType
	static var imageFileType: String {
		L10n.resolve {
			String(localized: "catalogEditor.imageFileType", defaultValue: "Type", table: "Contributions", bundle: LanguageManager.shared.bundle, locale: LanguageManager.shared.locale, comment: "The title of the row with the file type of an image, like WEBP.")
		}
	}

	/// The marker of an image whose details were changed.
	///
	/// - Tag: L10n-imageEdited
	static var imageEdited: String {
		L10n.resolve {
			String(localized: "catalogEditor.imageEdited", defaultValue: "Edited", table: "Contributions", bundle: LanguageManager.shared.bundle, locale: LanguageManager.shared.locale, comment: "The marker next to an image whose colors or size were changed in the editor.")
		}
	}

	/// The marker of an image that will be removed.
	///
	/// - Tag: L10n-imageRemoved
	static var imageRemoved: String {
		L10n.resolve {
			String(localized: "catalogEditor.imageRemoved", defaultValue: "Removed", table: "Contributions", bundle: LanguageManager.shared.bundle, locale: LanguageManager.shared.locale, comment: "The marker next to an image that the editor's changes remove, until they're sent.")
		}
	}

	/// The title of the row that picks the language of an entry's title and synopsis.
	///
	/// - Tag: L10n-titleLanguage
	static var titleLanguage: String {
		L10n.resolve {
			String(localized: "catalogEditor.titleLanguage", defaultValue: "Language", table: "Contributions", bundle: LanguageManager.shared.bundle, locale: LanguageManager.shared.locale, comment: "The title of the row that picks which language's title, tagline and synopsis the editor shows.")
		}
	}

	/// The title of the action and screen that add a language to an entry's titles.
	///
	/// - Tag: L10n-addLanguage
	static var addLanguage: String {
		L10n.resolve {
			String(localized: "Add Language", table: "Contributions", bundle: LanguageManager.shared.bundle, locale: LanguageManager.shared.locale, comment: "The title of the menu item and screen that add a language to the title, tagline and synopsis of an entry.")
		}
	}

	/// The name of a field written in one language.
	///
	/// - Parameters:
	///    - fieldName: The name of the field.
	///    - languageName: The name of the language.
	///
	/// - Returns: The name.
	///
	/// - Tag: L10n-translatedFieldName
	static func translatedFieldName(_ fieldName: String, _ languageName: String) -> String {
		L10n.resolve {
			String(localized: "\(fieldName) (\(languageName))", table: "Contributions", bundle: LanguageManager.shared.bundle, locale: LanguageManager.shared.locale, comment: "The name of a field in one language, like Title (French).")
		}
	}

	/// The title of the action that removes an added language.
	///
	/// - Parameter languageName: The name of the language.
	///
	/// - Returns: The title.
	///
	/// - Tag: L10n-removeLanguage
	static func removeLanguage(_ languageName: String) -> String {
		L10n.resolve {
			String(localized: "Remove \(languageName)", table: "Contributions", bundle: LanguageManager.shared.bundle, locale: LanguageManager.shared.locale, comment: "The title of the button that removes a language added in the editor, like Remove French.")
		}
	}

	/// The title of a change to an item in a list.
	///
	/// - Parameter listName: The name of the list.
	///
	/// - Returns: The title.
	///
	/// - Tag: L10n-changedInList
	static func changedInList(_ listName: String) -> String {
		L10n.resolve {
			String(localized: "Changed in \(listName)", table: "Contributions", bundle: LanguageManager.shared.bundle, locale: LanguageManager.shared.locale, comment: "The title of a change to an item that stays in a list, like an image's colors.")
		}
	}

	/// The title of the action and screen that lock a field.
	///
	/// - Tag: L10n-addLock
	static var addLock: String {
		L10n.resolve {
			String(localized: "Add Lock", table: "Contributions", bundle: LanguageManager.shared.bundle, locale: LanguageManager.shared.locale, comment: "The title of the button and screen that lock a field of an entry, or the whole entry.")
		}
	}

	/// The title of the row that picks the field a lock covers.
	///
	/// - Tag: L10n-lockedField
	static var lockedField: String {
		L10n.resolve {
			String(localized: "catalogEditor.lockedField", defaultValue: "Field", table: "Contributions", bundle: LanguageManager.shared.bundle, locale: LanguageManager.shared.locale, comment: "The title of the row that picks the field a new lock covers.")
		}
	}

	/// The value shown before a field is picked for a lock.
	///
	/// - Tag: L10n-chooseField
	static var chooseField: String {
		L10n.resolve {
			String(localized: "Choose a field", table: "Contributions", bundle: LanguageManager.shared.bundle, locale: LanguageManager.shared.locale, comment: "The value of the Field row before a field is picked for a new lock.")
		}
	}

	/// The title of the switch that keeps importers out of a locked field.
	///
	/// - Tag: L10n-keepImportersOut
	static var keepImportersOut: String {
		L10n.resolve {
			String(localized: "Keep importers out", table: "Contributions", bundle: LanguageManager.shared.bundle, locale: LanguageManager.shared.locale, comment: "The title of the switch that stops importers from changing a locked field.")
		}
	}

	/// The title of the switch that sends contributors' changes to a locked field to review.
	///
	/// - Tag: L10n-makeContributorsWait
	static var makeContributorsWait: String {
		L10n.resolve {
			String(localized: "Make contributors' changes wait for review", table: "Contributions", bundle: LanguageManager.shared.bundle, locale: LanguageManager.shared.locale, comment: "The title of the switch that makes changes from contributors to a locked field wait for staff review.")
		}
	}

	/// The text that explains locks.
	///
	/// - Tag: L10n-locksExplanation
	static var locksExplanation: String {
		L10n.resolve {
			String(localized: "A field people change locks against importers on its own. Lock a field or the whole title by hand to also make changes from contributors wait for review.", table: "Contributions", bundle: LanguageManager.shared.bundle, locale: LanguageManager.shared.locale, comment: "The text under the options of a new lock.")
		}
	}

	/// The title of the button that locks a field.
	///
	/// - Tag: L10n-lock
	static var lock: String {
		L10n.resolve {
			String(localized: "catalogEditor.lock", defaultValue: "Lock", table: "Contributions", bundle: LanguageManager.shared.bundle, locale: LanguageManager.shared.locale, comment: "The title of the button that adds a lock.")
		}
	}

	/// The title of the confirmation before a whole entry is locked.
	///
	/// - Tag: L10n-lockWholeTitle
	static var lockWholeTitle: String {
		L10n.resolve {
			String(localized: "Lock Whole Title", table: "Contributions", bundle: LanguageManager.shared.bundle, locale: LanguageManager.shared.locale, comment: "The title of the identity confirmation before every field of an entry is locked.")
		}
	}

	/// The message asking for the password before a whole entry is locked.
	///
	/// - Tag: L10n-lockWholeTitlePasswordMessage
	static var lockWholeTitlePasswordMessage: String {
		L10n.resolve {
			String(localized: "Locking the whole title applies to every field, and the owner is told. Enter your password to confirm it's you.", table: "Contributions", bundle: LanguageManager.shared.bundle, locale: LanguageManager.shared.locale, comment: "The message of the password confirmation before every field of an entry is locked.")
		}
	}

	/// The message asking to sign in with Apple before a whole entry is locked.
	///
	/// - Tag: L10n-lockWholeTitleAppleMessage
	static var lockWholeTitleAppleMessage: String {
		L10n.resolve {
			String(localized: "Locking the whole title applies to every field, and the owner is told. Sign in with Apple to confirm it's you.", table: "Contributions", bundle: LanguageManager.shared.bundle, locale: LanguageManager.shared.locale, comment: "The message of the Sign in with Apple confirmation before every field of an entry is locked.")
		}
	}

	/// The message asking for a passkey before a whole entry is locked.
	///
	/// - Tag: L10n-lockWholeTitlePasskeyMessage
	static var lockWholeTitlePasskeyMessage: String {
		L10n.resolve {
			String(localized: "Locking the whole title applies to every field, and the owner is told. Use your passkey to confirm it's you.", table: "Contributions", bundle: LanguageManager.shared.bundle, locale: LanguageManager.shared.locale, comment: "The message of the passkey confirmation before every field of an entry is locked.")
		}
	}

	/// The line of a removal that waits for the owner.
	///
	/// - Tag: L10n-waitsForOwner
	static var waitsForOwner: String {
		L10n.resolve {
			String(localized: "Waits for the owner", table: "Contributions", bundle: LanguageManager.shared.bundle, locale: LanguageManager.shared.locale, comment: "The line of a delete or merge that waits for the owner's approval.")
		}
	}

	/// The line of a delete that happens at a set time.
	///
	/// - Parameter date: When the entry is deleted.
	///
	/// - Returns: The line.
	///
	/// - Tag: L10n-deletingOn
	static func deletingOn(_ date: String) -> String {
		L10n.resolve {
			String(localized: "Deleting \(date)", table: "Contributions", bundle: LanguageManager.shared.bundle, locale: LanguageManager.shared.locale, comment: "The line of a waiting delete with the date it happens.")
		}
	}

	/// The line of a merge that happens at a set time.
	///
	/// - Parameter date: When the entry is merged.
	///
	/// - Returns: The line.
	///
	/// - Tag: L10n-mergingOn
	static func mergingOn(_ date: String) -> String {
		L10n.resolve {
			String(localized: "Merging \(date)", table: "Contributions", bundle: LanguageManager.shared.bundle, locale: LanguageManager.shared.locale, comment: "The line of a waiting merge with the date it happens.")
		}
	}

	/// The line naming who asked for a delete or merge.
	///
	/// - Parameter username: The name of the staff member.
	///
	/// - Returns: The line.
	///
	/// - Tag: L10n-askedBy
	static func askedBy(_ username: String) -> String {
		L10n.resolve {
			String(localized: "Asked by \(username)", table: "Contributions", bundle: LanguageManager.shared.bundle, locale: LanguageManager.shared.locale, comment: "The line naming the staff member who asked for a delete or merge.")
		}
	}

	/// The title of the action that applies a delete waiting for the owner.
	///
	/// - Tag: L10n-deleteNow
	static var deleteNow: String {
		L10n.resolve {
			String(localized: "Delete Now", table: "Contributions", bundle: LanguageManager.shared.bundle, locale: LanguageManager.shared.locale, comment: "The title of the action that applies a delete waiting for the owner.")
		}
	}

	/// The title of the action that applies a merge waiting for the owner.
	///
	/// - Tag: L10n-mergeNow
	static var mergeNow: String {
		L10n.resolve {
			String(localized: "Merge Now", table: "Contributions", bundle: LanguageManager.shared.bundle, locale: LanguageManager.shared.locale, comment: "The title of the action that applies a merge waiting for the owner.")
		}
	}

	/// The title of the action that puts a merged entry back.
	///
	/// - Tag: L10n-undoMerge
	static var undoMerge: String {
		L10n.resolve {
			String(localized: "Undo Merge", table: "Contributions", bundle: LanguageManager.shared.bundle, locale: LanguageManager.shared.locale, comment: "The title of the action that puts a merged entry back with everything the merge moved.")
		}
	}

	/// The question asked before a merge is undone.
	///
	/// - Tag: L10n-undoMergeReasonTitle
	static var undoMergeReasonTitle: String {
		L10n.resolve {
			String(localized: "Why are you undoing this merge?", table: "Contributions", bundle: LanguageManager.shared.bundle, locale: LanguageManager.shared.locale, comment: "The title of the prompt that asks for the reason before a merge is undone.")
		}
	}

	/// The line of a lock that only importers respect.
	///
	/// - Tag: L10n-lockedForImporters
	static var lockedForImporters: String {
		L10n.resolve {
			String(localized: "Locked for importers", table: "Contributions", bundle: LanguageManager.shared.bundle, locale: LanguageManager.shared.locale, comment: "The line of a field lock that keeps importers from changing the field.")
		}
	}

	/// The line of a lock that only contributors respect.
	///
	/// - Tag: L10n-lockedForContributors
	static var lockedForContributors: String {
		L10n.resolve {
			String(localized: "Locked for contributors", table: "Contributions", bundle: LanguageManager.shared.bundle, locale: LanguageManager.shared.locale, comment: "The line of a field lock that keeps contributors from changing the field.")
		}
	}

	/// The line of a lock that importers and contributors respect.
	///
	/// - Tag: L10n-lockedForEveryone
	static var lockedForEveryone: String {
		L10n.resolve {
			String(localized: "Locked for importers and contributors", table: "Contributions", bundle: LanguageManager.shared.bundle, locale: LanguageManager.shared.locale, comment: "The line of a field lock that keeps both importers and contributors from changing the field.")
		}
	}

	/// The text shown when a staff list is empty.
	///
	/// - Tag: L10n-nothingHereYet
	static var nothingHereYet: String {
		L10n.resolve {
			String(localized: "catalogEditor.empty", defaultValue: "Nothing here yet.", table: "Contributions", bundle: LanguageManager.shared.bundle, locale: LanguageManager.shared.locale, comment: "The text shown when History, Locks, Review Queue, Suggestions, or Deleted Entries has nothing to list.")
		}
	}

	// MARK: - Community Review
	/// The title of the screen that lists other people's changes waiting for review.
	///
	/// - Tag: L10n-communityReviewTitle
	static var communityReviewTitle: String {
		L10n.resolve {
			String(localized: "communityReview.title", defaultValue: "Review Changes", table: "Contributions", bundle: LanguageManager.shared.bundle, locale: LanguageManager.shared.locale, comment: "The title of the screen where contributors approve or reject other people's changes to the catalog.")
		}
	}

	/// The title of the action that approves a change.
	///
	/// - Tag: L10n-approveChange
	static var approveChange: String {
		L10n.resolve {
			String(localized: "Approve", table: "Contributions", bundle: LanguageManager.shared.bundle, locale: LanguageManager.shared.locale, comment: "The title of the swipe action that approves a change waiting for review.")
		}
	}

	/// The title of the action that rejects a change.
	///
	/// - Tag: L10n-rejectChange
	static var rejectChange: String {
		L10n.resolve {
			String(localized: "Reject", table: "Contributions", bundle: LanguageManager.shared.bundle, locale: LanguageManager.shared.locale, comment: "The title of the swipe action that rejects a change waiting for review.")
		}
	}

	/// The text shown when no change waits for review.
	///
	/// - Tag: L10n-noChangesToReview
	static var noChangesToReview: String {
		L10n.resolve {
			String(localized: "No changes are waiting for your review right now.", table: "Contributions", bundle: LanguageManager.shared.bundle, locale: LanguageManager.shared.locale, comment: "The text shown on Review Changes when no change waits for review.")
		}
	}

	/// The text under the changes waiting for review.
	///
	/// - Tag: L10n-communityReviewFooter
	static var communityReviewFooter: String {
		L10n.resolve {
			String(localized: "Swipe right to approve a change or left to reject it. A change goes live or is rejected once enough reviewers agree.", table: "Contributions", bundle: LanguageManager.shared.bundle, locale: LanguageManager.shared.locale, comment: "The text under a change on Review Changes, explaining the swipe actions.")
		}
	}

	// MARK: - Contributions
	/// The title of the screen that groups the contribution and staff screens.
	///
	/// - Tag: L10n-contributions
	static var contributions: String {
		L10n.resolve {
			String(localized: "Contributions", table: "Contributions", bundle: LanguageManager.shared.bundle, locale: LanguageManager.shared.locale, comment: "The title of the settings row and screen that group the user's contributions, the review of other people's changes, and the staff screens.")
		}
	}

	/// The description in the header of the contributions screen.
	///
	/// - Tag: L10n-contributionsHeaderDescription
	static var contributionsHeaderDescription: String {
		L10n.resolve {
			String(localized: "Keep the catalog accurate by suggesting changes and reviewing what others suggest.", table: "Contributions", bundle: LanguageManager.shared.bundle, locale: LanguageManager.shared.locale, comment: "The description in the header of the screen that groups the contribution and staff screens.")
		}
	}

	// MARK: - Your Contributions
	/// The title of the screen that lists the user's contributions.
	///
	/// - Tag: L10n-yourContributions
	static var yourContributions: String {
		L10n.resolve {
			String(localized: "Your Contributions", table: "Contributions", bundle: LanguageManager.shared.bundle, locale: LanguageManager.shared.locale, comment: "The title of the screen that lists the changes the user suggested to the catalog.")
		}
	}

	/// The title of the action that withdraws a change waiting for review.
	///
	/// - Tag: L10n-withdrawChange
	static var withdrawChange: String {
		L10n.resolve {
			String(localized: "Withdraw", table: "Contributions", bundle: LanguageManager.shared.bundle, locale: LanguageManager.shared.locale, comment: "The title of the swipe action that withdraws a change while it waits for review.")
		}
	}

	/// The status of a change the user withdrew.
	///
	/// - Tag: L10n-changeWithdrawn
	static var changeWithdrawn: String {
		L10n.resolve {
			String(localized: "Withdrawn", table: "Contributions", bundle: LanguageManager.shared.bundle, locale: LanguageManager.shared.locale, comment: "The status of a change the user withdrew before it was reviewed.")
		}
	}

	/// The title of the row that opens the guide to contributing.
	///
	/// - Tag: L10n-howContributingWorks
	static var howContributingWorks: String {
		L10n.resolve {
			String(localized: "How Contributing Works", table: "Contributions", bundle: LanguageManager.shared.bundle, locale: LanguageManager.shared.locale, comment: "The title of the row that opens the guide explaining contributor tiers, reviews, and sources.")
		}
	}

	/// The label of the user's current contributor tier.
	///
	/// - Tag: L10n-currentTier
	static var currentTier: String {
		L10n.resolve {
			String(localized: "catalogEditor.currentTier", defaultValue: "Current", table: "Contributions", bundle: LanguageManager.shared.bundle, locale: LanguageManager.shared.locale, comment: "The label next to the contributor tier the user is in.")
		}
	}

	/// The label of a contributor tier the user has passed.
	///
	/// - Tag: L10n-completedTier
	static var completedTier: String {
		L10n.resolve {
			String(localized: "catalogEditor.completedTier", defaultValue: "Done", table: "Contributions", bundle: LanguageManager.shared.bundle, locale: LanguageManager.shared.locale, comment: "The label next to a contributor tier the user has already passed.")
		}
	}

	/// The text shown when the user hasn't contributed yet.
	///
	/// - Tag: L10n-noContributionsDetail
	static var noContributionsDetail: String {
		L10n.resolve {
			String(localized: "Suggest an edit from the ⋯ menu of any anime, manga, game, season, episode, person, or character, and follow it here.", table: "Contributions", bundle: LanguageManager.shared.bundle, locale: LanguageManager.shared.locale, comment: "The text shown on Your Contributions before the user has suggested any change.")
		}
	}

	/// The reviewer's reason for a decision on a change.
	///
	/// - Parameter reason: The reason.
	///
	/// - Returns: The reason with its label.
	///
	/// - Tag: L10n-reviewReason
	static func reviewReason(_ reason: String) -> String {
		L10n.resolve {
			String(localized: "Reason: \(reason)", table: "Contributions", bundle: LanguageManager.shared.bundle, locale: LanguageManager.shared.locale, comment: "The reviewer's reason for approving or rejecting a change. The placeholder is the reason.")
		}
	}

	/// The title of a search that finds nothing.
	///
	/// - Tag: L10n-noSearchResultsTitle
	static var noSearchResultsTitle: String {
		L10n.resolve {
			String(
				localized: "No Results",
				table: "Contributions",
				bundle: LanguageManager.shared.bundle,
				locale: LanguageManager.shared.locale,
				comment: "The title shown when a search of the catalog finds nothing."
			)
		}
	}

	/// The text under the title of a search that finds nothing.
	///
	/// - Tag: L10n-noSearchResultsDetail
	static var noSearchResultsDetail: String {
		L10n.resolve {
			String(
				localized: "If it's missing from Kurozora, suggest it so everyone can find it.",
				table: "Contributions",
				bundle: LanguageManager.shared.bundle,
				locale: LanguageManager.shared.locale,
				comment: "The text shown under the title when a search of the catalog finds nothing, above the button that suggests a new entry."
			)
		}
	}

	/// The title of the button that suggests a new entry when a search finds nothing.
	///
	/// - Tag: L10n-suggestNewEntry
	static var suggestNewEntry: String {
		L10n.resolve {
			String(
				localized: "Suggest Something New",
				table: "Contributions",
				bundle: LanguageManager.shared.bundle,
				locale: LanguageManager.shared.locale,
				comment: "The title of the button that opens a menu of new anime, manga, games, people and characters to suggest."
			)
		}
	}

	/// The title of the action that suggests a new anime.
	///
	/// - Tag: L10n-suggestNewAnime
	static var suggestNewAnime: String {
		L10n.resolve {
			String(localized: "Suggest a New Anime", table: "Contributions", bundle: LanguageManager.shared.bundle, locale: LanguageManager.shared.locale, comment: "The title of the action that opens the editor of a new anime.")
		}
	}

	/// The title of the action that suggests a new manga.
	///
	/// - Tag: L10n-suggestNewManga
	static var suggestNewManga: String {
		L10n.resolve {
			String(localized: "Suggest a New Manga", table: "Contributions", bundle: LanguageManager.shared.bundle, locale: LanguageManager.shared.locale, comment: "The title of the action that opens the editor of a new manga.")
		}
	}

	/// The title of the action that suggests a new game.
	///
	/// - Tag: L10n-suggestNewGame
	static var suggestNewGame: String {
		L10n.resolve {
			String(localized: "Suggest a New Game", table: "Contributions", bundle: LanguageManager.shared.bundle, locale: LanguageManager.shared.locale, comment: "The title of the action that opens the editor of a new game.")
		}
	}

	/// The title of the action that suggests a new person.
	///
	/// - Tag: L10n-suggestNewPerson
	static var suggestNewPerson: String {
		L10n.resolve {
			String(localized: "Suggest a New Person", table: "Contributions", bundle: LanguageManager.shared.bundle, locale: LanguageManager.shared.locale, comment: "The title of the action that opens the editor of a new person.")
		}
	}

	/// The title of the action that suggests a new character.
	///
	/// - Tag: L10n-suggestNewCharacter
	static var suggestNewCharacter: String {
		L10n.resolve {
			String(localized: "Suggest a New Character", table: "Contributions", bundle: LanguageManager.shared.bundle, locale: LanguageManager.shared.locale, comment: "The title of the action that opens the editor of a new character.")
		}
	}

	/// The title of the editor of a new anime.
	///
	/// - Tag: L10n-newAnimeEditorTitle
	static var newAnimeEditorTitle: String {
		L10n.resolve {
			String(localized: "New Anime", table: "Contributions", bundle: LanguageManager.shared.bundle, locale: LanguageManager.shared.locale, comment: "The title of the editor of a new anime.")
		}
	}

	/// The title of the editor of a new manga.
	///
	/// - Tag: L10n-newMangaEditorTitle
	static var newMangaEditorTitle: String {
		L10n.resolve {
			String(localized: "New Manga", table: "Contributions", bundle: LanguageManager.shared.bundle, locale: LanguageManager.shared.locale, comment: "The title of the editor of a new manga.")
		}
	}

	/// The title of the editor of a new game.
	///
	/// - Tag: L10n-newGameEditorTitle
	static var newGameEditorTitle: String {
		L10n.resolve {
			String(localized: "New Game", table: "Contributions", bundle: LanguageManager.shared.bundle, locale: LanguageManager.shared.locale, comment: "The title of the editor of a new game.")
		}
	}

	/// The title of the editor of a new person.
	///
	/// - Tag: L10n-newPersonEditorTitle
	static var newPersonEditorTitle: String {
		L10n.resolve {
			String(localized: "New Person", table: "Contributions", bundle: LanguageManager.shared.bundle, locale: LanguageManager.shared.locale, comment: "The title of the editor of a new person.")
		}
	}

	/// The title of the editor of a new character.
	///
	/// - Tag: L10n-newCharacterEditorTitle
	static var newCharacterEditorTitle: String {
		L10n.resolve {
			String(localized: "New Character", table: "Contributions", bundle: LanguageManager.shared.bundle, locale: LanguageManager.shared.locale, comment: "The title of the editor of a new character.")
		}
	}

	/// The title of the button that reviews the changes in the catalog editor.
	///
	/// - Tag: L10n-reviewChangesButton
	static var reviewChangesButton: String {
		L10n.resolve {
			String(
				localized: "catalogEditor.reviewButton",
				defaultValue: "Review",
				table: "Contributions",
				bundle: LanguageManager.shared.bundle,
				locale: LanguageManager.shared.locale,
				comment: "The title of the navigation bar button that opens the list of changes before submitting them."
			)
		}
	}

	/// The title of the screen that lists the changes before submitting them.
	///
	/// - Tag: L10n-reviewChanges
	static var reviewChanges: String {
		L10n.resolve {
			String(
				localized: "Review Changes",
				table: "Contributions",
				bundle: LanguageManager.shared.bundle,
				locale: LanguageManager.shared.locale,
				comment: "The title of the screen that lists the changes before submitting them."
			)
		}
	}

	/// The title of the button that submits the changes.
	///
	/// - Tag: L10n-submitChanges
	static var submitChanges: String {
		L10n.resolve {
			String(
				localized: "catalogEditor.submitButton",
				defaultValue: "Submit",
				table: "Contributions",
				bundle: LanguageManager.shared.bundle,
				locale: LanguageManager.shared.locale,
				comment: "The title of the navigation bar button that submits the changes."
			)
		}
	}

	/// The text shown for a field without a value.
	///
	/// - Tag: L10n-noValue
	static var noValue: String {
		L10n.resolve {
			String(
				localized: "catalogEditor.noValue",
				defaultValue: "None",
				table: "Contributions",
				bundle: LanguageManager.shared.bundle,
				locale: LanguageManager.shared.locale,
				comment: "The text shown for a field without a value."
			)
		}
	}

	/// The text shown for a switch that's on.
	///
	/// - Tag: L10n-switchIsOn
	static var switchIsOn: String {
		L10n.resolve {
			String(
				localized: "catalogEditor.switchOn",
				defaultValue: "Yes",
				table: "Contributions",
				bundle: LanguageManager.shared.bundle,
				locale: LanguageManager.shared.locale,
				comment: "The text shown in the list of changes for a switch that's on, like NSFW."
			)
		}
	}

	/// The text shown for a switch that's off.
	///
	/// - Tag: L10n-switchIsOff
	static var switchIsOff: String {
		L10n.resolve {
			String(
				localized: "catalogEditor.switchOff",
				defaultValue: "No",
				table: "Contributions",
				bundle: LanguageManager.shared.bundle,
				locale: LanguageManager.shared.locale,
				comment: "The text shown in the list of changes for a switch that's off, like NSFW."
			)
		}
	}

	/// The title of the row that adds an entry to a list.
	///
	/// - Parameter listName: The name of the list.
	///
	/// - Returns: The title of the row.
	///
	/// - Tag: L10n-addToList
	static func addToList(_ listName: String) -> String {
		L10n.resolve {
			String(
				localized: "Add to \(listName)",
				table: "Contributions",
				bundle: LanguageManager.shared.bundle,
				locale: LanguageManager.shared.locale,
				comment: "The title of the row that adds an entry to a list. The placeholder is the list's name, like Genres or Cast."
			)
		}
	}

	/// The title of a change that adds a row to a list.
	///
	/// - Parameter listName: The name of the list.
	///
	/// - Returns: The title of the change.
	///
	/// - Tag: L10n-addedToList
	static func addedToList(_ listName: String) -> String {
		L10n.resolve {
			String(
				localized: "Added to \(listName)",
				table: "Contributions",
				bundle: LanguageManager.shared.bundle,
				locale: LanguageManager.shared.locale,
				comment: "The title of a change that adds a row to a list. The placeholder is the list's name, like Cast or Staff."
			)
		}
	}

	/// The title of a change that removes a row from a list.
	///
	/// - Parameter listName: The name of the list.
	///
	/// - Returns: The title of the change.
	///
	/// - Tag: L10n-removedFromList
	static func removedFromList(_ listName: String) -> String {
		L10n.resolve {
			String(
				localized: "Removed from \(listName)",
				table: "Contributions",
				bundle: LanguageManager.shared.bundle,
				locale: LanguageManager.shared.locale,
				comment: "The title of a change that removes a row from a list. The placeholder is the list's name, like Cast or Staff."
			)
		}
	}

	/// The title of an image of an entry whose size isn't known.
	///
	/// - Tag: L10n-catalogImage
	static var catalogImage: String {
		L10n.resolve {
			String(
				localized: "catalogEditor.image",
				defaultValue: "Image",
				table: "Contributions",
				bundle: LanguageManager.shared.bundle,
				locale: LanguageManager.shared.locale,
				comment: "The title of an image of an anime, manga, game, person or character whose size isn't known."
			)
		}
	}

	/// The title of the row that adds an image while one is uploading.
	///
	/// - Tag: L10n-uploadingImage
	static var uploadingImage: String {
		L10n.resolve {
			String(
				localized: "Uploading…",
				table: "Contributions",
				bundle: LanguageManager.shared.bundle,
				locale: LanguageManager.shared.locale,
				comment: "The title of the row that adds an image to a list while an image is uploading."
			)
		}
	}

	/// The line of a change that puts a list of images in a new order.
	///
	/// - Tag: L10n-imagesReordered
	static var imagesReordered: String {
		L10n.resolve {
			String(
				localized: "New order",
				table: "Contributions",
				bundle: LanguageManager.shared.bundle,
				locale: LanguageManager.shared.locale,
				comment: "The line of a change that puts a list of images, like posters or banners, in a new order."
			)
		}
	}

	/// The title of the row that loads more rows of a list.
	///
	/// - Tag: L10n-showMoreRows
	static var showMoreRows: String {
		L10n.resolve {
			String(
				localized: "catalogEditor.showMore",
				defaultValue: "Show More",
				table: "Contributions",
				bundle: LanguageManager.shared.bundle,
				locale: LanguageManager.shared.locale,
				comment: "The title of the row that loads more rows of a list, like more cast."
			)
		}
	}

	/// The title of the action that undoes a change to a field.
	///
	/// - Tag: L10n-undoChange
	static var undoChange: String {
		L10n.resolve {
			String(
				localized: "catalogEditor.undo",
				defaultValue: "Undo",
				table: "Contributions",
				bundle: LanguageManager.shared.bundle,
				locale: LanguageManager.shared.locale,
				comment: "The title of the swipe action that sets a field back to the value it had."
			)
		}
	}

	/// The title of the action that clears a field.
	///
	/// - Tag: L10n-clearValue
	static var clearValue: String {
		L10n.resolve {
			String(
				localized: "catalogEditor.clear",
				defaultValue: "Clear",
				table: "Contributions",
				bundle: LanguageManager.shared.bundle,
				locale: LanguageManager.shared.locale,
				comment: "The title of the swipe action that removes a field's value."
			)
		}
	}

	/// The title of the action that removes an entry from a list.
	///
	/// - Tag: L10n-removeEntry
	static var removeEntry: String {
		L10n.resolve {
			String(
				localized: "catalogEditor.remove",
				defaultValue: "Remove",
				table: "Contributions",
				bundle: LanguageManager.shared.bundle,
				locale: LanguageManager.shared.locale,
				comment: "The title of the swipe action that removes an entry from a list."
			)
		}
	}

	/// The title of the note field.
	///
	/// - Tag: L10n-contributionNote
	static var contributionNote: String {
		L10n.resolve {
			String(
				localized: "catalogEditor.note",
				defaultValue: "Note",
				table: "Contributions",
				bundle: LanguageManager.shared.bundle,
				locale: LanguageManager.shared.locale,
				comment: "The title of the field where people explain their changes."
			)
		}
	}

	/// The placeholder of the note field.
	///
	/// - Tag: L10n-contributionNotePlaceholder
	static var contributionNotePlaceholder: String {
		L10n.resolve {
			String(
				localized: "What you changed, and why",
				table: "Contributions",
				bundle: LanguageManager.shared.bundle,
				locale: LanguageManager.shared.locale,
				comment: "The placeholder of the field where people explain their changes."
			)
		}
	}

	/// The title of the source field.
	///
	/// - Tag: L10n-contributionSource
	static var contributionSource: String {
		L10n.resolve {
			String(
				localized: "catalogEditor.source",
				defaultValue: "Source",
				table: "Contributions",
				bundle: LanguageManager.shared.bundle,
				locale: LanguageManager.shared.locale,
				comment: "The title of the field that links to where the changes come from."
			)
		}
	}

	/// The footer under the source field.
	///
	/// - Tag: L10n-contributionSourceFooter
	static var contributionSourceFooter: String {
		L10n.resolve {
			String(
				localized: "Add a source. Only changes to synopses, taglines, and other names can go without one.",
				table: "Contributions",
				bundle: LanguageManager.shared.bundle,
				locale: LanguageManager.shared.locale,
				comment: "The footer under the field that links to where the changes come from."
			)
		}
	}

	/// The label of a change that waits for review.
	///
	/// - Tag: L10n-needsReview
	static var needsReview: String {
		L10n.resolve {
			String(
				localized: "Needs Review",
				table: "Contributions",
				bundle: LanguageManager.shared.bundle,
				locale: LanguageManager.shared.locale,
				comment: "The label of a change that waits for staff or community review."
			)
		}
	}

	/// The message shown once every change is live.
	///
	/// - Tag: L10n-changesSaved
	static var changesSaved: String {
		L10n.resolve {
			String(
				localized: "Your changes were saved.",
				table: "Contributions",
				bundle: LanguageManager.shared.bundle,
				locale: LanguageManager.shared.locale,
				comment: "The message shown once every change is live."
			)
		}
	}

	/// The message shown once every change waits for review.
	///
	/// - Tag: L10n-changesSentForReview
	static var changesSentForReview: String {
		L10n.resolve {
			String(
				localized: "Your changes were sent for review.",
				table: "Contributions",
				bundle: LanguageManager.shared.bundle,
				locale: LanguageManager.shared.locale,
				comment: "The message shown once every change waits for review."
			)
		}
	}

	/// The message shown once some changes are live and the rest wait for review.
	///
	/// - Tag: L10n-changesPartlySaved
	static var changesPartlySaved: String {
		L10n.resolve {
			String(
				localized: "Some of your changes are live, and the rest were sent for review.",
				table: "Contributions",
				bundle: LanguageManager.shared.bundle,
				locale: LanguageManager.shared.locale,
				comment: "The message shown once some changes are live and the rest wait for review."
			)
		}
	}

	/// The message shown once a new entry waits for review.
	///
	/// - Tag: L10n-newEntrySentForReview
	static var newEntrySentForReview: String {
		L10n.resolve {
			String(
				localized: "It was sent for review. You can follow it in Your Contributions.",
				table: "Contributions",
				bundle: LanguageManager.shared.bundle,
				locale: LanguageManager.shared.locale,
				comment: "The message shown once a new anime, manga, game, season, episode, person, or character waits for review."
			)
		}
	}

	/// The message shown once a new entry is added.
	///
	/// - Tag: L10n-newEntryAdded
	static var newEntryAdded: String {
		L10n.resolve {
			String(
				localized: "It was added.",
				table: "Contributions",
				bundle: LanguageManager.shared.bundle,
				locale: LanguageManager.shared.locale,
				comment: "The message shown once a new anime, manga, game, season, episode, person, or character is added."
			)
		}
	}

	/// The title of the alert that asks to discard the changes.
	///
	/// - Tag: L10n-discardChangesTitle
	static var discardChangesTitle: String {
		L10n.resolve {
			String(
				localized: "Discard your changes?",
				table: "Contributions",
				bundle: LanguageManager.shared.bundle,
				locale: LanguageManager.shared.locale,
				comment: "The title of the alert that asks whether to close the editor without submitting the changes."
			)
		}
	}

	/// The title of the button that saves a row of a list.
	///
	/// - Tag: L10n-saveRow
	static var saveRow: String {
		L10n.resolve {
			String(
				localized: "catalogEditor.saveRow",
				defaultValue: "Done",
				table: "Contributions",
				bundle: LanguageManager.shared.bundle,
				locale: LanguageManager.shared.locale,
				comment: "The title of the navigation bar button that keeps a row being filled in, like a cast member."
			)
		}
	}

	/// The placeholder of the field that searches the entries a list can pick.
	///
	/// - Tag: L10n-searchEntries
	static var searchEntries: String {
		L10n.resolve {
			String(
				localized: "catalogEditor.search",
				defaultValue: "Search",
				table: "Contributions",
				bundle: LanguageManager.shared.bundle,
				locale: LanguageManager.shared.locale,
				comment: "The placeholder of the field that searches the entries a list can pick, like genres or characters."
			)
		}
	}
}
