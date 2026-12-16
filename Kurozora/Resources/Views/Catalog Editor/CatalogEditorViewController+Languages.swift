//
//  CatalogEditorViewController+Languages.swift
//  Kurozora
//
//  Created by Khoren Katklian on 16/12/2026.
//  Copyright © 2026 Kurozora. All rights reserved.
//

import KurozoraKit
import UIKit

// MARK: - Languages
extension CatalogEditorViewController {
	/// The index of the card holding the translated fields.
	var translationCardIndex: Int? {
		return self.cards.firstIndex(where: \.isTranslationCard)
	}

	/// The languages of the translated fields in page order.
	var translationLocales: [String] {
		guard let index = self.translationCardIndex else { return [] }

		var locales: [String] = []

		for key in self.cards[index].fieldKeys {
			guard let translationKey = CatalogEditorTranslationKey(key: key), !locales.contains(translationKey.locale) else { continue }
			locales.append(translationKey.locale)
		}

		return locales
	}

	/// The language the translated fields show.
	var shownLocale: String? {
		let locales = self.translationLocales

		if let selectedLocale = self.selectedLocale, locales.contains(selectedLocale) {
			return selectedLocale
		}

		return locales.first
	}

	/// The rows of the card holding the translated fields.
	///
	/// - Parameter card: The card.
	///
	/// - Returns: The rows of the card.
	func translationRows(of card: CatalogEditorCard) -> [CatalogEditorRow] {
		guard let firstKey = card.fieldKeys.first, let shownLocale = self.shownLocale else { return [] }

		let shownKeys = card.fieldKeys.filter { CatalogEditorTranslationKey(key: $0)?.locale == shownLocale }
		var rows: [CatalogEditorRow] = [.language(firstKey)]
		rows += shownKeys.flatMap { self.rows(of: $0) }

		if self.addedLocales.contains(shownLocale), let shownKey = shownKeys.first {
			rows.append(.removeLanguage(shownKey))
		}

		return rows
	}

	/// The name of a language.
	///
	/// - Parameter locale: The code of the language.
	///
	/// - Returns: The name of the language.
	func languageName(of locale: String) -> String {
		let languageName = LanguageManager.shared.locale.localizedString(forLanguageCode: locale) ?? locale
		return languageName.capitalizedFirstLetter
	}

	/// The menu that picks the language of the translated fields.
	///
	/// - Returns: The menu.
	func languageMenu() -> UIMenu {
		let shownLocale = self.shownLocale
		let languageActions = self.translationLocales.map { locale in
			UIAction(title: self.languageName(of: locale), state: locale == shownLocale ? .on : .off) { [weak self] _ in
				guard let self = self else { return }
				self.showLanguage(locale)
			}
		}
		let addLanguageAction = UIAction(title: L10n.addLanguage, image: UIImage(systemName: "plus")) { [weak self] _ in
			guard let self = self else { return }
			self.openLanguagePicker()
		}

		return UIMenu(children: [
			UIMenu(options: .displayInline, children: languageActions),
			UIMenu(options: .displayInline, children: [addLanguageAction])
		])
	}

	/// Shows the translated fields of a language.
	///
	/// - Parameter locale: The code of the language.
	func showLanguage(_ locale: String) {
		self.changeTranslationRows {
			self.selectedLocale = locale
		}
	}

	/// Changes the translated fields and shows them in the rows already on screen.
	///
	/// - Parameter change: The change to make.
	private func changeTranslationRows(_ change: () -> Void) {
		guard let index = self.translationCardIndex, let firstKey = self.cards[index].fieldKeys.first else { return }
		self.changeRowsInPlace(of: firstKey, change)
	}

	/// Opens the list of languages to add.
	func openLanguagePicker() {
		let shownLocales = Set(self.translationLocales)
		let items = Locale.isoLanguageCodes
			.filter { $0.count == 2 && !shownLocales.contains($0) }
			.map { SettingsPickerTableViewController.ItemKind(key: $0, value: self.languageName(of: $0)) }
			.sorted { $0.value.localizedCaseInsensitiveCompare($1.value) == .orderedAscending }

		let pickerViewController = SettingsPickerTableViewController(items: items, isSearchable: true)
		pickerViewController.title = L10n.addLanguage
		pickerViewController.selectionHandler = { [weak self] locale in
			guard let self = self else { return }
			self.addLanguage(locale)
			self.navigationController?.popToViewController(self, animated: true)
		}
		self.navigationController?.pushViewController(pickerViewController, animated: true)
	}

	/// Adds a language to the translated fields.
	///
	/// - Parameter locale: The code of the language.
	func addLanguage(_ locale: String) {
		guard
			let index = self.translationCardIndex,
			let templateLocale = self.translationLocales.first,
			!self.translationLocales.contains(locale)
		else { return }

		let templateKeys = self.cards[index].fieldKeys.filter { CatalogEditorTranslationKey(key: $0)?.locale == templateLocale }
		var newFields: [EditableField] = []

		do {
			for templateKey in templateKeys {
				guard let field = self.fields[templateKey], let translationKey = CatalogEditorTranslationKey(key: templateKey) else { continue }

				let fieldName = field.name.replacingOccurrences(of: #"\s*\([^()]*\)$"#, with: "", options: .regularExpression)
				let newKey = CatalogEditorTranslationKey(locale: locale, attribute: translationKey.attribute).key
				newFields.append(try field.emptyCopy(key: newKey, name: L10n.translatedFieldName(fieldName, self.languageName(of: locale))))
			}
		} catch {
			self.presentAlertController(title: L10n.error, message: error.localizedDescription)
			return
		}

		self.changeTranslationRows {
			for newField in newFields {
				self.fields[newField.field] = newField
				self.values[newField.field] = .null
				self.seenValues[newField.field] = .null
			}

			self.cards[index].fieldKeys.append(contentsOf: newFields.map(\.field))
			self.addedLocales.append(locale)
			self.selectedLocale = locale
		}
	}

	/// Removes a language added in the editor.
	///
	/// - Parameter locale: The code of the language.
	func removeLanguage(_ locale: String) {
		guard let index = self.translationCardIndex, self.addedLocales.contains(locale) else { return }

		let removedKeys = self.cards[index].fieldKeys.filter { CatalogEditorTranslationKey(key: $0)?.locale == locale }

		self.changeTranslationRows {
			self.cards[index].fieldKeys.removeAll { removedKeys.contains($0) }
			self.addedLocales.removeAll { $0 == locale }
			self.selectedLocale = nil

			for removedKey in removedKeys {
				self.fields[removedKey] = nil
				self.values[removedKey] = nil
				self.seenValues[removedKey] = nil
			}
		}
	}
}
