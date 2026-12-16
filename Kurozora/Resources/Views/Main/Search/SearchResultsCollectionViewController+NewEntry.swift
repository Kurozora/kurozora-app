//
//  SearchResultsCollectionViewController+NewEntry.swift
//  Kurozora
//
//  Created by Khoren Katklian on 16/12/2026.
//  Copyright © 2026 Kurozora. All rights reserved.
//

import KurozoraKit
import UIKit

// MARK: - New Entry
extension SearchResultsCollectionViewController {
	/// Whether a search of the catalog found nothing the signed in user could suggest.
	var isOfferingNewEntry: Bool {
		return self.currentScope == .kurozora
			&& self.searchResults != nil
			&& !self.searchQuery.isEmpty
			&& self.searchTypes.isEmpty
			&& User.current?.attributes.canContribute == true
	}

	/// Offers to suggest a new entry when a search of the catalog finds nothing.
	///
	/// - Parameter scope: The scope of the search.
	func updateNewEntryView(for scope: SearchScope) {
		guard
			scope == .kurozora,
			self.isOfferingNewEntry,
			self.dataSource.snapshot().numberOfItems == 0
		else {
			self.collectionView.backgroundView = nil
			return
		}

		if let image = UIImage(systemName: "magnifyingglass") {
			self.emptyBackgroundView.configureImageView(image: image)
		}

		self.emptyBackgroundView.configureLabels(title: L10n.noSearchResultsTitle, detail: L10n.noSearchResultsDetail)
		self.emptyBackgroundView.configureButton(title: L10n.suggestNewEntry, handler: nil)
		self.emptyBackgroundView.button.menu = UIMenu(children: ContributionEntryKind.suggestibleKinds.map { kind in
			UIAction(title: kind.suggestNewEntryTitle) { [weak self] _ in
				guard let self = self else { return }
				ContributionEntryKind.presentCatalogEditor(for: .newEntry(kind), title: kind.newEntryEditorTitle, in: self)
			}
		})
		self.emptyBackgroundView.button.showsMenuAsPrimaryAction = true
		self.collectionView.backgroundView = self.emptyBackgroundView
	}
}
