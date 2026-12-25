//
//  AlbumView.swift
//  SwiftUI Player
//
//  Created by Melvin Gundlach on 02.08.19.
//  Copyright © 2019 Melvin Gundlach. All rights reserved.
//

import SwiftUI
import TidalSwiftLib
import OSLog

private let logger = Logger(category: "AlbumView")

struct AlbumView: View {
	let session: Session
	let player: Player
	
	@Environment(ViewState.self) private var viewState
	@Environment(Offline.self) private var offline
	@Environment(FavoritesState.self) private var favoritesState
	
	@State private var cloudPressed: Bool = false
	@State private var isOffline: Bool = false
	
	var body: some View {
		ScrollView {
			if let album = viewState.stack.last?.album,
			   let tracks = viewState.stack.last?.tracks {
				VStack(alignment: .leading, spacing: 0) {
					header(album)
					TrackList(tracks: tracks, showCover: false, showAlbumTrackNumber: true,
							  showArtist: true, showAlbum: false, playlist: nil, session: session, player: player)
				}
				.padding(.bottom, PAGEPADDING)
			}
		}
		.pageTitle(viewState.stack.last?.album?.title ?? "Album")
		.task(id: viewState.stack.last?.album?.id) {
			guard let album = viewState.stack.last?.album else { return }
			isOffline = offline.isAlbumOffline(album: album)
		}
	}
	
	private func header(_ album: Album) -> some View {
		DetailHeader(title: album.title) {
			CoverButton(
				url: album.getCoverUrl(session: session, resolution: 640),
				largeUrl: album.getCoverUrl(session: session, resolution: 1280),
				title: album.title
			)
		} info: {
			ArtistLinks(artists: album.artists ?? album.artist.map { [$0] } ?? [])
				.font(.title3)
			HStack(spacing: 6) {
				Text(details(of: album))
					.foregroundStyle(.secondaryText)
				// The badge replaces the symbols for Hi-Res and Dolby Atmos
				Group {
					if album.explicit ?? false {
						Image(systemName: "e.square")
					}
					if album.audioModes?.contains(.sony360RealityAudio) ?? false {
						Image(systemName: "headphones")
					}
				}
				.secondaryIconColor()
				if !album.maxQualityString.isEmpty {
					QualityBadge(quality: album.maxQualityString, isSmall: true)
						.fixedSize()
						.help("Maximum available quality: \(album.maxQualityString)")
				}
			}
		} actions: {
			FavoriteButton(isFavorite: favoritesState.contains(album: album)) {
				await favoritesState.addAlbum(albumId: album.id)
			} remove: {
				await favoritesState.removeAlbum(albumId: album.id)
			}
			OfflineButton(isOffline: isOffline, isWorking: cloudPressed && !isOffline) {
				toggleOffline(album)
			}
			#if canImport(AppKit)
			Button("Credits", systemImage: "c.circle") {
				let controller = ResizableWindowControllerFactory.create(rootView:
					CreditsView(session: session, album: album)
						.environment(viewState)
				)
				controller.window?.title = "Credits – \(album.title)"
				controller.showWindow(nil)
			}
			.help("Credits")
			#endif
			if let url = album.url {
				ShareLink(item: url.tidalShareUrl, preview: SharePreview(album.title))
					.help("Share")
			}
		}
	}
	
	/// Like "1 January 2020 · 10 Tracks · 45:00"
	private func details(of album: Album) -> String {
		[
			album.releaseDate.map(DateFormatter.dateOnly.string(from:)),
			album.numberOfTracks.map { countText($0, "Track") },
			album.duration.map(secondsToHoursMinutesSecondsString(seconds:)),
		]
			.compactMap { $0 }
			.joined(separator: " · ")
	}
	
	private func toggleOffline(_ album: Album) {
		Task {
			if isOffline {
				logger.debug("Remove from Offline")
				await offline.remove(album: album)
				cloudPressed = false
				isOffline = false
			} else {
				logger.debug("Add to Offline")
				cloudPressed = true
				await offline.add(album: album)
				isOffline = true
			}
			viewState.refreshCurrentView()
		}
	}
}
