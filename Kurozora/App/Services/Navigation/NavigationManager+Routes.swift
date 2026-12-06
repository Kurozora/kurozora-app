//
//  NavigationManager+Routes.swift
//  Kurozora
//
//  Created by Khoren Katklian on 08/12/2026.
//  Copyright © 2026 Kurozora. All rights reserved.
//

import KurozoraKit
import UIKit

extension NavigationManager {
	// MARK: - Titles
	/// Routes a show link to the show or one of its pages.
	///
	/// - Parameters:
	///    - pathComponents: The path components of the link.
	///    - context: The navigation context to present on.
	func routeShow(_ pathComponents: [String], context: NavigationContext) async {
		guard let idComponent = pathComponents.first else { return }

		switch idComponent {
		case "trailers":
			context.show(TrailersCollectionViewController())
			return
		case "seasons":
			self.showSeasonalBrowse(of: .shows, pathComponents: pathComponents, context: context)
			return
		case "upcoming":
			let showsListCollectionViewController = ShowsListCollectionViewController()
			showsListCollectionViewController.title = L10n.upcomingAnime
			showsListCollectionViewController.showsListFetchType = .upcoming
			context.show(showsListCollectionViewController)
			return
		case "continuing":
			context.selectTab(.home)
			return
		default:
			break
		}

		let showIdentity = ShowIdentity(id: KurozoraItemID(idComponent))

		switch pathComponents.dropFirst().first {
		case "cast":
			self.showCastList(of: .show, titleID: showIdentity.id, context: context)
		case "staff":
			let staffListCollectionViewController = StaffListCollectionViewController()
			staffListCollectionViewController.staffKind = .show
			staffListCollectionViewController.showIdentity = showIdentity
			context.show(staffListCollectionViewController)
		case "songs":
			let showSongsListCollectionViewController = ShowSongsListCollectionViewController()
			showSongsListCollectionViewController.showIdentity = showIdentity
			context.show(showSongsListCollectionViewController)
		case "studios":
			let studiosListCollectionViewController = StudiosListCollectionViewController()
			studiosListCollectionViewController.showIdentity = showIdentity
			studiosListCollectionViewController.studiosListFetchType = .show
			context.show(studiosListCollectionViewController)
		case "seasons":
			let seasonsListCollectionViewController = SeasonsListCollectionViewController()
			seasonsListCollectionViewController.showIdentity = showIdentity
			context.show(seasonsListCollectionViewController)
		case "related-shows", "related-anime":
			let showsListCollectionViewController = ShowsListCollectionViewController()
			showsListCollectionViewController.title = L10n.relatedShows
			showsListCollectionViewController.showIdentity = showIdentity
			showsListCollectionViewController.showsListFetchType = .relatedShow
			context.show(showsListCollectionViewController)
		case "related-mangas", "related-literatures":
			let literaturesListCollectionViewController = LiteraturesListCollectionViewController()
			literaturesListCollectionViewController.title = L10n.relatedLiteratures
			literaturesListCollectionViewController.showIdentity = showIdentity
			literaturesListCollectionViewController.literaturesListFetchType = .show
			context.show(literaturesListCollectionViewController)
		case "related-games":
			let gamesListCollectionViewController = GamesListCollectionViewController()
			gamesListCollectionViewController.title = L10n.relatedGames
			gamesListCollectionViewController.showIdentity = showIdentity
			gamesListCollectionViewController.gamesListFetchType = .show
			context.show(gamesListCollectionViewController)
		case "parentalguide":
			let parentalGuideCollectionViewController = ParentalGuideCollectionViewController()
			parentalGuideCollectionViewController.mediaType = .show(showIdentity, title: nil, ratingName: nil, ratingDescription: nil)
			context.show(parentalGuideCollectionViewController)
		case "reviews":
			await self.showReviews(context: context) {
				try await KService.detail(showIdentity).response().data.first.map { .show($0) }
			}
		default:
			let showDetailsCollectionViewController = ShowDetailsCollectionViewController()(with: showIdentity.id)
			context.show(showDetailsCollectionViewController)
		}
	}

