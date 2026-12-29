//
//  OfflineOverviews.swift
//  TidalSwift
//
//  Created by Melvin Gundlach on 07.01.20.
//  Copyright © 2020 Melvin Gundlach. All rights reserved.
//

import SwiftUI
import TidalSwiftLib

struct OfflinePlaylistsView: View {
	let session: Session
	let player: Player
	
	@Environment(ViewState.self) private var viewState
	@Environment(SortingState.self) private var sortingState
	@Environment(Offline.self) private var offline
	
	var body: some View {
		@Bindable var sortingState = sortingState
		
		PageScrollView {
			if let playlists = viewState.stack.last?.playlists {
				PlaylistGrid(playlists: playlists.sortedPlaylists(by: sortingState.offlinePlaylistSorting).reversed(sortingState.offlinePlaylistReversed), session: session, player: player)
				.padding(PAGEPADDING)
			}
		}
		.pageTitle("Offline Playlists", subtitle: viewState.stack.last?.playlists.map { countText($0.count, "Playlist") } ?? "")
		.toolbar {
			ToolbarItem {
				SortMenu(sorting: $sortingState.offlinePlaylistSorting, reversed: $sortingState.offlinePlaylistReversed, options: [
					.init("Title", .title),
					.init("Last Updated", .lastUpdated),
					.init("Created", .created),
					.init("Type", .type),
				])
			}
		}
		.onChange(of: offline.allOfflinePlaylists()) {
			viewState.refreshCurrentView()
		}
	}
}

struct OfflineAlbumsView: View {
	let session: Session
	let player: Player
	
	@Environment(ViewState.self) private var viewState
	@Environment(SortingState.self) private var sortingState
	@Environment(Offline.self) private var offline
	
	var body: some View {
		@Bindable var sortingState = sortingState
		
		PageScrollView {
			if let albums = viewState.stack.last?.albums {
				AlbumGrid(albums: albums.sortedAlbums(by: sortingState.offlineAlbumSorting).reversed(sortingState.offlineAlbumReversed), showArtists: true, session: session, player: player)
				.padding(PAGEPADDING)
			}
		}
		.pageTitle("Offline Albums", subtitle: viewState.stack.last?.albums.map { countText($0.count, "Album") } ?? "")
		.toolbar {
			ToolbarItem {
				SortMenu(sorting: $sortingState.offlineAlbumSorting, reversed: $sortingState.offlineAlbumReversed, options: [
					.init("Title", .title),
					.init("Artists", .artists),
					.init("Release Date", .releaseDate),
					.init("Duration", .duration),
					.init("Popularity", .popularity),
				])
			}
		}
		.onChange(of: offline.allOfflineAlbums()) {
			viewState.refreshCurrentView()
		}
	}
}

struct OfflineTracksView: View {
	let session: Session
	let player: Player
	
	@Environment(ViewState.self) private var viewState
	@Environment(SortingState.self) private var sortingState
	@Environment(Offline.self) private var offline
	
	var body: some View {
		@Bindable var sortingState = sortingState
		
		PageScrollView {
			if let tracks = viewState.stack.last?.tracks {
				TrackList(tracks: tracks.sortedTracks(by: sortingState.offlineTrackSorting).reversed(sortingState.offlineTrackReversed),
						  showCover: true, showAlbumTrackNumber: false,
						  showArtist: true, showAlbum: true, playlist: nil,
						  session: session, player: player)
				.padding(.vertical, PAGEPADDING)
			}
		}
		.pageTitle("Offline Tracks", subtitle: viewState.stack.last?.tracks.map { countText($0.count, "Track") } ?? "")
		.toolbar {
			ToolbarItem {
				SortMenu(sorting: $sortingState.offlineTrackSorting, reversed: $sortingState.offlineTrackReversed, options: [
					.init("Title", .title),
					.init("Artists", .artists),
					.init("Album", .album),
					.init("Release Date", .albumReleaseDate),
					.init("Popularity", .popularity),
				])
			}
		}
		.onChange(of: offline.allOfflineTracks()) {
			viewState.refreshCurrentView()
		}
	}
}

struct OfflineVideosView: View {
	let session: Session
	let player: Player
	
	@Environment(ViewState.self) private var viewState
	@Environment(SortingState.self) private var sortingState
	@Environment(Offline.self) private var offline
	
	var body: some View {
		@Bindable var sortingState = sortingState
		
		PageScrollView {
			if let videos = viewState.stack.last?.videos {
				VideoGrid(videos: videos.sortedVideos(by: sortingState.offlineVideoSorting).reversed(sortingState.offlineVideoReversed),
						  showArtists: true, session: session, player: player)
				.padding(PAGEPADDING)
			}
		}
		.pageTitle("Offline Videos", subtitle: viewState.stack.last?.videos.map { countText($0.count, "Video") } ?? "")
		.toolbar {
			ToolbarItem {
				SortMenu(sorting: $sortingState.offlineVideoSorting, reversed: $sortingState.offlineVideoReversed, options: [
					.init("Added", .dateAdded),
					.init("Title", .title),
					.init("Artists", .artists),
					.init("Release Date", .releaseDate),
					.init("Duration", .duration),
					.init("Popularity", .popularity),
				])
			}
		}
		.onChange(of: offline.allOfflineVideos()) {
			viewState.refreshCurrentView()
		}
	}
}
