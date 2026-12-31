//
//  MixPlaylistView.swift
//  TidalSwift
//
//  Created by Melvin Gundlach on 01.08.20.
//  Copyright © 2020 Melvin Gundlach. All rights reserved.
//

import SwiftUI
import TidalSwiftLib

struct MixPlaylistView: View {
	let session: Session
	let player: Player
	
	@Environment(ViewState.self) private var viewState
	@Environment(PageState.self) private var page
	
	var body: some View {
		PageScrollView {
			if let mix = page.view.mix, let tracks = page.view.tracks {
				VStack(alignment: .leading, spacing: 0) {
					DetailHeader(title: mix.title) {
						cover(of: mix)
					} info: {
						Text(mix.subTitle)
							.foregroundStyle(.secondaryText)
						Text(countText(tracks.count, "Track"))
							.foregroundStyle(.secondaryText)
					} actions: {
						EmptyView()
					}
					TrackList(tracks: tracks, showCover: true, showAlbumTrackNumber: false,
							  showArtist: true, showAlbum: true, playlist: nil, source: (page.view.mix?.id).map(PlaySource.mix),
							  session: session, player: player)
				}
				.padding(.bottom, PAGEPADDING)
			}
		}
		.pageTitle(page.view.mix?.title ?? "Mix", isInHeader: true)
	}
	
	@ViewBuilder
	private func cover(of mix: MixesItem) -> some View {
		let image = MixImage(mix: mix, highResolutionImages: true)
		if let largeUrl = mix.imageUrl(resolution: 1280) {
			Button {
				viewState.show(.image(largeUrl, title: mix.title))
			} label: {
				image
					.accessibilityLabel("Show large image")
					.help("Show large image")
			}
			.buttonStyle(.plain)
		} else {
			image
				.accessibilityHidden(true)
		}
	}
}
