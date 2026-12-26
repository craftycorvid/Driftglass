//
//  ShortcutGrid.swift
//  TidalSwift
//
//  Copyright © 2026 Melvin Gundlach. All rights reserved.
//

import SwiftUI
import TidalSwiftLib

/// The six items at the top of Tidal's home page, as small tiles
struct ShortcutGrid: View {
	let items: [PageItem]
	let session: Session
	let player: Player
	
	private let spacing: CGFloat = 8
	
	var body: some View {
		ViewThatFits(in: .horizontal) {
			grid(columnCount: 3)
				.frame(minWidth: 620, idealWidth: 620, maxWidth: .infinity)
			grid(columnCount: 2)
		}
		.padding(.horizontal, PAGEPADDING)
	}
	
	private func grid(columnCount: Int) -> some View {
		LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: spacing), count: columnCount), spacing: spacing) {
			ForEach(items) { item in
				ShortcutCard(item: item, session: session, player: player)
			}
		}
	}
}

private struct ShortcutCard: View {
	let item: PageItem
	let session: Session
	let player: Player
	
	@Environment(ViewState.self) private var viewState
	@Environment(ArtistPhotos.self) private var artistPhotos
	@State private var isHovered = false
	
	private let coverSize: CGFloat = 40
	private let shape = RoundedRectangle(cornerRadius: 10)
	
	var body: some View {
		HStack(spacing: 10) {
			cover
			VStack(alignment: .leading, spacing: 2) {
				Text(title)
					.fontWeight(.medium)
				if let subtitle {
					Text(subtitle)
						.font(.callout)
						.foregroundStyle(.secondaryText)
				}
			}
			.lineLimit(1)
			Spacer(minLength: 0)
		}
		.padding(6)
		.background(.primary.opacity(isHovered ? 0.12 : 0.07), in: shape)
		.contentShape(shape)
		.onHover { hovering in
			isHovered = hovering
		}
		.task(id: item.id) {
			if let artist = item.artist {
				await artistPhotos.load(for: artist)
			}
		}
		.help([title, subtitle].compactMap(\.self).joined(separator: " – "))
		.onTapGesture(count: 2, perform: play)
		.onTapGesture(count: 1, perform: open)
		.accessibilityElement(children: .combine)
		.accessibilityAddTraits(.isButton)
		.accessibilityAction(.default, open)
		.accessibilityAction(named: "Play", play)
		.contextMenu {
			menu
		}
	}
	
	private var cover: some View {
		let cornerRadius = item.artist == nil ? SMALLCORNERRADIUS : coverSize / 2
		return CoverThumbnail(url: coverUrl, size: coverSize, cornerRadius: cornerRadius)
			.overlay {
				if isHovered && isPlayable {
					Button(action: play) {
						Image(systemName: "play.fill")
							.foregroundStyle(.white)
							.frame(width: coverSize, height: coverSize)
							.background(.black.opacity(0.5), in: .rect(cornerRadius: cornerRadius))
							.contentShape(.rect)
					}
					.buttonStyle(.plain)
					.help("Play")
					.accessibilityHidden(true)
				}
			}
	}
	
	@ViewBuilder
	private var menu: some View {
		switch item {
		case let .album(album):
			AlbumContextMenu(album: album, session: session, player: player)
		case let .artist(artist):
			ArtistContextMenu(artist: artist, session: session, player: player)
		case let .mix(mix):
			MixContextMenu(mix: mix, session: session, player: player)
		case let .playlist(playlist):
			PlaylistContextMenu(playlist: playlist, session: session, player: player)
		case let .track(track):
			TrackContextMenu(track: track, session: session, player: player)
		case let .video(video):
			VideoContextMenu(video: video, session: session, player: player)
		}
	}
	
	private var title: String {
		switch item {
		case let .album(album): album.title
		case let .artist(artist): artist.name
		case let .mix(mix): mix.title
		case let .playlist(playlist): playlist.title
		case let .track(track): track.title
		case let .video(video): video.title
		}
	}
	
	private var subtitle: String? {
		switch item {
		case let .album(album): album.artists?.formArtistString() ?? album.artist?.name
		case let .mix(mix): mix.subTitle
		case let .track(track): track.artists.formArtistString()
		case let .video(video): video.artists.formArtistString()
		case .artist, .playlist: nil
		}
	}
	
	private var coverUrl: URL? {
		let resolution = 160
		return switch item {
		case let .album(album): album.getCoverUrl(session: session, resolution: resolution)
		case let .artist(artist): artistPhotos.url(for: artist, resolution: resolution)
		case let .mix(mix): mix.imageUrl(resolution: resolution)
		case let .playlist(playlist): playlist.imageUrl(session: session, resolution: resolution)
		case let .track(track): track.getCoverUrl(session: session, resolution: resolution)
		case let .video(video): video.imageUrl(session: session, resolution: resolution)
		}
	}
	
	private var isPlayable: Bool {
		switch item {
		case let .album(album): album.streamReady ?? false
		case let .track(track): track.isPlayable
		case .artist, .mix, .playlist: true
		case .video:
			#if canImport(AppKit)
			true
			#else
			// Videos only play in a window of their own
			false
			#endif
		}
	}
	
	private func open() {
		switch item {
		case let .album(album): viewState.push(album: album)
		case let .artist(artist): viewState.push(artist: artist)
		case let .mix(mix): viewState.push(mix: mix)
		case let .playlist(playlist): viewState.push(playlist: playlist)
		case let .track(track): viewState.push(album: track.album)
		case .video: play()
		}
	}
	
	private func play() {
		guard isPlayable else { return }
		switch item {
		case let .album(album):
			player.add(album: album, .now)
		case let .artist(artist):
			player.add(artist: artist, .now)
		case let .mix(mix):
			Task {
				if let tracks = await session.mixPlaylistTracks(mixId: mix.id) {
					player.add(tracks: tracks, .now, source: .mix(mix.id))
				}
			}
		case let .playlist(playlist):
			player.add(playlist: playlist, .now)
		case let .track(track):
			player.add(track: track, .now)
		case let .video(video):
			#if canImport(AppKit)
			Task {
				await player.play(video: video)
			}
			#else
			break
			#endif
		}
	}
}
