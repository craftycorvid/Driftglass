//
//  ViewState.swift
//  TidalSwift
//
//  Created by Melvin Gundlach on 16.10.19.
//  Copyright © 2019 Melvin Gundlach. All rights reserved.
//

import SwiftUI
import TidalSwiftLib
import OSLog

private let logger = Logger(category: "ViewState")

nonisolated enum ViewType: String, Codable {
	case search = "Search"
	
	case home = "Home"
	case feed = "Feed"
	
	case favoriteArtists = "Favorite Artists"
	case favoriteAlbums = "Favorite Albums"
	case favoritePlaylists = "Favorite Playlists"
	case favoriteTracks = "Favorite Tracks"
	case favoriteVideos = "Favorite Videos"
	
	case offlineAlbums = "Offline Albums"
	case offlinePlaylists = "Offline Playlists"
	case offlineTracks = "Offline Tracks"
	case offlineVideos = "Offline Videos"
	
	case artist = "Artist"
	case album = "Album"
	case playlist = "Playlist"
	case playlistFolder = "Playlist Folder"
	case mix = "Mix"
	
	init(from decoder: Decoder) throws {
		let container = try decoder.singleValueContainer()
		let name = try container.decode(String.self)
		switch name {
		// Older versions had pages that others have replaced since
		case "My Mixes":
			self = .home
		case "New Releases":
			self = .feed
		default:
			guard let viewType = ViewType(rawValue: name) else {
				throw DecodingError.dataCorruptedError(in: container, debugDescription: "Unknown view type \(name)")
			}
			self = viewType
		}
	}
	
	/// The name shown for the page. The raw value is part of the saved history, so it has to stay the same.
	var title: String {
		switch self {
		case .favoriteArtists:
			"Artists"
		case .favoriteAlbums:
			"Albums"
		case .favoritePlaylists:
			"Playlists"
		case .favoriteTracks:
			"Tracks"
		case .favoriteVideos:
			"Videos"
		default:
			rawValue
		}
	}
	
	/// Whether it's a page of the Offline section
	var isOffline: Bool {
		switch self {
		case .offlineAlbums, .offlinePlaylists, .offlineTracks, .offlineVideos:
			true
		default:
			false
		}
	}
}

nonisolated struct TidalSwiftView: Codable, Equatable, Identifiable {
	var id: String { viewType.rawValue +
		String(describing: artist?.id) +
		String(describing: album?.id) +
		String(describing: playlist?.uuid) +
		String(describing: folder?.id) +
		String(describing: mix?.id)
	}
	
	var viewType: ViewType
	var artist: Artist?
	var album: Album?
	var playlist: Playlist?
	var folder: PlaylistFolder?
	var mix: MixesItem?
	
	var loadingState: LoadingState = .loading
	
	var searchResponse: SearchResponse?
	var artists: [Artist]?				// For an album, the related ones
	var albums: [Album]?				// For an album, its other versions
	var albumsEpsAndSingles: [Album]?	// Artist EPS & Singles
	var albumsLive: [Album]?			// Artist Live Albums
	var albumsCompilations: [Album]?	// Artist Compilations
	var albumsAppearances: [Album]?		// Artist Appearances
	var albumsMoreByArtist: [Album]?	// Album: More Albums by its Artist
	var albumsRelated: [Album]?			// Album: Related Albums
	var playlists: [Playlist]?
	var tracks: [Track]?
	var videos: [Video]?
	/// Of a playlist, in their order, while `tracks` has only its tracks
	var playlistItems: [PlaylistItem]?
	/// The favorite playlists with their folders. Nil if they couldn't be loaded, then `playlists` has them without folders.
	var folderItems: [PlaylistFolderItem]?
	
	static func == (lhs: TidalSwiftView, rhs: TidalSwiftView) -> Bool {
		// Artists with the same ID are equal, also if one lacks the picture because it's from a track
		lhs.viewType == rhs.viewType && lhs.artist == rhs.artist && lhs.artist?.picture == rhs.artist?.picture &&
			lhs.album == rhs.album && lhs.playlist == rhs.playlist &&
			lhs.folder == rhs.folder && lhs.folderItems == rhs.folderItems &&
			lhs.mix == rhs.mix && lhs.loadingState == rhs.loadingState &&
			lhs.searchResponse == rhs.searchResponse &&
			lhs.artists == rhs.artists && lhs.albums == rhs.albums &&
			lhs.albumsEpsAndSingles == rhs.albumsEpsAndSingles && lhs.albumsLive == rhs.albumsLive &&
			lhs.albumsCompilations == rhs.albumsCompilations && lhs.albumsAppearances == rhs.albumsAppearances &&
			lhs.albumsMoreByArtist == rhs.albumsMoreByArtist && lhs.albumsRelated == rhs.albumsRelated &&
			lhs.playlists == rhs.playlists && lhs.tracks == rhs.tracks &&
			lhs.videos == rhs.videos && lhs.playlistItems == rhs.playlistItems
	}
	
	fileprivate static func equateBase(_ lhs: TidalSwiftView, _ rhs: TidalSwiftView) -> Bool {
		lhs.viewType == rhs.viewType && lhs.artist == rhs.artist &&
			lhs.album == rhs.album && lhs.playlist == rhs.playlist &&
			lhs.folder?.id == rhs.folder?.id && lhs.mix == rhs.mix
	}
	
	/// Only what's needed to open the view again. Its content can be large, and refreshing the view loads it from the cache anyway.
	var withoutContent: TidalSwiftView {
		TidalSwiftView(viewType: viewType, artist: artist, album: album, playlist: playlist, folder: folder, mix: mix)
	}
	
	func isBase() -> Bool {
		viewType == .home || viewType == .feed ||
			viewType == .favoriteArtists || viewType == .favoriteAlbums ||
			viewType == .favoritePlaylists || viewType == .favoriteTracks ||
			viewType == .favoriteVideos || viewType == .offlineAlbums ||
			viewType == .offlinePlaylists || viewType == .offlineTracks ||
			viewType == .offlineVideos
	}
}