	/// Routes a literature link to the literature or one of its pages.
	///
	/// - Parameters:
	///    - pathComponents: The path components of the link.
	///    - context: The navigation context to present on.
	func routeLiterature(_ pathComponents: [String], context: NavigationContext) async {
		guard let idComponent = pathComponents.first else { return }

		switch idComponent {
		case "seasons":
			self.showSeasonalBrowse(of: .literatures, pathComponents: pathComponents, context: context)
			return
		case "upcoming", "continuing", "adapted":
			context.selectTab(.home)
			return
		default:
			break
		}

		let literatureIdentity = LiteratureIdentity(id: KurozoraItemID(idComponent))

		switch pathComponents.dropFirst().first {
		case "cast":
			self.showCastList(of: .literature, titleID: literatureIdentity.id, context: context)
		case "staff":
			let staffListCollectionViewController = StaffListCollectionViewController()
			staffListCollectionViewController.staffKind = .literature
			staffListCollectionViewController.literatureIdentity = literatureIdentity
			context.show(staffListCollectionViewController)
		case "studios":
			let studiosListCollectionViewController = StudiosListCollectionViewController()
			studiosListCollectionViewController.literatureIdentity = literatureIdentity
			studiosListCollectionViewController.studiosListFetchType = .literature
			context.show(studiosListCollectionViewController)
		case "related-shows", "related-anime":
			let showsListCollectionViewController = ShowsListCollectionViewController()
			showsListCollectionViewController.title = L10n.relatedShows
			showsListCollectionViewController.literatureIdentity = literatureIdentity
			showsListCollectionViewController.showsListFetchType = .literature
			context.show(showsListCollectionViewController)
		case "related-mangas", "related-literatures":
			let literaturesListCollectionViewController = LiteraturesListCollectionViewController()
			literaturesListCollectionViewController.title = L10n.relatedLiteratures
			literaturesListCollectionViewController.literatureIdentity = literatureIdentity
			literaturesListCollectionViewController.literaturesListFetchType = .relatedLiterature
			context.show(literaturesListCollectionViewController)
		case "related-games":
			let gamesListCollectionViewController = GamesListCollectionViewController()
			gamesListCollectionViewController.title = L10n.relatedGames
			gamesListCollectionViewController.literatureIdentity = literatureIdentity
			gamesListCollectionViewController.gamesListFetchType = .literature
			context.show(gamesListCollectionViewController)
		case "parentalguide":
			let parentalGuideCollectionViewController = ParentalGuideCollectionViewController()
			parentalGuideCollectionViewController.mediaType = .literature(literatureIdentity, title: nil, ratingName: nil, ratingDescription: nil)
			context.show(parentalGuideCollectionViewController)
		case "reviews":
			await self.showReviews(context: context) {
				try await KService.detail(literatureIdentity).response().data.first.map { .literature($0) }
			}
		default:
			let literatureDetailsCollectionViewController = LiteratureDetailsCollectionViewController()(with: literatureIdentity.id)
			context.show(literatureDetailsCollectionViewController)
		}
	}

