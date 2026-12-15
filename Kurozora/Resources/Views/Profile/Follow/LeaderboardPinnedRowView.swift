//
//  LeaderboardPinnedRowView.swift
//  Kurozora
//
//  Created by Khoren Katklian on 15/12/2026.
//  Copyright © 2026 Kurozora. All rights reserved.
//

import KurozoraKit
import UIKit

/// The signed-in user's row pinned to the bottom of the reputation leaderboard.
final class LeaderboardPinnedRowView: UIView {
	// MARK: - Properties
	/// The space between the sides of the glass and the lockup.
	static let padding: CGFloat = 8.0

	/// The lockup showing the signed-in user.
	let lockupCell: UserLockupCollectionViewCell

	/// The glass behind the lockup.
	private let backgroundView = UIVisualEffectView()

	// MARK: - Initializers
	override init(frame: CGRect) {
		guard let lockupCell = UserLockupCollectionViewCell.nib.instantiate(withOwner: nil).first as? UserLockupCollectionViewCell else {
			preconditionFailure("UserLockupCollectionViewCell is not backed by a nib.")
		}

		self.lockupCell = lockupCell
		super.init(frame: frame)
		self.configureView()
	}

	required init?(coder: NSCoder) {
		fatalError("init(coder:) has not been implemented")
	}

	// MARK: - View Lifecycle
	override func layoutSubviews() {
		super.layoutSubviews()

		if #unavailable(iOS 26.0) {
			self.backgroundView.layer.cornerRadius = self.bounds.height / 2.0
		}
	}

	// MARK: - Functions
	/// Shows the given user at the given rank.
	///
	/// - Parameters:
	///    - user: The signed-in user.
	///    - rank: The user's place on the leaderboard.
	func configure(using user: User, rank: Int?) {
		if user.attributes.reputationCount > 0 {
			self.lockupCell.configureForLeaderboard(using: user, rank: rank)
		} else {
			self.lockupCell.configureForLeaderboardInvitation(using: user)
		}
	}

	/// Places the lockup on the glass.
	private func configureView() {
		self.translatesAutoresizingMaskIntoConstraints = false

		if #available(iOS 26.0, *) {
			let glassEffect = UIGlassEffect()
			glassEffect.isInteractive = true
			self.backgroundView.effect = glassEffect
			self.backgroundView.cornerConfiguration = .capsule()
		} else {
			self.backgroundView.effect = UIBlurEffect(style: .systemUltraThinMaterial)
			self.backgroundView.clipsToBounds = true
			self.backgroundView.layer.cornerCurve = .continuous
		}

		self.backgroundView.translatesAutoresizingMaskIntoConstraints = false
		self.lockupCell.translatesAutoresizingMaskIntoConstraints = false
		self.lockupCell.isUserInteractionEnabled = false

		self.addSubview(self.backgroundView)
		self.backgroundView.contentView.addSubview(self.lockupCell)

		NSLayoutConstraint.activate([
			self.backgroundView.topAnchor.constraint(equalTo: self.topAnchor),
			self.backgroundView.leadingAnchor.constraint(equalTo: self.leadingAnchor),
			self.backgroundView.trailingAnchor.constraint(equalTo: self.trailingAnchor),
			self.backgroundView.bottomAnchor.constraint(equalTo: self.bottomAnchor),

			self.lockupCell.topAnchor.constraint(equalTo: self.backgroundView.contentView.topAnchor),
			self.lockupCell.leadingAnchor.constraint(equalTo: self.backgroundView.contentView.leadingAnchor, constant: Self.padding),
			self.lockupCell.trailingAnchor.constraint(equalTo: self.backgroundView.contentView.trailingAnchor, constant: -Self.padding),
			self.lockupCell.bottomAnchor.constraint(equalTo: self.backgroundView.contentView.bottomAnchor),
		])
	}
}
