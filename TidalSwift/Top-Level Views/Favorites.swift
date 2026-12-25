//
//  Favorites.swift
//  TidalSwift
//
//  Created by Melvin Gundlach on 21.08.19.
//  Copyright © 2019 Melvin Gundlach. All rights reserved.
//

import SwiftUI
import TidalSwiftLib
import OSLog

private let logger = Logger(category: "Favorites")

/// Like "1 Album" or "2 Albums"
func countText(_ count: Int, _ noun: String) -> String {
	"\(count) \(noun)\(count == 1 ? "" : "s")"
}

/// The favorite playlists at the root or in a folder
struct FavoritePlaylists: View {
	let session: Session
	let player: Player
	
	@Environment(ViewState.self) private var viewState
	@Environment(SortingState.self) private var sortingState
	@Environment(PlaylistEditingValues.self) private var playlistEditingValues
	
	/// Nil at the root
	private var folder: PlaylistFolder? {
		viewState.stack.last?.viewType == .playlistFolder ? viewState.stack.last?.folder : nil
	}
	
	/// Nil if the folders couldn't be loaded
	private var folderItems: [PlaylistFolderItem]? {
		viewState.stack.last?.folderItems
	}
	
	/// In a folder always, at the root if chosen
	private var showsFolders: Bool {
		folderItems != nil && (folder != nil || sortingState.favoritePlaylistShowsFolders)
	}
	
	/// The folders and playlists shown, nil until they're loaded
	private var content: (folders: [PlaylistFolder], playlists: [Playlist])? {
		if let folderItems, showsFolders {
			(folderItems.folders(in: folder?.id), folderItems.playlists(in: folder?.id))
		} else if let playlists = viewState.stack.last?.playlists {
			([], playlists)
		} else {
			nil
		}
	}
	
	var body: some View {
		ScrollView {
			VStack(alignment: .leading, spacing: 16) {
				if let folder {
					path(to: folder)
				}
				if let content {
					PlaylistGrid(folders: content.folders, playlists: sorted(content.playlists), session: session, player: player)
				}
			}
			.frame(maxWidth: .infinity, alignment: .leading)
			.padding(PAGEPADDING)
		}
		.pageTitle(folder?.name ?? "Favorite Playlists", subtitle: content.map { subtitle(folders: $0.folders.count, playlists: $0.playlists.count) } ?? "")
		.toolbar {
			toolbar
		}
	}
	
	/// The folder's path, whose levels go back to them
	private func path(to folder: PlaylistFolder) -> some View {
		HStack(spacing: 6) {
			Button("Favorite Playlists") {
				viewState.show(folder: nil)
			}
			ForEach(folderItems?.path(to: folder.id).dropLast() ?? []) { parent in
				Text("›")
				Button(parent.name) {
					viewState.show(folder: parent)
				}
			}
			Text("›")
			Text(folder.name)
				.foregroundStyle(Color.primary)
		}
		.buttonStyle(.plain)
		.font(.title3)
		.foregroundStyle(.secondaryText)
		.lineLimit(1)
	}
	
	@ToolbarContentBuilder private var toolbar: some ToolbarContent {
		@Bindable var sortingState = sortingState
		
		if folder == nil && folderItems != nil {
			ToolbarItem {
				Picker("Show", selection: $sortingState.favoritePlaylistShowsFolders) {
					Text("Folders").tag(true)
					Text("All").tag(false)
				}
				.pickerStyle(.segmented)
			}
		}
		ToolbarItem {
			SortMenu(sorting: $sortingState.favoritePlaylistSorting, reversed: $sortingState.favoritePlaylistReversed, options: [
				.init("Added", .dateAdded),
				.init("Title", .title),
				.init("Last Updated", .lastUpdated),
				.init("Created", .created),
				.init("Type", .type),
			])
		}
		ToolbarItem {
			Menu("New", systemImage: "plus") {
				Button("New Playlist …") {
					playlistEditingValues.folderSheet = .newPlaylist(folderId: showsFolders ? folder?.id : nil)
				}
				if folderItems != nil {
					Button("New Folder …") {
						playlistEditingValues.folderSheet = .newFolder(parentId: showsFolders ? folder?.id : nil, moving: nil)
					}
				}
			}
			.help("New Playlist or Folder")
		}
	}
	
	private func subtitle(folders: Int, playlists: Int) -> String {
		guard folders > 0 else {
			return countText(playlists, "Playlist")
		}
		return "\(countText(folders, "Folder")), \(countText(playlists, "Playlist"))"
	}
	
	private func sorted(_ playlists: [Playlist]) -> [Playlist] {
		playlists.sortedPlaylists(by: sortingState.favoritePlaylistSorting).reversed(sortingState.favoritePlaylistReversed)
	}
}

struct FavoriteAlbums: View {
	let session: Session
	let player: Player
	
	@Environment(ViewState.self) private var viewState
	@Environment(SortingState.self) private var sortingState
	
