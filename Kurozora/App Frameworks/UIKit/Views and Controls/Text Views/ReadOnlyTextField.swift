//
//  ReadOnlyTextField.swift
//  Kurozora
//
//  Created by Khoren Katklian on 09/12/2026.
//  Copyright © 2026 Kurozora. All rights reserved.
//

import UIKit

/// A themed text field whose text can be selected and copied but not changed.
final class ReadOnlyTextField: KTextField {
	// MARK: - Functions
	override func sharedInit() {
		super.sharedInit()

		self.delegate = self
		self.inputView = UIView()
		self.inputAssistantItem.leadingBarButtonGroups = []
		self.inputAssistantItem.trailingBarButtonGroups = []
		self.autocorrectionType = .no
		self.spellCheckingType = .no
	}

	override func canPerformAction(_ action: Selector, withSender sender: Any?) -> Bool {
		switch action {
		case #selector(self.copy(_:)), #selector(self.select(_:)), #selector(self.selectAll(_:)):
			return super.canPerformAction(action, withSender: sender)
		default:
			return false
		}
	}

	override func buildMenu(with builder: UIMenuBuilder) {
		if #available(iOS 17.0, macCatalyst 17.0, *) {
			builder.remove(menu: .autoFill)
		}

		super.buildMenu(with: builder)
	}
}

// MARK: - UITextFieldDelegate
extension ReadOnlyTextField: UITextFieldDelegate {
	func textField(_ textField: UITextField, shouldChangeCharactersIn range: NSRange, replacementString string: String) -> Bool {
		return false
	}
}
