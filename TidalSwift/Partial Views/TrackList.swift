//
//  TrackList.swift
//  SwiftUI Player
//
//  Created by Melvin Gundlach on 02.08.19.
//  Copyright © 2019 Melvin Gundlach. All rights reserved.
//

import SwiftUI
import TidalSwiftLib
import OSLog

private let logger = Logger(category: "TrackList")

/// Tracks, or the tracks and videos of a playlist. Videos open in a window of their own and aren't added to the queue.
struct TrackList: View {
	let items: [PlaylistItem]
	/// The tracks of the items, which are played
	private let tracks: [Track]
	let showCover: Bool
	let showAlbumTrackNumber: Bool
	let showArtist: Bool
	let showAlbum: Bool
	let playlist: Playlist? // Has to be nil if not displaying User Playlist
	let session: Session
	let player: Player
	
	init(tracks: [Track], showCover: Bool, showAlbumTrackNumber: Bool, showArtist: Bool, showAlbum: Bool, playlist: Playlist?, session: Session, player: Player) {
		self.init(
			items: tracks.map(PlaylistItem.track), showCover: showCover, showAlbumTrackNumber: showAlbumTrackNumber,
			showArtist: showArtist, showAlbum: showAlbum, playlist: playlist, session: session, player: player
		)
	}
	
	init(items: [PlaylistItem], showCover: Bool, showAlbumTrackNumber: Bool, showArtist: Bool, showAlbum: Bool, playlist: Playlist?, session: Session, player: Player) {
		self.items = items
		self.tracks = items.compactMap(\.track)
		self.showCover = showCover
		self.showAlbumTrackNumber = showAlbumTrackNumber
		self.showArtist = showArtist
		self.showAlbum = showAlbum
		self.playlist = playlist
		self.session = session
		self.player = player
	}
	
	var body: some View {
		LazyVStack(spacing: 0) {
			ForEach(Array(items.enumerated()), id: \.offset) { index, item in
				switch item {
				case .track(let track):
					TrackRow(track: track, showCover: showCover, showArtist: showArtist, showAlbum: showAlbum, trackNumber: showAlbumTrackNumber ? nil : index, session: session) {
						TrackContextMenu(track: track, indexInPlaylist: playlist != nil ? index : nil, playlist: playlist, session: session, player: player)
					}
					.contentShape(.rect)
					.onTapGesture(count: 2) {
						play(track, at: index)
					}
					.accessibilityAction {
						play(track, at: index)
					}
					.contextMenu {
						TrackContextMenu(track: track, indexInPlaylist: playlist != nil ? index : nil, playlist: playlist, session: session, player: player)
					}
				case .video(let video):
					VideoRow(video: video, showArtist: showArtist, showAlbum: showAlbum, session: session) {
						VideoContextMenu(video: video, indexInPlaylist: playlist != nil ? index : nil, playlist: playlist, session: session, player: player)
					}
					.contentShape(.rect)
					.onTapGesture(count: 2) {
						play(video)
					}
					.accessibilityAction {
						play(video)
					}
					.contextMenu {
						VideoContextMenu(video: video, indexInPlaylist: playlist != nil ? index : nil, playlist: playlist, session: session, player: player)
					}
				}
			}
		}
		// The rows have padding of their own for the highlight on hover
		.padding(.horizontal, PAGEPADDING - TRACKROWPADDING)
	}
	
	/// - Parameter index: The position among the items, videos included
	private func play(_ track: Track, at index: Int) {
		guard track.isPlayable else { return }
		logger.debug("\(track.id) \(track.title)")
		let trackIndex = items[..<index].count { $0.track != nil }
		player.add(tracks: tracks, .now, playAt: trackIndex)
	}
	
	private func play(_ video: Video) {
		guard video.streamReady else { return }
		logger.debug("Video \(video.id) \(video.title)")
		#if canImport(AppKit)
		Task {
			await player.play(video: video)
		}
		#endif
	}
}

private let TRACKROWPADDING: CGFloat = 8
/// Enough for all buttons of a track, so videos with fewer of them line up
#if canImport(AppKit)
private let ACCESSORIESWIDTH: CGFloat = 62
#else
private let ACCESSORIESWIDTH: CGFloat = 30
#endif

/// The columns share the width equally, next to buttons with a fixed one, so they line up across rows
private struct TrackRowLayout<Title: View, Accessories: View, Menu: View>: View {
	let artist: String?
	let album: String?
	let duration: Int
	let isOffline: Bool
	@ViewBuilder let title: Title
	@ViewBuilder let accessories: Accessories
	@ViewBuilder let menu: Menu
	
	@State private var isHovered = false
	
	var body: some View {
		HStack(spacing: 10) {
			// The other columns give way first if there's little space
			title
				.frame(minWidth: 170, maxWidth: .infinity, alignment: .leading)
			if let artist {
				Text(artist)
					.foregroundStyle(.secondary)
					.frame(maxWidth: .infinity, alignment: .leading)
					.help(artist)
			}
			if let album {
				Text(album)
					.foregroundStyle(.secondary)
					.frame(maxWidth: .infinity, alignment: .leading)
					.help(album)
			}
			HStack(spacing: 2) {
				Image(systemName: "arrow.down.circle.fill")
					.secondaryIconColor()
					.accessibilityLabel("Available Offline")
					.opacity(isOffline ? 1 : 0)
					.accessibilityHidden(!isOffline)
				Text(secondsToHoursMinutesSecondsString(seconds: duration))
					.font(.callout.monospacedDigit())
					.foregroundStyle(.secondary)
					.frame(minWidth: 50, alignment: .trailing)
					.padding(.trailing, 6)
				HStack(spacing: 2) {
					accessories
				}
				.frame(width: ACCESSORIESWIDTH, alignment: .trailing)
				MoreMenu {
					menu
				}
			}
			.fixedSize()
		}
		.lineLimit(1)
		.padding(.horizontal, TRACKROWPADDING)
		.frame(height: 48)
		.background(.primary.opacity(isHovered ? 0.07 : 0), in: .rect(cornerRadius: 10))
		.onHover { hovering in
			isHovered = hovering
		}
	}
}