@Observable
final class ViewState {
	let session: Session
	let offline: Offline
	/// Plays videos opened by a link
	@ObservationIgnored let player: Player
	@ObservationIgnored var cache: ViewCache { didSet { cacheHasUnsavedChanges = true } }
	
	@ObservationIgnored var searchTerm: String = ""
	/// Kept here, so going back to the results shows the same category
	var searchCategory: SearchCategory = .topResults
	/// EPs and singles
	var feedIncludesEps = true { didSet { hasUnsavedChanges = true } }
	var homeFeed: HomeFeed = .forYou
	/// Kept here instead of in the view, so it isn't saved with the history
	var homeContents: [HomeFeed: HomeContent] = [:]
	var stack: [TidalSwiftView] = [] {
		didSet {
			hasUnsavedChanges = true
			if pages.count > stack.count {
				pages.removeLast(pages.count - stack.count)
			}
			while pages.count < stack.count {
				pages.append(PageState())
			}
		}
	}
	/// How the pages on the stack look, in the same order. A page has the same one for as long as it's on the stack.
	@ObservationIgnored private(set) var pages: [PageState] = []
	var history: [TidalSwiftView] = []
	/// The details shown in front of the page
	var infoSheet: InfoSheet?
	@ObservationIgnored var maxHistoryItems: Int = 100
	
	@ObservationIgnored var refreshTask: Task<Void, Never>?
	@ObservationIgnored var lastSearchTerm: String = ""
	
	@ObservationIgnored var hasUnsavedChanges = false
	@ObservationIgnored var cacheHasUnsavedChanges = false
	
	#if canImport(AppKit)
	/// The main window showing this view state, so other windows can bring it forward
	@ObservationIgnored weak var window: NSWindow?
	#endif
	
	init(session: Session, offline: Offline, player: Player, cache: ViewCache) {
		self.session = session
		self.offline = offline
		self.player = player
		self.cache = cache
	}
	
	func push(view: TidalSwiftView) {
		refreshTask?.cancel()
		stack.append(view)
		if view.viewType != .search {
			addToHistory(view)
		}
		refreshCurrentView()
	}
	
	/// Does nothing if the artist is shown already
	func push(artist: Artist) {
		guard stack.last?.viewType != .artist || stack.last?.artist?.id != artist.id else { return }
		let view = TidalSwiftView(viewType: .artist, artist: artist)
		push(view: view)
	}
	
	/// Does nothing if the album is shown already
	func push(album: Album) {
		guard stack.last?.viewType != .album || stack.last?.album?.id != album.id else { return }
		let view = TidalSwiftView(viewType: .album, album: album)
		push(view: view)
	}
	
	func push(playlist: Playlist) {
		let view = TidalSwiftView(viewType: .playlist, playlist: playlist)
		push(view: view)
	}
	
	func push(mix: MixesItem) {
		let view = TidalSwiftView(viewType: .mix, mix: mix)
		push(view: view)
	}
	
	/// Goes back to a folder of the favorite playlists, or to the root for nil, if it's on the stack, and opens it otherwise
	func show(folder: PlaylistFolder?) {
		let index = stack.lastIndex { view in
			if let folder {
				view.viewType == .playlistFolder && view.folder?.id == folder.id
			} else {
				view.viewType == .favoritePlaylists
			}
		}
		if let index {
			refreshTask?.cancel()
			stack.removeLast(stack.count - 1 - index)
			refreshCurrentView()
		} else if let folder {
			push(view: TidalSwiftView(viewType: .playlistFolder, folder: folder))
		} else {
			push(view: TidalSwiftView(viewType: .favoritePlaylists))
		}
	}
	
	/// Opens the details in the main window, also for other windows like the playback history
	func show(_ infoSheet: InfoSheet) {
		self.infoSheet = infoSheet
		#if canImport(AppKit)
		window?.makeKeyAndOrderFront(nil)
		#endif
	}
	
	func pop() {
		stack.removeLast()
		refreshCurrentView()
	}
	
	func clearStack() {
		stack.removeAll()
	}
	
	func addToHistory(_ view: TidalSwiftView) {
		// Ensure View only exists once in History
		history.removeAll(where: { TidalSwiftView.equateBase($0, view) })
		
		history.append(view)
		
		// Enforce Maximum
		if history.count > maxHistoryItems {
			history.removeFirst(history.count - maxHistoryItems)
		}
//		print("History count: \(history.count). Max items: \(maxHistoryItems)")
	}
	
	func clearHistory() {
		logger.debug("Clear History")
		history.removeAll()
		cache = ViewCache()
		homeContents = [:]
	}
	
	func clearEverything() {
		searchTerm = ""
		infoSheet = nil
		clearStack()
		clearHistory()
	}
}