	/// Routes a game link to the game or one of its pages.
	///
	/// - Parameters:
	///    - pathComponents: The path components of the link.
	///    - context: The navigation context to present on.
	func routeGame(_ pathComponents: [String], context: NavigationContext) async {
		guard let idComponent = pathComponents.first else { return }

		switch idComponent {
		case "trailers":
			let trailersCollectionViewController = TrailersCollectionViewController()
			trailersCollectionViewController.kind = .games
			context.show(trailersCollectionViewController)
			return
		case "seasons":
			self.showSeasonalBrowse(of: .games, pathComponents: pathComponents, context: context)
			return
		case "upcoming", "adapted":
			context.selectTab(.home)
			return
		default:
			break
		}

		let gameIdentity = GameIdentity(id: KurozoraItemID(idComponent))

		switch pathComponents.dropFirst().first {
		case "cast":
			self.showCastList(of: .game, titleID: gameIdentity.id, context: context)
		case "staff":
			let staffListCollectionViewController = StaffListCollectionViewController()
			staffListCollectionViewController.staffKind = .game
			staffListCollectionViewController.gameIdentity = gameIdentity
			context.show(staffListCollectionViewController)
		case "studios":
			let studiosListCollectionViewController = StudiosListCollectionViewController()
			studiosListCollectionViewController.gameIdentity = gameIdentity
			studiosListCollectionViewController.studiosListFetchType = .game
			context.show(studiosListCollectionViewController)
		case "related-shows", "related-anime":
			let showsListCollectionViewController = ShowsListCollectionViewController()
			showsListCollectionViewController.title = L10n.relatedShows
			showsListCollectionViewController.gameIdentity = gameIdentity
			showsListCollectionViewController.showsListFetchType = .game
			context.show(showsListCollectionViewController)
		case "related-mangas", "related-literatures":
			let literaturesListCollectionViewController = LiteraturesListCollectionViewController()
			literaturesListCollectionViewController.title = L10n.relatedLiteratures
			literaturesListCollectionViewController.gameIdentity = gameIdentity
			literaturesListCollectionViewController.literaturesListFetchType = .game
			context.show(literaturesListCollectionViewController)
		case "related-games":
			let gamesListCollectionViewController = GamesListCollectionViewController()
			gamesListCollectionViewController.title = L10n.relatedGames
			gamesListCollectionViewController.gameIdentity = gameIdentity
			gamesListCollectionViewController.gamesListFetchType = .relatedGame
			context.show(gamesListCollectionViewController)
		case "parentalguide":
			let parentalGuideCollectionViewController = ParentalGuideCollectionViewController()
			parentalGuideCollectionViewController.mediaType = .game(gameIdentity, title: nil, ratingName: nil, ratingDescription: nil)
			context.show(parentalGuideCollectionViewController)
		case "reviews":
			await self.showReviews(context: context) {
				try await KService.detail(gameIdentity).response().data.first.map { .game($0) }
			}
		default:
			let gameDetailsCollectionViewController = GameDetailsCollectionViewController()(with: gameIdentity.id)
			context.show(gameDetailsCollectionViewController)
		}
	}

	/// Routes an episode link to the episode or its reviews.
	///
	/// - Parameters:
	///    - pathComponents: The path components of the link.
	///    - context: The navigation context to present on.
	func routeEpisode(_ pathComponents: [String], context: NavigationContext) async {
		guard let idComponent = pathComponents.first else { return }
		let episodeIdentity = EpisodeIdentity(id: KurozoraItemID(idComponent))

		if pathComponents.dropFirst().first == "reviews" {
			await self.showReviews(context: context) {
				try await KService.detail(episodeIdentity).response().data.first.map { .episode($0) }
			}
		} else {
			let episodeDetailsCollectionViewController = EpisodeDetailsCollectionViewController()(with: episodeIdentity.id)
			context.show(episodeDetailsCollectionViewController)
		}
	}

	/// Routes a song link to the song or its reviews.
	///
	/// - Parameters:
	///    - pathComponents: The path components of the link.
	///    - context: The navigation context to present on.
	func routeSong(_ pathComponents: [String], context: NavigationContext) async {
		guard let idComponent = pathComponents.first, idComponent != "random" else { return }
		let songIdentity = SongIdentity(id: KurozoraItemID(idComponent))

		if pathComponents.dropFirst().first == "reviews" {
			await self.showReviews(context: context) {
				try await KService.detail(songIdentity).response().data.first.map { .song($0) }
			}
		} else {
			let songDetailsCollectionViewController = SongDetailsCollectionViewController()(with: songIdentity.id)
			context.show(songDetailsCollectionViewController)
		}
	}