	var body: some View {
		@Bindable var sortingState = sortingState
		
		ScrollView {
			if let albums = viewState.stack.last?.albums {
				AlbumGrid(albums: albums.sortedAlbums(by: sortingState.favoriteAlbumSorting).reversed(sortingState.favoriteAlbumReversed), showArtists: true, session: session, player: player)
				.padding(PAGEPADDING)
			}
		}
		.pageTitle("Favorite Albums", subtitle: viewState.stack.last?.albums.map { countText($0.count, "Album") } ?? "")
		.toolbar {
			ToolbarItem {
				SortMenu(sorting: $sortingState.favoriteAlbumSorting, reversed: $sortingState.favoriteAlbumReversed, options: [
					.init("Added", .dateAdded),
					.init("Title", .title),
					.init("Artists", .artists),
					.init("Release Date", .releaseDate),
					.init("Duration", .duration),
					.init("Popularity", .popularity),
				])
			}
		}
	}
}

struct FavoriteTracks: View {
	let session: Session
	let player: Player
	
	@Environment(ViewState.self) private var viewState
	@Environment(SortingState.self) private var sortingState
	@Environment(Offline.self) private var offline
	
	@AppStorage("SaveFavoritesOffline") private var saveFavoritesOffline = false
	
	var body: some View {
		@Bindable var sortingState = sortingState
		
		ScrollView {
			if let tracks = viewState.stack.last?.tracks {
				TrackList(tracks: tracks.sortedTracks(by: sortingState.favoriteTrackSorting).reversed(sortingState.favoriteTrackReversed),
						  showCover: true, showAlbumTrackNumber: false,
						  showArtist: true, showAlbum: true, playlist: nil,
						  session: session, player: player)
				.padding(.vertical, PAGEPADDING)
			}
		}
		.pageTitle("Favorite Tracks", subtitle: viewState.stack.last?.tracks.map { countText($0.count, "Track") } ?? "")
		.toolbar {
			ToolbarItem {
				Button("Available Offline", systemImage: saveFavoritesOffline ? "arrow.down.circle.fill" : "arrow.down.circle") {
					logger.debug("\(saveFavoritesOffline ? "Remove from Offline" : "Add to Offline")")
					saveFavoritesOffline.toggle()
					offline.asyncSyncFavoriteTracks()
					viewState.refreshCurrentView()
				}
				.accessibilityAddTraits(saveFavoritesOffline ? .isSelected : [])
				.help("Available Offline")
			}
			ToolbarItem {
				SortMenu(sorting: $sortingState.favoriteTrackSorting, reversed: $sortingState.favoriteTrackReversed, options: [
					.init("Added", .dateAdded),
					.init("Title", .title),
					.init("Artists", .artists),
					.init("Album", .album),
					.init("Release Date", .albumReleaseDate),
					.init("Popularity", .popularity),
				])
			}
		}
	}
}

struct FavoriteVideos: View {
	let session: Session
	let player: Player
	
	@Environment(ViewState.self) private var viewState
	@Environment(SortingState.self) private var sortingState
	
	var body: some View {
		@Bindable var sortingState = sortingState
		
		ScrollView {
			if let videos = viewState.stack.last?.videos {
				VideoGrid(videos: videos.sortedVideos(by: sortingState.favoriteVideoSorting).reversed(sortingState.favoriteVideoReversed),
						  showArtists: true, session: session, player: player)
				.padding(PAGEPADDING)
			}
		}
		.pageTitle("Favorite Videos", subtitle: viewState.stack.last?.videos.map { countText($0.count, "Video") } ?? "")
		.toolbar {
			ToolbarItem {
				SortMenu(sorting: $sortingState.favoriteVideoSorting, reversed: $sortingState.favoriteVideoReversed, options: [
					.init("Added", .dateAdded),
					.init("Title", .title),
					.init("Artists", .artists),
					.init("Release Date", .releaseDate),
					.init("Duration", .duration),
					.init("Popularity", .popularity),
				])
			}
		}
	}
}

struct FavoriteArtists: View {
	let session: Session
	let player: Player
	
	@Environment(ViewState.self) private var viewState
	@Environment(SortingState.self) private var sortingState
	
	var body: some View {
		@Bindable var sortingState = sortingState
		
		ScrollView {
			if let artists = viewState.stack.last?.artists {
				ArtistGrid(artists: artists.sortedArtists(by: sortingState.favoriteArtistSorting).reversed(sortingState.favoriteArtistReversed), session: session, player: player)
				.padding(PAGEPADDING)
			}
		}
		.pageTitle("Favorite Artists", subtitle: viewState.stack.last?.artists.map { countText($0.count, "Artist") } ?? "")
		.toolbar {
			ToolbarItem {
				SortMenu(sorting: $sortingState.favoriteArtistSorting, reversed: $sortingState.favoriteArtistReversed, options: [
					.init("Added", .dateAdded),
					.init("Name", .name),
					.init("Popularity", .popularity),
				])
			}
		}
	}
}
