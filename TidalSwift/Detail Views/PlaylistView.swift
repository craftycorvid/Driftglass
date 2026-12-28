//
//  PlaylistView.swift
//  SwiftUI Player
//
//  Created by Melvin Gundlach on 02.08.19.
//  Copyright © 2019 Melvin Gundlach. All rights reserved.
//

import SwiftUI
import TidalSwiftLib
import OSLog

private let logger = Logger(category: "PlaylistView")

struct PlaylistView: View {
	let session: Session
	let player: Player
	
	@Environment(ViewState.self) private var viewState
	@Environment(Offline.self) private var offline
	@Environment(FavoritesState.self) private var favoritesState
	@State private var isOffline: Bool = false
	
	private var isUserPlaylist: Bool {
		viewState.stack.last?.playlist?.creator.id == session.userId
	}
	
	var body: some View {
		PageScrollView {
			if let items = viewState.stack.last?.playlistItems,
			   let playlist = viewState.stack.last?.playlist {
				VStack(alignment: .leading, spacing: 0) {
					header(playlist)
					TrackList(items: items, showCover: true, showAlbumTrackNumber: false,
							  showArtist: true, showAlbum: true, playlist: isUserPlaylist ? playlist : nil, source: .playlist(playlist.uuid),
							  session: session, player: player)
				}
				.padding(.bottom, PAGEPADDING)
			}
		}
		.pageTitle(viewState.stack.last?.playlist?.title ?? "Playlist")
		.task(id: viewState.stack.last?.playlist?.uuid) {
			guard let playlist = viewState.stack.last?.playlist else { return }
			isOffline = offline.isPlaylistOffline(playlist: playlist)
		}
	}
	
	private func header(_ playlist: Playlist) -> some View {
		DetailHeader(title: playlist.title) {
			CoverButton(
				url: playlist.imageUrl(session: session, resolution: 320),
				largeUrl: playlist.imageUrl(session: session, resolution: 750),
				title: playlist.title
			)
		} info: {
			if let creator = playlist.creator.name, !creator.isEmpty {
				Text(creator)
					.font(.title3)
			}
			if let description = playlist.description, !description.isEmpty {
				Text(description)
					.lineLimit(3)
					.help(description)
			}
			Text(contents(of: playlist))
				.foregroundStyle(.secondaryText)
			Text("Created: \(DateFormatter.dateOnly.string(from: playlist.created)) · Last updated: \(DateFormatter.dateOnly.string(from: playlist.lastUpdated))")
				.foregroundStyle(.secondaryText)
		} actions: {
			FavoriteButton(isFavorite: favoritesState.contains(playlist: playlist)) {
				await favoritesState.addPlaylist(playlistId: playlist.uuid)
			} remove: {
				await favoritesState.removePlaylist(playlistId: playlist.uuid)
			}
			OfflineButton(isOffline: isOffline) {
				toggleOffline(playlist)
			}
			ShareLink(item: playlist.url.tidalShareUrl, preview: SharePreview(playlist.title))
				.help("Share")
		}
	}
	
	/// Like "10 Tracks · 1 Video · 45:00"
	private func contents(of playlist: Playlist) -> String {
		var parts = [countText(playlist.numberOfTracks, "Track")]
		if playlist.numberOfVideos > 0 {
			parts.append(countText(playlist.numberOfVideos, "Video"))
		}
		parts.append(secondsToHoursMinutesSecondsString(seconds: playlist.duration))
		return parts.joined(separator: " · ")
	}
	
	private func toggleOffline(_ playlist: Playlist) {
		Task {
			if isOffline {
				logger.debug("Remove from Offline")
				await offline.remove(playlist: playlist)
				isOffline = false
			} else {
				logger.debug("Add to Offline")
				await offline.add(playlist: playlist)
				isOffline = true
			}
			viewState.refreshCurrentView()
		}
	}
}