	// MARK: - People, characters and studios
	/// Routes a person link to the person or one of their pages.
	///
	/// - Parameters:
	///    - pathComponents: The path components of the link.
	///    - context: The navigation context to present on.
	func routePerson(_ pathComponents: [String], context: NavigationContext) async {
		guard let idComponent = pathComponents.first, idComponent != "random" else { return }
		let personIdentity = PersonIdentity(id: KurozoraItemID(idComponent))

		switch pathComponents.dropFirst().first {
		case "shows", "anime":
			let showsListCollectionViewController = ShowsListCollectionViewController()
			showsListCollectionViewController.personIdentity = personIdentity
			showsListCollectionViewController.showsListFetchType = .person
			context.show(showsListCollectionViewController)
		case "mangas", "manga":
			let literaturesListCollectionViewController = LiteraturesListCollectionViewController()
			literaturesListCollectionViewController.personIdentity = personIdentity
			literaturesListCollectionViewController.literaturesListFetchType = .person
			context.show(literaturesListCollectionViewController)
		case "games":
			let gamesListCollectionViewController = GamesListCollectionViewController()
			gamesListCollectionViewController.personIdentity = personIdentity
			gamesListCollectionViewController.gamesListFetchType = .person
			context.show(gamesListCollectionViewController)
		case "characters":
			let charactersListCollectionViewController = CharactersListCollectionViewController()
			charactersListCollectionViewController.personIdentity = personIdentity
			charactersListCollectionViewController.charactersListFetchType = .person
			context.show(charactersListCollectionViewController)
		case "episodes":
			let episodesListCollectionViewController = EpisodesListCollectionViewController()
			episodesListCollectionViewController.personIdentity = personIdentity
			episodesListCollectionViewController.episodesListFetchType = .person
			context.show(episodesListCollectionViewController)
		case "reviews":
			await self.showReviews(context: context) {
				try await KService.detail(personIdentity).response().data.first.map { .person($0) }
			}
		default:
			let personDetailsCollectionViewController = PersonDetailsCollectionViewController()(with: personIdentity.id)
			context.show(personDetailsCollectionViewController)
		}
	}

	/// Routes a character link to the character or one of their pages.
	///
	/// - Parameters:
	///    - pathComponents: The path components of the link.
	///    - context: The navigation context to present on.
	func routeCharacter(_ pathComponents: [String], context: NavigationContext) async {
		guard let idComponent = pathComponents.first, idComponent != "random" else { return }
		let characterIdentity = CharacterIdentity(id: KurozoraItemID(idComponent))

		switch pathComponents.dropFirst().first {
		case "shows", "anime":
			let showsListCollectionViewController = ShowsListCollectionViewController()
			showsListCollectionViewController.characterIdentity = characterIdentity
			showsListCollectionViewController.showsListFetchType = .character
			context.show(showsListCollectionViewController)
		case "mangas", "manga":
			let literaturesListCollectionViewController = LiteraturesListCollectionViewController()
			literaturesListCollectionViewController.characterIdentity = characterIdentity
			literaturesListCollectionViewController.literaturesListFetchType = .character
			context.show(literaturesListCollectionViewController)
		case "games":
			let gamesListCollectionViewController = GamesListCollectionViewController()
			gamesListCollectionViewController.characterIdentity = characterIdentity
			gamesListCollectionViewController.gamesListFetchType = .character
			context.show(gamesListCollectionViewController)
		case "people":
			let peopleListCollectionViewController = PeopleListCollectionViewController()
			peopleListCollectionViewController.characterIdentity = characterIdentity
			peopleListCollectionViewController.peopleListFetchType = .character
			context.show(peopleListCollectionViewController)
		case "episodes":
			let episodesListCollectionViewController = EpisodesListCollectionViewController()
			episodesListCollectionViewController.characterIdentity = characterIdentity
			episodesListCollectionViewController.episodesListFetchType = .character
			context.show(episodesListCollectionViewController)
		case "reviews":
			await self.showReviews(context: context) {
				try await KService.detail(characterIdentity).response().data.first.map { .character($0) }
			}
		default:
			let characterDetailsCollectionViewController = CharacterDetailsCollectionViewController()(with: characterIdentity.id)
			context.show(characterDetailsCollectionViewController)
		}
	}

