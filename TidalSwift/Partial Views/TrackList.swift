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
	/// What the tracks are played from, if they aren't just a list of tracks
	let source: PlaySource?
	let session: Session
	let player: Player
	
	init(tracks: [Track], showCover: Bool, showAlbumTrackNumber: Bool, showArtist: Bool, showAlbum: Bool, playlist: Playlist?, source: PlaySource? = nil, session: Session, player: Player) {
		self.init(
			items: tracks.map(PlaylistItem.track), showCover: showCover, showAlbumTrackNumber: showAlbumTrackNumber,
			showArtist: showArtist, showAlbum: showAlbum, playlist: playlist, source: source, session: session, player: player
		)
	}
	
	init(items: [PlaylistItem], showCover: Bool, showAlbumTrackNumber: Bool, showArtist: Bool, showAlbum: Bool, playlist: Playlist?, source: PlaySource? = nil, session: Session, player: Player) {
		self.items = items
		self.tracks = items.compactMap(\.track)
		self.showCover = showCover
		self.showAlbumTrackNumber = showAlbumTrackNumber
		self.showArtist = showArtist
		self.showAlbum = showAlbum
		self.playlist = playlist
		self.source = source
		self.session = session
		self.player = player
	}
	
	var body: some View {
		LazyVStack(spacing: 0) {
			ForEach(Array(items.enumerated()), id: \.offset) { index, item in
				switch item {
				case .track(let track):
					TrackRow(track: track, showCover: showCover, showArtist: showArtist, showAlbum: showAlbum, trackNumber: showAlbumTrackNumber ? nil : index, session: session, play: track.isPlayable ? { play(track, at: index) } : nil) {
						TrackContextMenu(track: track, indexInPlaylist: playlist != nil ? index : nil, playlist: playlist, session: session, player: player)
					}
					.contentShape(.rect)
					.contextMenu {
						TrackContextMenu(track: track, indexInPlaylist: playlist != nil ? index : nil, playlist: playlist, session: session, player: player)
					}
				case .video(let video):
					VideoRow(video: video, showArtist: showArtist, showAlbum: showAlbum, session: session, play: canPlay(video) ? { play(video) } : nil) {
						VideoContextMenu(video: video, indexInPlaylist: playlist != nil ? index : nil, playlist: playlist, session: session, player: player)
					}
					.contentShape(.rect)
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
		player.add(tracks: tracks, .now, playAt: trackIndex, source: source)
	}
	
	private func canPlay(_ video: Video) -> Bool {
		#if canImport(AppKit)
		video.streamReady
		#else
		false
		#endif
	}
	
	private func play(_ video: Video) {
		guard canPlay(video) else { return }
		logger.debug("Video \(video.id) \(video.title)")
		#if canImport(AppKit)
		Task {
			await player.play(video: video)
		}
		#endif
	}
}

private let TRACKROWPADDING: CGFloat = 8

/// What a row starts with. On hover, it turns into a play button.
private struct TrackRowMarker: View {
	enum Kind {
		case cover(URL?)
		case number(Int)
	}
	
	let kind: Kind
	let isHovered: Bool
	/// Nil if it can't be played. Accessibility needs an action of its own, as the button is hidden from it.
	let play: (() -> Void)?
	
	@Environment(\.isCompact) private var isCompact
	
	private var coverSize: CGFloat {
		isCompact ? 44 : 36
	}
	
	var body: some View {
		switch kind {
		case .cover(let url):
			CoverThumbnail(url: url, size: coverSize)
				// Without a pointer, there's no button
				.onTapGesture(count: 2) {
					play?()
				}
				.overlay {
					if isHovered, let play {
						Button(action: play) {
							Image(systemName: "play.fill")
								.foregroundStyle(.white)
								.frame(width: coverSize, height: coverSize)
								.background(.black.opacity(0.5), in: .rect(cornerRadius: SMALLCORNERRADIUS))
								.contentShape(.rect)
						}
						.buttonStyle(.plain)
						.help("Play")
						.accessibilityHidden(true)
					}
				}
		case .number(let number):
			Text("\(number)")
				.font(.callout.monospacedDigit())
				// Stays available to accessibility below the button
				.foregroundStyle(isHovered && play != nil ? AnyShapeStyle(.clear) : AnyShapeStyle(.secondaryText))
				.frame(minWidth: 24, alignment: .trailing)
				.onTapGesture(count: 2) {
					play?()
				}
				.overlay {
					if isHovered, let play {
						Button("Play", systemImage: "play.fill", action: play)
							.buttonStyle(.icon(size: 28))
							.help("Play")
							.accessibilityHidden(true)
					}
				}
		}
	}
}

/// The columns share the width equally, next to buttons with a fixed one, so they line up across rows.
/// A double click plays the item. That's up to each text and an area behind them, as a gesture on the whole row would delay its buttons, which had to wait for a second click.
private struct TrackRowLayout<Title: View, Favorite: View, Menu: View>: View {
	let marker: TrackRowMarker.Kind
	/// Without them, there's no column for artists
	let artists: [Artist]?
	let showAlbum: Bool
	/// Without one, its column stays empty
	let album: Album?
	let duration: Int
	let isOffline: Bool
	let play: (() -> Void)?
	@ViewBuilder let title: Title
	@ViewBuilder let favoriteButton: Favorite
	@ViewBuilder let menu: Menu
	
	@Environment(ViewState.self) private var viewState
	@Environment(\.isCompact) private var isCompact
	@State private var isHovered = false
	
	var body: some View {
		if isCompact {
			compactRow
		} else {
			row
		}
	}
	
	/// Has the artists below the title, and leaves the rest to the menu. A tap plays the item.
	private var compactRow: some View {
		HStack(spacing: 4) {
			Button {
				play?()
			} label: {
				HStack(spacing: 12) {
					TrackRowMarker(kind: marker, isHovered: false, play: nil)
						// Its double click would get the tap
						.allowsHitTesting(false)
					VStack(alignment: .leading, spacing: 2) {
						title
						if let artists {
							Text(artists.formArtistString())
								.font(.subheadline)
								.foregroundStyle(.secondaryText)
						}
					}
					Spacer(minLength: 0)
					if isOffline {
						Image(systemName: "arrow.down.circle.fill")
							.secondaryIconColor()
							.accessibilityLabel("Available Offline")
					}
				}
				.frame(maxHeight: .infinity)
				.contentShape(.rect)
			}
			.buttonStyle(.plain)
			MoreMenu {
				menu
			}
		}
		.lineLimit(1)
		.padding(.horizontal, TRACKROWPADDING)
		.frame(height: 58)
	}
	
	private var row: some View {
		HStack(spacing: 10) {
			// The other columns give way first if there's little space
			HStack(spacing: 10) {
				TrackRowMarker(kind: marker, isHovered: isHovered, play: play)
				title
					.onTapGesture(count: 2) {
						play?()
					}
			}
			// On the whole row, it would replace the actions of the buttons
			.accessibilityAction {
				play?()
			}
			.frame(minWidth: 170, maxWidth: .infinity, alignment: .leading)
			if let artists {
				ArtistLinks(artists: artists, wraps: false, doubleClick: play)
					.foregroundStyle(.secondaryText)
					.frame(maxWidth: .infinity, alignment: .leading)
					// Otherwise the help belongs to the first artist
					.accessibilityElement(children: .contain)
					.help(artists.formArtistString())
			}
			if showAlbum {
				Group {
					if let album {
						Button(album.title) {
							viewState.push(album: album)
						}
						.buttonStyle(.plainHoverLink)
						.foregroundStyle(.secondaryText)
						.help(album.title)
					} else {
						Color.clear
							.allowsHitTesting(false)
					}
				}
				.frame(maxWidth: .infinity, alignment: .leading)
			}
			HStack(spacing: 2) {
				Image(systemName: "arrow.down.circle.fill")
					.secondaryIconColor()
					.accessibilityLabel("Available Offline")
					.onTapGesture(count: 2) {
						play?()
					}
					.opacity(isOffline ? 1 : 0)
					.accessibilityHidden(!isOffline)
				Text(secondsToHoursMinutesSecondsString(seconds: duration))
					.font(.callout.monospacedDigit())
					.foregroundStyle(.secondaryText)
					.frame(minWidth: 50, alignment: .trailing)
					.padding(.trailing, 6)
					.onTapGesture(count: 2) {
						play?()
					}
				favoriteButton
				MoreMenu {
					menu
				}
			}
			.fixedSize()
		}
		.lineLimit(1)
		.padding(.horizontal, TRACKROWPADDING)
		.frame(height: 48)
		.background {
			Color.clear
				.contentShape(.rect)
				.onTapGesture(count: 2) {
					play?()
				}
		}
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
	let play: (() -> Void)?
	@ViewBuilder let menu: Menu
	
	@Environment(ViewState.self) private var viewState
	@Environment(Offline.self) private var offline
	@Environment(FavoritesState.self) private var favoritesState
	
	var body: some View {
		TrackRowLayout(
			marker: .cover(video.imageUrl(session: session, resolution: 160)),
			artists: showArtist ? video.artists : nil,
			// Keeps the columns in line with those of the tracks
			showAlbum: showAlbum,
			album: nil,
			duration: video.duration,
			isOffline: offline.isVideoOffline(video: video),
			play: play
		) {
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
			.help("\(video.title) – \(video.artists.formArtistString())")
		} favoriteButton: {
			FavoriteButton(isFavorite: favoritesState.contains(video: video)) {
				try await favoritesState.addVideo(videoId: video.id)
			} remove: {
				if try await favoritesState.removeVideo(videoId: video.id) {
					viewState.refreshCurrentView(ifShowing: .favoriteVideos)
				}
			}
			.buttonStyle(.icon())
		} menu: {
			menu
		}
		.dimmed(!video.streamReady)
	}
}

private struct TrackRow<Menu: View>: View {
	let track: Track
	let showCover: Bool
	let showArtist: Bool
	let showAlbum: Bool
	let trackNumber: Int?
	let session: Session
	let play: (() -> Void)?
	let menu: Menu
	
	@Environment(QueueInfo.self) private var queueInfo
	@Environment(Offline.self) private var offline
	
	init(track: Track, showCover: Bool = false, showArtist: Bool, showAlbum: Bool,
		 trackNumber: Int? = nil, session: Session, play: (() -> Void)?, @ViewBuilder menu: () -> Menu) {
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
		self.play = play
		self.menu = menu()
	}
	
	private var isCurrent: Bool {
		queueInfo.currentItem == track
	}
	
	var body: some View {
		TrackRowLayout(
			marker: showCover ? .cover(track.getCoverUrl(session: session, resolution: 80)) : .number(trackNumber ?? track.trackNumber),
			artists: showArtist ? track.artists : nil,
			showAlbum: showAlbum,
			album: track.album,
			duration: track.duration,
			isOffline: offline.isTrackOffline(track: track),
			play: play
		) {
			HStack(spacing: 4) {
				Text(track.title)
					.fontWeight(isCurrent ? .semibold : .regular)
					.foregroundStyle(isCurrent ? AnyShapeStyle(Color.playingHighlight) : AnyShapeStyle(.foreground))
				if let version = track.version {
					Text(version)
						.foregroundStyle(.secondaryText)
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
			.help(trackToolTipString)
		} favoriteButton: {
			TrackFavoriteButton(track: track)
		} menu: {
			menu
		}
		.dimmed(!track.isPlayable)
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
