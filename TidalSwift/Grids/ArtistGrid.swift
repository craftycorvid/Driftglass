//
//  ArtistGrid.swift
//  TidalSwift
//
//  Created by Melvin Gundlach on 21.08.19.
//  Copyright © 2019 Melvin Gundlach. All rights reserved.
//

import SwiftUI
import TidalSwiftLib

struct ArtistGrid: View {
	let artists: [Artist]
	let session: Session
	let player: Player
	
	@Environment(\.isCompact) private var isCompact
	/// Artists with the same ID are equal, so without this, the view wouldn't update if only their pictures change
	private let pictureUrls: [URL?]
	
	init(artists: [Artist], session: Session, player: Player) {
		self.artists = artists
		self.session = session
		self.player = player
		pictureUrls = artists.map { $0.pictureUrl(session: session, resolution: 320) }
	}
	
	var body: some View {
		LazyVGrid(columns: .cards(isCompact: isCompact), alignment: .leading, spacing: 24) {
			ForEach(artists) { artist in
				ArtistGridItem(artist: artist, session: session, player: player)
			}
		}
	}
}