	/// Routes a studio link to the studio or one of its pages.
	///
	/// - Parameters:
	///    - pathComponents: The path components of the link.
	///    - context: The navigation context to present on.
	func routeStudio(_ pathComponents: [String], context: NavigationContext) async {
		guard let idComponent = pathComponents.first, idComponent != "random" else { return }
		let studioIdentity = StudioIdentity(id: KurozoraItemID(idComponent))

		switch pathComponents.dropFirst().first {
		case "shows", "anime":
			let showsListCollectionViewController = ShowsListCollectionViewController()
			showsListCollectionViewController.studioIdentity = studioIdentity
			showsListCollectionViewController.showsListFetchType = .studio
			context.show(showsListCollectionViewController)
		case "mangas", "manga":
			let literaturesListCollectionViewController = LiteraturesListCollectionViewController()
			literaturesListCollectionViewController.studioIdentity = studioIdentity
			literaturesListCollectionViewController.literaturesListFetchType = .studio
			context.show(literaturesListCollectionViewController)
		case "games":
			let gamesListCollectionViewController = GamesListCollectionViewController()
			gamesListCollectionViewController.studioIdentity = studioIdentity
			gamesListCollectionViewController.gamesListFetchType = .studio
			context.show(gamesListCollectionViewController)
		case "reviews":
			await self.showReviews(context: context) {
				try await KService.detail(studioIdentity).response().data.first.map { .studio($0) }
			}
		default:
			let studioDetailsCollectionViewController = StudioDetailsCollectionViewController()(with: studioIdentity.id)
			context.show(studioDetailsCollectionViewController)
		}
	}

	// MARK: - Users and settings
	/// Routes a user link to the profile, one of its pages, or settings.
	///
	/// - Parameters:
	///    - pathComponents: The path components of the link.
	///    - parameters: The query parameters of the link.
	///    - context: The navigation context to present on.
	func routeUser(_ pathComponents: [String], parameters: [String: String], context: NavigationContext) async {
		guard let idComponent = pathComponents.first else {
			if parameters["sort"]?.hasPrefix("reputation") == true {
				self.showReputationLeaderboard(context: context)
			} else if let userID = User.current?.id {
				let profileTableViewController = ProfileTableViewController()(with: userID)
				context.show(profileTableViewController)
			}
			return
		}

		if idComponent == "settings" {
			await self.routeSettings(Array(pathComponents.dropFirst()), context: context)
			return
		}

		let userIdentity = UserIdentity(id: KurozoraItemID(idComponent))

		switch pathComponents.dropFirst().first {
		case "followers", "following", "achievements", "ratings":
			await self.showUserPage(pathComponents[1], of: userIdentity, context: context)
		case "blocked":
			guard await WorkflowController.shared.isSignedIn() else { return }
			self.showBlockedUsers(context: context)
		default:
			let profileTableViewController = ProfileTableViewController()(with: userIdentity.id)
			context.show(profileTableViewController)
		}
	}

	/// Routes a settings link to the matching settings page.
	///
	/// - Parameters:
	///    - pathComponents: The path components after `settings`.
	///    - context: The navigation context to present on.
	func routeSettings(_ pathComponents: [String], context: NavigationContext) async {
		switch pathComponents.first {
		case "sessions":
			guard await WorkflowController.shared.isSignedIn() else { return }
			WorkflowController.shared.openSessionsManager(in: context.topViewController)
			return
		case "privacy" where pathComponents.dropFirst().first == "blocked":
			guard await WorkflowController.shared.isSignedIn() else { return }
			self.showBlockedUsers(context: context)
			return
		default:
			break
		}

		let segueIdentifier: SettingsTableViewController.SegueIdentifiers? = switch pathComponents.first {
		case "account": .accountSegue
		case "display": .displaySegue
		case "privacy": .privacySegue
		case "library": .librarySegue
		case "reminders": .remindersSegue
		case "music": .musicSegue
		case "icon": .iconSegue
		case "theme": .themeSegue
		case "tip-jar": .tipJarSegue
		default: nil
		}

		self.presentSettings(showing: segueIdentifier)
	}

