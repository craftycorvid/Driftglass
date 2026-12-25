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
	/// Whether names that don't fit go to a new line or are cut off
	var wraps = true
	
	var body: some View {
		if wraps {
			FlowLayout {
				ForEach(Array(artists.enumerated()), id: \.offset) { index, artist in
					HStack(spacing: 0) {
						ArtistLink(artist: artist)
						separator(before: index + 1)
					}
				}
			}
		} else {
			TruncatingLineLayout {
				ForEach(Array(artists.enumerated()), id: \.offset) { index, artist in
					HStack(spacing: 0) {
						separator(before: index)
							.fixedSize()
						ArtistLink(artist: artist)
					}
				}
			}
			.lineLimit(1)
			.clipped()
		}
	}
	
	@ViewBuilder
	private func separator(before index: Int) -> some View {
		if index > 0 && index < artists.count {
			Text(index == artists.count - 1 ? " & " : ", ")
		}
	}
}

private struct ArtistLink: View {
	let artist: Artist
	
	@Environment(ViewState.self) private var viewState
	
	var body: some View {
		// A placeholder without a page of its own
		if artist.name == "Various Artists" {
			Text(artist.name)
		} else {
			Button(artist.name) {
				viewState.push(artist: artist)
			}
			.buttonStyle(.plainHoverLink)
		}
	}
}
