//
//  PlaylistGridItem.swift
//  TidalSwift
//
//  Created by Melvin Gundlach on 01.08.20.
//  Copyright © 2020 Melvin Gundlach. All rights reserved.
//

import SwiftUI
import TidalSwiftLib
import OSLog

private let logger = Logger(category: "PlaylistGridItem")

struct PlaylistGridItem: View {
	let playlist: Playlist
	let session: Session
	let player: Player
	
	@Environment(ViewState.self) private var viewState
	@Environment(Offline.self) private var offline
	
	private var isOffline: Bool {
		offline.isPlaylistOffline(playlist: playlist)
	}
	
	var body: some View {
		GridCard(play: play) {
			Group {
				if let imageUrl = playlist.imageUrl(session: session, resolution: 320) {
					AsyncImage(url: imageUrl)
						.aspectRatio(contentMode: .fill)
						.accessibilityHidden(true)
				} else {
					CoverPlaceholder(title: playlist.title)
				}
			}
			.overlay(alignment: .topTrailing) {
				if isOffline {
					OfflineBadge()
				}
			}
		} details: {
			Text(playlist.title)
				.fontWeight(.medium)
		}
		.help(playlist.title)
		.onTapGesture(count: 2, perform: play)
		.onTapGesture(count: 1, perform: open)
		.accessibilityElement(children: .combine)
		.accessibilityAddTraits(.isButton)
		.accessibilityAction(.default, open)
		.accessibilityAction(named: "Play", play)
		.contextMenu {
			PlaylistContextMenu(playlist: playlist, session: session, player: player)
		}
	}
	
	private func open() {
		logger.debug("First Click. \(playlist.title)")
		viewState.push(playlist: playlist)
	}
	
	private func play() {
		logger.debug("Second Click. \(playlist.title)")
		player.add(playlist: playlist, .now)
	}
}
