//
//  WeakScriptMessageHandler.swift
//  Kurozora
//
//  Created by Khoren Katklian on 09/12/2026.
//  Copyright © 2026 Kurozora. All rights reserved.
//

import WebKit

/// A script message handler that forwards messages to a weakly held handler.
final class WeakScriptMessageHandler: NSObject, WKScriptMessageHandler {
	// MARK: - Properties
	/// The handler that receives the forwarded messages.
	private weak var handler: WKScriptMessageHandler?

	// MARK: - Initializers
	/// Creates a handler that forwards messages to the given handler.
	///
	/// - Parameter handler: The handler that receives the forwarded messages.
	init(handler: WKScriptMessageHandler) {
		self.handler = handler
		super.init()
	}

	// MARK: - Functions
	func userContentController(_ userContentController: WKUserContentController, didReceive message: WKScriptMessage) {
		self.handler?.userContentController(userContentController, didReceive: message)
	}
}
