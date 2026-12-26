//
//  TrackGridItem.swift
//  TidalSwift
//
//  Copyright © 2026 Melvin Gundlach. All rights reserved.
//

import SwiftUI
import TidalSwiftLib

/// A single track among other cards. It opens its album.
struct TrackGridItem: View {
	let track: Track
	let session: Session
	let player: Player
	
	@Environment(ViewState.self) private var viewState
	
	var body: some View {
		GridCard(play: track.isPlayable ? { play() } : nil) {
			if let coverUrl = track.getCoverUrl(session: session, resolution: 320) {
				AsyncImage(url: coverUrl)
					.aspectRatio(contentMode: .fill)
					.accessibilityHidden(true)
			} else {
				CoverPlaceholder(title: track.title)
			}
		} details: {
			HStack(spacing: 4) {
				Text(track.title)
					.fontWeight(.medium)
				if track.hasAttributes {
					track.attributeHStack
						.layoutPriority(1)
				}
			}
			Text("Track · \(track.artists.formArtistString())")
				.font(.callout)
				.foregroundStyle(.secondaryText)
		}
		.help("\(track.title) – \(track.artists.formArtistString())")
		.onTapGesture(count: 2, perform: play)
		.onTapGesture(count: 1, perform: open)
		.accessibilityElement(children: .combine)
		.accessibilityAddTraits(.isButton)
		.accessibilityAction(.default, open)
		.accessibilityAction(named: "Play", play)
		.contextMenu {
			TrackContextMenu(track: track, session: session, player: player)
		}
	}
	
	private func open() {
		viewState.push(album: track.album)
	}
	
	private func play() {
		guard track.isPlayable else { return }
		player.add(track: track, .now)
	}
}
