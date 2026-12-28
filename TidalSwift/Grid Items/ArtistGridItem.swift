//
//  ArtistGridItem.swift
//  TidalSwift
//
//  Created by Melvin Gundlach on 01.08.20.
//  Copyright © 2020 Melvin Gundlach. All rights reserved.
//

import SwiftUI
import TidalSwiftLib
import OSLog

private let logger = Logger(category: "ArtistGridItem")

struct ArtistGridItem: View {
	let artist: Artist
	let session: Session
	let player: Player
	/// Artists with the same ID are equal, so without this, the view wouldn't update if only the picture changes
	private let pictureUrl: URL?
	
	@Environment(ViewState.self) private var viewState
	
	init(artist: Artist, session: Session, player: Player) {
		self.artist = artist
		self.session = session
		self.player = player
		pictureUrl = artist.pictureUrl(session: session, resolution: 320)
	}
	
	var body: some View {
		GridCard(isRound: true, play: play) {
			if let pictureUrl {
				AsyncImage(url: pictureUrl)
					.aspectRatio(contentMode: .fill)
					.accessibilityHidden(true)
			} else {
				CoverPlaceholder(title: artist.name)
			}
		} details: {
			Text(artist.name)
				.fontWeight(.medium)
		}
		.help(artist.name)
		.onTapGesture(count: 2, perform: play)
		.onTapGesture(count: 1, perform: open)
		.accessibilityElement(children: .combine)
		.accessibilityAddTraits(.isButton)
		.accessibilityAction(.default, open)
		.accessibilityAction(named: "Play", play)
		.contextMenu {
			ArtistContextMenu(artist: artist, session: session, player: player)
		}
	}
	
	private func open() {
		logger.debug("First Click. \(artist.name)")
		viewState.push(artist: artist)
	}
	
	private func play() {
		logger.debug("\(artist.name)")
		player.add(artist: artist, .now)
	}
}
