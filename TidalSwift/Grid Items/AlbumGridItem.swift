//
//  AlbumGridItem.swift
//  TidalSwift
//
//  Created by Melvin Gundlach on 01.08.20.
//  Copyright © 2020 Melvin Gundlach. All rights reserved.
//

import SwiftUI
import TidalSwiftLib
import OSLog

private let logger = Logger(category: "AlbumGridItem")

struct AlbumGridItem: View {
	let album: Album
	let showArtists: Bool
	let showReleaseDate: Bool
	let session: Session
	let player: Player
	
	@Environment(ViewState.self) private var viewState
	@Environment(Offline.self) private var offline
	
	private var isOffline: Bool {
		offline.isAlbumOffline(album: album)
	}
	
	init(album: Album, showArtists: Bool, showReleaseDate: Bool = false, session: Session, player: Player) {
		self.album = album
		self.showArtists = showArtists
		self.showReleaseDate = showReleaseDate
		self.session = session
		self.player = player
	}
	
	var body: some View {
		GridCard(play: play) {
			Group {
				if let albumUrl = album.getCoverUrl(session: session, resolution: 320) {
					AsyncImage(url: albumUrl)
						.aspectRatio(contentMode: .fill)
						.accessibilityHidden(true)
				} else {
					CoverPlaceholder(title: album.streamReady ?? false ? album.title : "Album not available")
				}
			}
			.overlay(alignment: .topTrailing) {
				if isOffline {
					OfflineBadge()
				}
			}
		} details: {
			HStack(spacing: 4) {
				Text(album.title)
					.fontWeight(.medium)
				if album.hasAttributes {
					album.attributeHStack
						.layoutPriority(1)
				}
			}
			if showArtists {
				Text(album.artists?.formArtistString() ?? album.artist?.name ?? "Unknown Artist")
					.font(.callout)
					.foregroundStyle(.secondaryText)
			}
			if let releaseDate = album.releaseDate {
				Text(showReleaseDate ? DateFormatter.dateOnly.string(from: releaseDate) : releaseDate.formatted(.dateTime.year()))
					.font(.callout)
					.foregroundStyle(.secondaryText)
			}
		}
		.help(toolTipString)
		.onTapGesture(count: 2, perform: play)
		.onTapGesture(count: 1, perform: open)
		.accessibilityElement(children: .combine)
		.accessibilityAddTraits(.isButton)
		.accessibilityAction(.default, open)
		.accessibilityAction(named: "Play", play)
		.contextMenu {
			AlbumContextMenu(album: album, session: session, player: player)
		}
	}
	
	private func open() {
		logger.debug("First Click. \(album.title)")
		if album.streamReady ?? false {
			viewState.push(album: album)
		}
	}
	
	private func play() {
		logger.debug("Second Click. \(album.title)")
		player.add(album: album, .now)
	}
	
	private var toolTipString: String {
		var s = album.title
		if let artists = album.artists {
			s += " – \(artists.formArtistString())"
		}
		return s
	}
}

extension Album {
	var attributeHStack: some View {
		HStack(spacing: 2) {
			if explicit ?? false {
				Image(systemName: "e.square")
			}
			if hasHiRes {
				Image(systemName: "m.square.fill")
			} else if audioModes?.contains(.sony360RealityAudio) ?? false {
				Image(systemName: "headphones")
			} else if audioModes?.contains(.dolbyAtmos) ?? false {
				Image(systemName: "hifispeaker.fill")
			}
		}
		.secondaryIconColor()
	}
	
	var hasAttributes: Bool {
		explicit ?? false ||
			hasHiRes ||
			audioModes?.contains(.sony360RealityAudio) ?? false ||
			audioModes?.contains(.dolbyAtmos) ?? false
	}
}
