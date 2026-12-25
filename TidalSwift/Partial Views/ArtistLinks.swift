//
//  ArtistLinks.swift
//  TidalSwift
//
//  Copyright © 2026 Melvin Gundlach. All rights reserved.
//

import SwiftUI
import TidalSwiftLib

/// The names of artists, each opening the artist's page
struct ArtistLinks: View {
	let artists: [Artist]
	
	@Environment(ViewState.self) private var viewState
	
	var body: some View {
		FlowLayout {
			ForEach(Array(artists.enumerated()), id: \.offset) { index, artist in
				HStack(spacing: 0) {
					// A placeholder without a page of its own
					if artist.name == "Various Artists" {
						Text(artist.name)
					} else {
						Button(artist.name) {
							viewState.push(artist: artist)
						}
						.buttonStyle(.plainHoverLink)
					}
					if index < artists.count - 1 {
						Text(index == artists.count - 2 ? " & " : ", ")
					}
				}
			}
		}
	}
}
