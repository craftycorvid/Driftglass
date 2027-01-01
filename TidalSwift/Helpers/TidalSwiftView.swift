//
//  TidalSwiftView.swift
//  TidalSwift
//
//  Created by Melvin Gundlach on 16.10.19.
//  Copyright © 2019 Melvin Gundlach. All rights reserved.
//

import Foundation
import TidalSwiftLib

nonisolated enum LoadingState: Int, Codable {
	case loading
	case successful
	case error
}

nonisolated enum ViewType: String, Codable {
	case search = "Search"
	
	case home = "Home"
	case feed = "Feed"
	/// The list of the pages below, which only exists with a tab bar
	case library = "Library"
	/// Only without a settings window
	case settings = "Settings"
	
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
	
	static func equateBase(_ lhs: TidalSwiftView, _ rhs: TidalSwiftView) -> Bool {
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

extension [TidalSwiftView] {
	/// Adds a view to the history, which has each view only once and the latest last
	mutating func addToHistory(_ view: TidalSwiftView, maxItems: Int) {
		removeAll { TidalSwiftView.equateBase($0, view) }
		append(view)
		if count > maxItems {
			removeFirst(count - maxItems)
		}
	}
}
