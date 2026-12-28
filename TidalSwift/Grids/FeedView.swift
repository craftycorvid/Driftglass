//
//  FeedView.swift
//  TidalSwift
//
//  Created by Melvin Gundlach on 05.10.19.
//  Copyright © 2019 Melvin Gundlach. All rights reserved.
//

import SwiftUI
import TidalSwiftLib

/// The new releases of the favorite artists
struct FeedView: View {
	let session: Session
	let player: Player
	
	@Environment(ViewState.self) private var viewState
	
	private var albums: [Album]? {
		let albums = viewState.stack.last?.albums
		return viewState.feedIncludesEps ? albums : albums?.filter { $0.type == "ALBUM" }
	}
	
	var body: some View {
		@Bindable var viewState = viewState
		
		PageScrollView {
			if let albums {
				AlbumGrid(albums: albums, showArtists: true, showReleaseDate: true, session: session, player: player)
					.padding(PAGEPADDING)
			}
		}
		.pageTitle("Feed", subtitle: albums.map { countText($0.count, viewState.feedIncludesEps ? "Release" : "Album") } ?? "")
		.toolbar {
			ToolbarItem {
				Toggle("Include EPs and Singles", isOn: $viewState.feedIncludesEps)
					#if os(macOS)
					.toggleStyle(.checkbox)
					#endif
					.padding(.horizontal, 8)
			}
		}
	}
}
