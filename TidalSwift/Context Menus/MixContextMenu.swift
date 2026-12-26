//
//  MixContextMenu.swift
//  TidalSwift
//
//  Created by Melvin Gundlach on 01.08.20.
//  Copyright © 2020 Melvin Gundlach. All rights reserved.
//

import SwiftUI
import TidalSwiftLib
import OSLog

private let logger = Logger(category: "MixContextMenu")

struct MixContextMenu: View {
	let mix: MixesItem
	let session: Session
	let player: Player
	
	@Environment(ViewState.self) private var viewState
	@Environment(PlaylistEditingValues.self) private var playlistEditingValues
	@Environment(Offline.self) private var offline
	
	var body: some View {
		Group {
			Button {
				Task {
					if let tracks = await session.mixPlaylistTracks(mixId: mix.id) {
						player.add(tracks: tracks, .now, source: .mix(mix.id))
					}
				}
			} label: {
				Text("Add Now")
			}
			Button {
				Task {
					if let tracks = await session.mixPlaylistTracks(mixId: mix.id) {
						player.add(tracks: tracks, .next, source: .mix(mix.id))
					}
				}
			} label: {
				Text("Add Next")
			}
			Button {
				Task {
					if let tracks = await session.mixPlaylistTracks(mixId: mix.id) {
						player.add(tracks: tracks, .last, source: .mix(mix.id))
					}
				}
			} label: {
				Text("Add Last")
			}
			Divider()
			Button {
				Task {
					logger.debug("Add \(mix.title) to Playlist")
					if let tracks = await session.mixPlaylistTracks(mixId: mix.id) {
						playlistEditingValues.set(tracks: tracks)
						playlistEditingValues.showAddTracksModal = true
					}
				}
			} label: {
				Text("Add to Playlist …")
			}
			Divider()
			Button {
				Task {
					logger.debug("Download")
					if let tracks = await session.mixPlaylistTracks(mixId: mix.id) {
						await session.helpers.download.download(tracks: tracks, parentFolder: mix.title, options: offline.downloadOptions)
					}
				}
			} label: {
				Text("Download")
			}
			if let imageUrl = mix.imageUrl(resolution: 1280) {
				Divider()
				Button {
					logger.debug("Image")
					viewState.show(.image(imageUrl, title: mix.title))
				} label: {
					Text("Image")
				}
			}
		}
	}
}
