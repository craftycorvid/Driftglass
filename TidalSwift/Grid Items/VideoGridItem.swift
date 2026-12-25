//
//  VideoGridItem.swift
//  TidalSwift
//
//  Created by Melvin Gundlach on 01.08.20.
//  Copyright © 2020 Melvin Gundlach. All rights reserved.
//

import SwiftUI
import TidalSwiftLib

struct VideoGridItem: View {
	let video: Video
	let showArtist: Bool
	let session: Session
	let player: Player
	
	@Environment(Offline.self) private var offline
	
	private var isOffline: Bool {
		offline.isVideoOffline(video: video)
	}
	
	var body: some View {
		GridCard(aspectRatio: 3 / 2, play: hoverPlay) {
			Group {
				if let imageUrl = video.imageUrl(session: session, resolution: 320) {
					AsyncImage(url: imageUrl)
						.aspectRatio(contentMode: .fill)
						.accessibilityHidden(true)
				} else {
					CoverPlaceholder(title: video.title)
				}
			}
			.overlay(alignment: .topTrailing) {
				if isOffline {
					OfflineBadge()
				}
			}
		} details: {
			HStack(spacing: 4) {
				Text(video.title)
					.fontWeight(.medium)
				if video.explicit {
					Image(systemName: "e.square")
						.secondaryIconColor()
						.layoutPriority(1)
				}
			}
			if showArtist {
				Text(video.artists.formArtistString())
					.font(.callout)
					.foregroundStyle(.secondaryText)
			}
		}
		.help("\(video.title) – \(video.artists.formArtistString())")
		.accessibilityElement(children: .combine)
		#if canImport(AppKit)
		.onTapGesture(count: 2, perform: play)
		.accessibilityAddTraits(.isButton)
		.accessibilityAction(.default, play)
		#endif
		.contextMenu {
			VideoContextMenu(video: video, session: session, player: player)
		}
	}
	
	/// Videos only play in a window of their own
	private var hoverPlay: (() -> Void)? {
		#if canImport(AppKit)
		play
		#else
		nil
		#endif
	}
	
	#if canImport(AppKit)
	private func play() {
		Task {
			await player.play(video: video)
		}
	}
	#endif
}
