//
//  CatalogEditorFieldCell.swift
//  Kurozora
//
//  Created by Khoren Katklian on 16/12/2026.
//  Copyright © 2026 Kurozora. All rights reserved.
//

import UIKit

/// The delegate of a catalog editor field cell.
protocol CatalogEditorFieldCellDelegate: AnyObject {
	/// Tells the delegate the switch of the cell changed.
	///
	/// - Parameters:
	///    - cell: The cell whose switch changed.
	///    - isOn: Whether the switch is on.
	func catalogEditorFieldCell(_ cell: CatalogEditorFieldCell, didToggle isOn: Bool)

	/// Tells the delegate the date of the cell changed.
	///
	/// - Parameters:
	///    - cell: The cell whose date changed.
	///    - date: The new date.
	func catalogEditorFieldCell(_ cell: CatalogEditorFieldCell, didChangeDate date: Date)

	/// Tells the delegate the color of the cell changed.
	///
	/// - Parameters:
	///    - cell: The cell whose color changed.
	///    - color: The new color.
	func catalogEditorFieldCell(_ cell: CatalogEditorFieldCell, didPickColor color: UIColor?)
}

extension CatalogEditorFieldCellDelegate {
	func catalogEditorFieldCell(_ cell: CatalogEditorFieldCell, didToggle isOn: Bool) {}

	func catalogEditorFieldCell(_ cell: CatalogEditorFieldCell, didChangeDate date: Date) {}

	func catalogEditorFieldCell(_ cell: CatalogEditorFieldCell, didPickColor color: UIColor?) {}
}

/// A row with a title, a help line and a trailing value or control.
class CatalogEditorFieldCell: KTableViewCell {
	// MARK: - Views
	/// The title of the field.
	let titleLabel = KLabel()

	/// The text under the title.
	let helpLabel = KSecondaryLabel()

	/// The value shown at the trailing edge.
	let detailLabel = KSecondaryLabel()

	/// The switch shown at the trailing edge.
	let toggleSwitch = KSwitch()

	/// The menu button shown at the trailing edge.
	let menuButton = UIButton(type: .system)

	/// The date picker shown at the trailing edge.
	let datePicker = UIDatePicker()

	/// The color well shown at the trailing edge.
	let colorWell = UIColorWell()

	/// The chevron shown when the cell opens another screen.
	let chevronImageView = UIImageView(image: UIImage(systemName: "chevron.forward"))

	/// The stack of views at the trailing edge.
	private let trailingStackView = UIStackView()

	// MARK: - Properties
	override var isSkeletonEnabled: Bool {
		return false
	}

	/// The object that receives the cell's changes.
	weak var delegate: CatalogEditorFieldCellDelegate?