	/// Presents settings with the given page visible.
	///
	/// - Parameter identifier: The identifier of the page to show.
	func presentSettings(showing identifier: SettingsTableViewController.SegueIdentifiers?) {
		let settingsSplitViewController = SettingsSplitViewController()
		settingsSplitViewController.modalPresentationStyle = .fullScreen

		let navigationController = settingsSplitViewController.viewController(for: .primary) as? KNavigationController
		let settingsTableViewController = navigationController?.viewControllers.first as? SettingsTableViewController

		UIApplication.topViewController?.present(settingsSplitViewController, animated: true) {
			guard let identifier else { return }
			settingsTableViewController?.showSecondary(identifier, sender: nil)
		}
	}

	/// Shows one of a user's pages once the user is fetched.
	///
	/// - Parameters:
	///    - page: The page to show.
	///    - userIdentity: The identity of the user.
	///    - context: The navigation context to present on.
	private func showUserPage(_ page: String, of userIdentity: UserIdentity, context: NavigationContext) async {
		do {
			guard let user = try await KService.detail(userIdentity).response().data.first else { return }

			switch page {
			case "followers", "following":
				let usersListCollectionViewController = UsersListCollectionViewController()
				usersListCollectionViewController.user = user
				usersListCollectionViewController.usersListType = page == "followers" ? .followers : .following
				usersListCollectionViewController.usersListFetchType = .follow
				context.show(usersListCollectionViewController)
			case "achievements":
				let userAchievementsCollectionViewController = UserAchievementsCollectionViewController()
				userAchievementsCollectionViewController.user = user
				context.show(userAchievementsCollectionViewController)
			case "ratings":
				let userReviewsListCollectionViewController = UserReviewsListCollectionViewController()
				userReviewsListCollectionViewController.user = user
				context.show(userReviewsListCollectionViewController)
			default:
				let profileTableViewController = ProfileTableViewController()(with: user.id)
				context.show(profileTableViewController)
			}
		} catch {
			print(error.localizedDescription)
		}
	}

	/// Shows the signed-in user's blocked users.
	///
	/// - Parameter context: The navigation context to present on.
	private func showBlockedUsers(context: NavigationContext) {
		let usersListCollectionViewController = UsersListCollectionViewController()
		usersListCollectionViewController.usersListFetchType = .blocked
		context.show(usersListCollectionViewController)
	}

	/// Shows the reputation leaderboard.
	///
	/// - Parameter context: The navigation context to present on.
	func showReputationLeaderboard(context: NavigationContext) {
		let usersListCollectionViewController = UsersListCollectionViewController()
		usersListCollectionViewController.usersListFetchType = .reputation
		context.show(usersListCollectionViewController)
	}

	// MARK: - Browse
	/// Routes a genre link to the genre or the list of genres.
	///
	/// - Parameters:
	///    - pathComponents: The path components of the link.
	///    - context: The navigation context to present on.
	func routeGenre(_ pathComponents: [String], context: NavigationContext) async {
		guard let idComponent = pathComponents.first else {
			context.show(GenresCollectionViewController())
			return
		}

		do {
			guard let genre = try await KService.detail(GenreIdentity(id: KurozoraItemID(idComponent))).response().data.first else { return }
			let homeCollectionViewController = HomeCollectionViewController()
			homeCollectionViewController.genre = genre
			context.show(homeCollectionViewController)
		} catch {
			print(error.localizedDescription)
		}
	}

