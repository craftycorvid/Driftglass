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
	
	var body: some View {
		ScrollView {
			if let mix = viewState.stack.last?.mix, let tracks = viewState.stack.last?.tracks {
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
							  showArtist: true, showAlbum: true, playlist: nil,
							  session: session, player: player)
				}
				.padding(.bottom, PAGEPADDING)
			}
		}
		.pageTitle(viewState.stack.last?.mix?.title ?? "Mix")
	}
	
	@ViewBuilder
	private func cover(of mix: MixesItem) -> some View {
		let image = MixImage(mix: mix, highResolutionImages: true)
		#if canImport(AppKit)
		Button {
			let controller = ResizableWindowControllerFactory.create(rootView: MixImage(mix: mix, highResolutionImages: true), width: 640, height: 640)
			controller.window?.title = mix.title
			controller.showWindow(nil)
		} label: {
			image
				.accessibilityLabel("Show image in new window")
				.help("Show image in new window")
		}
		.buttonStyle(.plain)
		#else
		image
		#endif
	}
}
