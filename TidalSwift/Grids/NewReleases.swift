//
//  NewReleases.swift
//  TidalSwift
//
//  Created by Melvin Gundlach on 05.10.19.
//  Copyright © 2019 Melvin Gundlach. All rights reserved.
//

import SwiftUI
import TidalSwiftLib

struct NewReleases: View {
	let session: Session
	let player: Player
	
	@Environment(ViewState.self) private var viewState
	
	var body: some View {
		@Bindable var viewState = viewState
		
		ScrollView {
			if let albums = viewState.stack.last?.albums {
				AlbumGrid(albums: albums, showArtists: true, showReleaseDate: true, session: session, player: player)
					.padding(PAGEPADDING)
			}
		}
		.pageTitle("New Releases", subtitle: viewState.stack.last?.albums.map { countText($0.count, "Album") } ?? "")
		.toolbar {
			ToolbarItem {
				Toggle("Include EPs and Singles", isOn: $viewState.newReleasesIncludeEps)
					#if os(macOS)
					.toggleStyle(.checkbox)
					#endif
					.padding(.horizontal, 8)
			}
		}
		.onChange(of: viewState.newReleasesIncludeEps, initial: true) {
			viewState.refreshCurrentView()
		}
	}
}