	/// Routes a theme link to the theme or the list of themes.
	///
	/// - Parameters:
	///    - pathComponents: The path components of the link.
	///    - context: The navigation context to present on.
	func routeTheme(_ pathComponents: [String], context: NavigationContext) async {
		guard let idComponent = pathComponents.first else {
			context.show(ThemesCollectionViewController())
			return
		}

		do {
			guard let theme = try await KService.detail(ThemeIdentity(id: idComponent)).response().data.first else { return }
			let homeCollectionViewController = HomeCollectionViewController()
			homeCollectionViewController.theme = theme
			context.show(homeCollectionViewController)
		} catch {
			print(error.localizedDescription)
		}
	}

	/// Routes a Kotodama link to the hub or one of its pages.
	///
	/// - Parameters:
	///    - pathComponents: The path components of the link.
	///    - context: The navigation context to present on.
	func routeKotodama(_ pathComponents: [String], context: NavigationContext) async {
		switch pathComponents.first {
		case "leaderboards":
			context.show(KotodamaLeaderboardsTableViewController())
		case "me" where pathComponents.dropFirst().first == "stats":
			context.show(KotodamaStatsCollectionViewController())
		case "archive":
			guard await WorkflowController.shared.isProOrSubscribed(on: context.topViewController) else { return }
			context.show(KotodamaArchiveCollectionViewController())
		default:
			context.show(KotodamaHubCollectionViewController())
		}
	}

	/// Shows the seasonal browse page for the year and season in the link.
	///
	/// - Parameters:
	///    - kind: The kind of titles to browse.
	///    - pathComponents: The path components of the link.
	///    - context: The navigation context to present on.
	private func showSeasonalBrowse(of kind: BrowseSeasonType, pathComponents: [String], context: NavigationContext) {
		let year = pathComponents.dropFirst().first.flatMap { Int($0) }
		let season = pathComponents.dropFirst(2).first.flatMap { SeasonOfYear(pathComponent: $0) }
		self.showSeasonalBrowse(of: kind, year: year, season: season, context: context)
	}

	/// Shows the seasonal browse page.
	///
	/// - Parameters:
	///    - kind: The kind of titles to browse.
	///    - year: The year to show.
	///    - season: The season of the year to show.
	///    - context: The navigation context to present on.
	func showSeasonalBrowse(of kind: BrowseSeasonType, year: Int?, season: SeasonOfYear?, context: NavigationContext) {
		let seasonalCollectionViewController = SeasonalCollectionViewController()
		seasonalCollectionViewController.kind = kind

		if let year {
			seasonalCollectionViewController.year = year
		}

		if let season {
			seasonalCollectionViewController.season = season
		}

		context.show(seasonalCollectionViewController)
	}

	// MARK: - Lists
	/// Shows the cast list of a title.
	///
	/// - Parameters:
	///    - castKind: The kind of title the cast belongs to.
	///    - titleID: The ID of the title.
	///    - context: The navigation context to present on.
	private func showCastList(of castKind: CastKind, titleID: KurozoraItemID, context: NavigationContext) {
		let castListCollectionViewController = CastListCollectionViewController()
		castListCollectionViewController.castKind = castKind

		switch castKind {
		case .show:
			castListCollectionViewController.showIdentity = ShowIdentity(id: titleID)
		case .literature:
			castListCollectionViewController.literatureIdentity = LiteratureIdentity(id: titleID)
		case .game:
			castListCollectionViewController.gameIdentity = GameIdentity(id: titleID)
		case .episode:
			castListCollectionViewController.episodeIdentity = EpisodeIdentity(id: titleID)
		}

		context.show(castListCollectionViewController)
	}

	/// Shows the reviews of a model once it's fetched.
	///
	/// - Parameters:
	///    - context: The navigation context to present on.
	///    - listType: A closure that fetches the reviewed model.
	private func showReviews(context: NavigationContext, listType: () async throws -> ReviewsListType?) async {
		do {
			guard let reviewsListType = try await listType() else { return }
			let reviewsListCollectionViewController = ReviewsListCollectionViewController()
			reviewsListCollectionViewController.listType = reviewsListType
			context.show(reviewsListCollectionViewController)
		} catch {
			print(error.localizedDescription)
		}
	}
}
