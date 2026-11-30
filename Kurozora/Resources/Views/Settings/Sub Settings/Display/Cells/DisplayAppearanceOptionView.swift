//
//  DisplayAppearanceOptionView.swift
//  Kurozora
//
//  Created by Khoren Katklian on 11/02/2026.
//  Copyright © 2026 Kurozora. All rights reserved.
//

import UIKit

final class DisplayAppearanceOptionView: UIView {
	// MARK: - Subviews
	private let previewView: ThemePreviewView = {
		let previewView = ThemePreviewView()
		previewView.translatesAutoresizingMaskIntoConstraints = false
		return previewView
	}()

	private let themeButton: UIButton = {
		var configuration = UIButton.Configuration.plain()
		configuration.contentInsets = NSDirectionalEdgeInsets(top: 2, leading: 2, bottom: 2, trailing: 2)
		configuration.titleLineBreakMode = .byTruncatingTail
		configuration.titleTextAttributesTransformer = UIConfigurationTextAttributesTransformer { attributes in
			var attributes = attributes
			attributes.font = UIFont.systemFont(ofSize: UIFont.preferredFont(forTextStyle: .subheadline).pointSize, weight: .semibold)
			return attributes
		}

		let button = UIButton(configuration: configuration)
		button.translatesAutoresizingMaskIntoConstraints = false
		button.theme_tintColor = KThemePicker.tintColor.rawValue
		return button
	}()

	private let stageLabel: KSecondaryLabel = {
		let label = KSecondaryLabel()
		label.translatesAutoresizingMaskIntoConstraints = false
		label.textAlignment = .center
		label.numberOfLines = 2
		label.lineBreakMode = .byTruncatingTail
		label.font = UIFont.preferredFont(forTextStyle: .caption1)
		return label
	}()

	private let selectedImageView: UIImageView = {
		let imageView = UIImageView()
		imageView.translatesAutoresizingMaskIntoConstraints = false
		imageView.contentMode = .scaleAspectFit
		imageView.theme_tintColor = KThemePicker.tintColor.rawValue
		imageView.layer.theme_borderColor = KThemePicker.borderColor.cgColorPicker
		imageView.layerCornerRadius = 15
		return imageView
	}()

	private let button: UIButton = {
		let button = UIButton(type: .custom)
		button.translatesAutoresizingMaskIntoConstraints = false
		return button
	}()

	// MARK: - Properties
	var didSelect: (() -> Void)?

	/// The action performed when the theme name is tapped.
	var didTapTheme: (() -> Void)?

	var isOptionEnabled: Bool = true {
		didSet {
			self.updateEnabledState()
		}
	}

	// MARK: - Initializers
	override init(frame: CGRect) {
		super.init(frame: frame)
		self.sharedInit()
	}

	required init?(coder: NSCoder) {
		super.init(coder: coder)
		self.sharedInit()
	}

	// MARK: - Functions
	func configure(themeIdentifier: String, themeName: String, stageTitle: String, isSelected: Bool) {
		self.previewView.configure(themeIdentifier: themeIdentifier)
		self.themeButton.configuration?.title = themeName
		self.stageLabel.text = stageTitle
		self.setSelected(isSelected)
	}

	func setSelected(_ isSelected: Bool) {
		if isSelected {
			self.selectedImageView.layer.borderWidth = 0
			self.selectedImageView.image = UIImage(systemName: "checkmark.circle.fill")
		} else {
			self.selectedImageView.layer.borderWidth = 2
			self.selectedImageView.image = nil
		}
	}

	private func sharedInit() {
		self.directionalLayoutMargins = NSDirectionalEdgeInsets(top: 0, leading: 8, bottom: 0, trailing: 8)

		self.button.addTarget(self, action: #selector(self.optionTapped), for: .touchUpInside)
		self.themeButton.addTarget(self, action: #selector(self.themeTapped), for: .touchUpInside)

		self.addSubview(self.previewView)
		self.addSubview(self.themeButton)
		self.addSubview(self.stageLabel)
		self.addSubview(self.selectedImageView)
		self.addSubview(self.button)

		let twoLineHeight = (" \n " as NSString).boundingRect(with: CGSize(width: CGFloat.greatestFiniteMagnitude, height: .greatestFiniteMagnitude), options: .usesLineFragmentOrigin, attributes: [.font: self.stageLabel.font as Any], context: nil).height
		let selectedImageViewTopConstraint = self.selectedImageView.topAnchor.constraint(equalTo: self.stageLabel.bottomAnchor, constant: 8)
		selectedImageViewTopConstraint.priority = .defaultLow

		NSLayoutConstraint.activate([
			self.widthAnchor.constraint(equalToConstant: 100),

			self.previewView.topAnchor.constraint(equalTo: self.topAnchor),
			self.previewView.leadingAnchor.constraint(greaterThanOrEqualTo: self.layoutMarginsGuide.leadingAnchor),
			self.layoutMarginsGuide.trailingAnchor.constraint(greaterThanOrEqualTo: self.previewView.trailingAnchor),
			self.previewView.centerXAnchor.constraint(equalTo: self.centerXAnchor),
			self.previewView.widthAnchor.constraint(equalToConstant: 62),
			self.previewView.heightAnchor.constraint(equalToConstant: 120),

			self.themeButton.topAnchor.constraint(equalTo: self.previewView.bottomAnchor, constant: 6),
			self.themeButton.leadingAnchor.constraint(greaterThanOrEqualTo: self.leadingAnchor),
			self.trailingAnchor.constraint(greaterThanOrEqualTo: self.themeButton.trailingAnchor),
			self.themeButton.centerXAnchor.constraint(equalTo: self.previewView.centerXAnchor),

			self.stageLabel.topAnchor.constraint(equalTo: self.themeButton.bottomAnchor),
			self.stageLabel.leadingAnchor.constraint(greaterThanOrEqualTo: self.layoutMarginsGuide.leadingAnchor),
			self.layoutMarginsGuide.trailingAnchor.constraint(greaterThanOrEqualTo: self.stageLabel.trailingAnchor),
			self.stageLabel.centerXAnchor.constraint(equalTo: self.previewView.centerXAnchor),

			self.selectedImageView.topAnchor.constraint(greaterThanOrEqualTo: self.stageLabel.bottomAnchor, constant: 8),
			self.selectedImageView.topAnchor.constraint(greaterThanOrEqualTo: self.stageLabel.topAnchor, constant: ceil(twoLineHeight) + 8),
			selectedImageViewTopConstraint,
			self.selectedImageView.widthAnchor.constraint(equalToConstant: 30),
			self.selectedImageView.heightAnchor.constraint(equalToConstant: 30),
			self.selectedImageView.centerXAnchor.constraint(equalTo: self.previewView.centerXAnchor),
			self.bottomAnchor.constraint(equalTo: self.selectedImageView.bottomAnchor),

			self.button.topAnchor.constraint(equalTo: self.topAnchor),
			self.button.leadingAnchor.constraint(equalTo: self.previewView.leadingAnchor),
			self.previewView.trailingAnchor.constraint(equalTo: self.button.trailingAnchor),
			self.previewView.bottomAnchor.constraint(equalTo: self.button.bottomAnchor)
		])

		self.updateEnabledState()
	}

	private func updateEnabledState() {
		self.button.isUserInteractionEnabled = self.isOptionEnabled
		self.selectedImageView.alpha = self.isOptionEnabled ? 1.0 : 0.5
	}

	@objc private func themeTapped() {
		self.didTapTheme?()
	}

	@objc private func optionTapped() {
		self.didSelect?()
	}
}