/// A video among the tracks of a playlist
private struct VideoRow<Menu: View>: View {
	let video: Video
	let showArtist: Bool
	let showAlbum: Bool
	let session: Session
	@ViewBuilder let menu: Menu
	
	@Environment(Offline.self) private var offline
	@Environment(FavoritesState.self) private var favoritesState
	
	var body: some View {
		TrackRowLayout(
			artist: showArtist ? video.artists.formArtistString() : nil,
			// Keeps the columns in line with those of the tracks
			album: showAlbum ? "" : nil,
			duration: video.duration,
			isOffline: offline.isVideoOffline(video: video)
		) {
			HStack(spacing: 10) {
				CoverThumbnail(url: video.imageUrl(session: session, resolution: 160), size: 36)
				HStack(spacing: 4) {
					Text(video.title)
					Image(systemName: "play.rectangle")
						.secondaryIconColor()
						.accessibilityLabel("Video")
						.help("Video")
						.layoutPriority(1)
					if video.explicit {
						Image(systemName: "e.square")
							.secondaryIconColor()
							.layoutPriority(1)
					}
				}
			}
			.help("\(video.title) – \(video.artists.formArtistString())")
		} accessories: {
			FavoriteButton(isFavorite: favoritesState.contains(video: video)) {
				await favoritesState.addVideo(videoId: video.id)
			} remove: {
				await favoritesState.removeVideo(videoId: video.id)
			}
			.buttonStyle(.icon())
		} menu: {
			menu
		}
		.foregroundStyle(video.streamReady ? .primary : .secondary)
	}
}

private struct TrackRow<Menu: View>: View {
	let track: Track
	let showCover: Bool
	let showArtist: Bool
	let showAlbum: Bool
	let trackNumber: Int?
	let session: Session
	let menu: Menu
	
	@Environment(ViewState.self) private var viewState
	@Environment(QueueInfo.self) private var queueInfo
	@Environment(Offline.self) private var offline
	@State private var isOffline: Bool = false
	
	init(track: Track, showCover: Bool = false, showArtist: Bool, showAlbum: Bool,
		 trackNumber: Int? = nil, session: Session, @ViewBuilder menu: () -> Menu) {
		self.track = track
		self.showCover = showCover
		self.showArtist = showArtist
		self.showAlbum = showAlbum
		if let trackNumber = trackNumber {
			self.trackNumber = trackNumber + 1 // To start counting from 1
		} else {
			self.trackNumber = nil
		}
		self.session = session
		self.menu = menu()
	}
	
	private var isCurrent: Bool {
		queueInfo.currentItem == track
	}
	
	var body: some View {
		TrackRowLayout(
			artist: showArtist ? track.artists.formArtistString() : nil,
			album: showAlbum ? track.album.title : nil,
			duration: track.duration,
			isOffline: isOffline
		) {
			HStack(spacing: 10) {
				if showCover {
					CoverThumbnail(url: track.getCoverUrl(session: session, resolution: 80), size: 36)
				} else {
					Text("\(trackNumber ?? track.trackNumber)")
						.font(.callout.monospacedDigit())
						.foregroundStyle(.secondary)
						.frame(minWidth: 24, alignment: .trailing)
				}
				HStack(spacing: 4) {
					Text(track.title)
						.fontWeight(isCurrent ? .semibold : .regular)
						.foregroundStyle(isCurrent ? AnyShapeStyle(Color.playingHighlight) : AnyShapeStyle(.foreground))
					if let version = track.version {
						Text(version)
							.foregroundStyle(.secondary)
							.layoutPriority(-1)
					}
					if track.hasAttributes {
						track.attributeHStack
							.layoutPriority(1)
					}
					if isCurrent {
						Image(systemName: "speaker.wave.2.fill")
							.foregroundStyle(Color.playingHighlight)
							.accessibilityLabel("Current Track")
							.layoutPriority(1)
					}
				}
			}
			.help(trackToolTipString)
		} accessories: {
			#if canImport(AppKit)
			Button("Credits", systemImage: "c.circle") {
				let controller = ResizableWindowControllerFactory.create(rootView:
					CreditsView(session: session, track: track)
						.environment(viewState)
				)
				controller.window?.title = "Credits – \(track.title)"
				controller.showWindow(nil)
			}
			.buttonStyle(.icon())
			.help("Credits")
			#endif
			TrackFavoriteButton(track: track)
		} menu: {
			menu
		}
		.foregroundStyle(track.isPlayable ? .primary : .secondary)
		.task(id: track.id) {
			isOffline = offline.isTrackOffline(track: track)
		}
	}
	
	private var trackToolTipString: String {
		var s = track.title
		if let version = track.version {
			s += " (\(version))"
		}
		s += " – \(track.artists.formArtistString())"
		return s
	}
}