	// MARK: - Functions
	override func sharedInit() {
		super.sharedInit()

		self.titleLabel.font = .preferredFont(forTextStyle: .body)
		self.titleLabel.adjustsFontForContentSizeCategory = true
		self.titleLabel.numberOfLines = 0

		self.helpLabel.font = .preferredFont(forTextStyle: .footnote)
		self.helpLabel.adjustsFontForContentSizeCategory = true
		self.helpLabel.numberOfLines = 0

		self.detailLabel.font = .preferredFont(forTextStyle: .body)
		self.detailLabel.adjustsFontForContentSizeCategory = true
		self.detailLabel.textAlignment = .right
		self.detailLabel.numberOfLines = 0

		self.toggleSwitch.addTarget(self, action: #selector(self.switchDidToggle), for: .valueChanged)

		self.menuButton.translatesAutoresizingMaskIntoConstraints = false
		self.menuButton.showsMenuAsPrimaryAction = true
		self.menuButton.isHidden = true

		self.datePicker.preferredDatePickerStyle = .compact
		self.datePicker.theme_tintColor = KThemePicker.tintColor.rawValue
		self.datePicker.setContentCompressionResistancePriority(.required, for: .horizontal)
		self.datePicker.addTarget(self, action: #selector(self.dateDidChange), for: .valueChanged)

		self.colorWell.supportsAlpha = false
		self.colorWell.addTarget(self, action: #selector(self.colorDidChange), for: .valueChanged)

		self.chevronImageView.theme_tintColor = KThemePicker.tableViewCellChevronColor.rawValue
		self.chevronImageView.contentMode = .scaleAspectFit
		self.chevronImageView.preferredSymbolConfiguration = UIImage.SymbolConfiguration(textStyle: .footnote, scale: .medium)

		let trailingViews: [UIView] = [self.detailLabel, self.toggleSwitch, self.datePicker, self.colorWell, self.chevronImageView]
		trailingViews.forEach { trailingView in
			trailingView.setContentHuggingPriority(.required, for: .horizontal)
			self.trailingStackView.addArrangedSubview(trailingView)
		}

		self.trailingStackView.axis = .horizontal
		self.trailingStackView.alignment = .center
		self.trailingStackView.spacing = 8

		let fieldStackView = UIStackView(arrangedSubviews: [self.titleLabel, self.trailingStackView])
		fieldStackView.axis = .horizontal
		fieldStackView.alignment = .center
		fieldStackView.spacing = 12

		let stackView = UIStackView(arrangedSubviews: [fieldStackView, self.helpLabel])
		stackView.translatesAutoresizingMaskIntoConstraints = false
		stackView.axis = .vertical
		stackView.spacing = 4
		self.contentView.addSubview(stackView)
		self.contentView.addSubview(self.menuButton)

		NSLayoutConstraint.activate([
			stackView.topAnchor.constraint(equalTo: self.contentView.topAnchor, constant: 10),
			stackView.bottomAnchor.constraint(equalTo: self.contentView.bottomAnchor, constant: -10),
			stackView.leadingAnchor.constraint(equalTo: self.contentView.layoutMarginsGuide.leadingAnchor),
			stackView.trailingAnchor.constraint(equalTo: self.contentView.layoutMarginsGuide.trailingAnchor),
			fieldStackView.heightAnchor.constraint(greaterThanOrEqualToConstant: 30),
			self.trailingStackView.widthAnchor.constraint(lessThanOrEqualTo: fieldStackView.widthAnchor, multiplier: 0.7),
			self.menuButton.topAnchor.constraint(equalTo: self.contentView.topAnchor),
			self.menuButton.bottomAnchor.constraint(equalTo: self.contentView.bottomAnchor),
			self.menuButton.leadingAnchor.constraint(equalTo: self.trailingStackView.leadingAnchor, constant: -8),
			self.menuButton.trailingAnchor.constraint(equalTo: self.contentView.trailingAnchor)
		])
	}

	/// Hides the trailing stack when none of its views are shown.
	private func updateTrailingStackVisibility() {
		self.trailingStackView.isHidden = self.trailingStackView.arrangedSubviews.allSatisfy(\.isHidden)
	}

	/// Configures the cell with the given title and help line.
	///
	/// - Parameters:
	///    - title: The title of the field.
	///    - help: The text under the title.
	///    - isSelectable: Whether the cell can be selected.
	func configure(title: String?, help: String?, isSelectable: Bool = false) {
		self.titleLabel.text = title
		self.titleLabel.theme_textColor = KThemePicker.textColor.rawValue
		self.contentView.alpha = 1.0
		self.helpLabel.text = help
		self.helpLabel.isHidden = help == nil
		self.selectionStyle = isSelectable ? .default : .none
		self.chevronImageView.isHidden = !isSelectable
		self.detailLabel.isHidden = true
		self.detailLabel.theme_textColor = KThemePicker.subTextColor.rawValue
		self.toggleSwitch.isHidden = true
		self.menuButton.isHidden = true
		self.menuButton.isEnabled = true
		self.datePicker.isHidden = true
		self.colorWell.isHidden = true
		self.updateTrailingStackVisibility()
	}

	/// Configures the cell as a tinted action.
	///
	/// - Parameters:
	///    - title: The title of the action.
	///    - isEnabled: Whether the action can be used.
	///    - isDestructive: Whether the action removes something.
	func configureAction(title: String, isEnabled: Bool = true, isDestructive: Bool = false) {
		self.configure(title: title, help: nil)
		self.contentView.alpha = isEnabled ? 1.0 : 0.5
		self.selectionStyle = isEnabled ? .default : .none

		if isDestructive {
			self.titleLabel.theme_textColor = nil
			self.titleLabel.textColor = .systemRed
		} else {
			self.titleLabel.theme_textColor = KThemePicker.tintColor.rawValue
		}
	}

	/// Shows a value at the trailing edge.
	///
	/// - Parameter text: The value.
	func showDetail(_ text: String?) {
		self.detailLabel.text = text
		self.detailLabel.isHidden = text == nil
		self.updateTrailingStackVisibility()
	}

	/// Shows a switch at the trailing edge.
	///
	/// - Parameter isOn: Whether the switch is on.
	func showSwitch(isOn: Bool) {
		self.toggleSwitch.isOn = isOn
		self.toggleSwitch.isHidden = false
		self.updateTrailingStackVisibility()
	}

	/// Shows a menu and its picked value at the trailing edge.
	///
	/// - Parameters:
	///    - title: The picked value.
	///    - menu: The menu.
	///    - isEnabled: Whether the menu can be opened.
	func showMenu(title: String, menu: UIMenu, isEnabled: Bool = true) {
		self.showDetail(title)
		self.detailLabel.theme_textColor = isEnabled ? KThemePicker.tintColor.rawValue : KThemePicker.subTextColor.rawValue
		self.menuButton.menu = menu
		self.menuButton.isEnabled = isEnabled
		self.menuButton.isHidden = false
		self.menuButton.accessibilityLabel = self.titleLabel.text
		self.menuButton.accessibilityValue = title
	}

	/// Shows a date picker at the trailing edge.
	///
	/// - Parameters:
	///    - date: The date of the picker.
	///    - mode: The mode of the picker.
	func showDatePicker(date: Date, mode: UIDatePicker.Mode) {
		self.datePicker.timeZone = TimeZone(identifier: "UTC")
		self.datePicker.datePickerMode = mode
		self.datePicker.setDate(date, animated: false)
		self.datePicker.isHidden = false
		self.updateTrailingStackVisibility()
	}

	/// Shows a color well at the trailing edge.
	///
	/// - Parameters:
	///    - color: The color of the well.
	///    - title: The title of the color picker.
	func showColorWell(color: UIColor?, title: String?) {
		self.colorWell.selectedColor = color
		self.colorWell.title = title
		self.colorWell.isHidden = false
		self.updateTrailingStackVisibility()
	}

	/// Sends the picked color to the delegate.
	@objc private func colorDidChange() {
		self.delegate?.catalogEditorFieldCell(self, didPickColor: self.colorWell.selectedColor)
	}

	/// Sends the switch's state to the delegate.
	@objc private func switchDidToggle() {
		self.delegate?.catalogEditorFieldCell(self, didToggle: self.toggleSwitch.isOn)
	}

	/// Sends the picked date to the delegate.
	@objc private func dateDidChange() {
		self.delegate?.catalogEditorFieldCell(self, didChangeDate: self.datePicker.date)
	}
}
