//
//  LibraryView.swift
//  TidalSwift
//
//  Copyright © 2026 Melvin Gundlach. All rights reserved.
//

import SwiftUI

/// A page of the Collection or Offline section
struct LibraryPage: Identifiable {
	let title: LocalizedStringKey
	let systemImage: String
	let viewType: ViewType
	
	var id: ViewType {
		viewType
	}
	
	static let collection = [
		LibraryPage(title: "Playlists", systemImage: "music.note.list", viewType: .favoritePlaylists),
		LibraryPage(title: "Albums", systemImage: "square.stack", viewType: .favoriteAlbums),
		LibraryPage(title: "Tracks", systemImage: "music.note", viewType: .favoriteTracks),
		LibraryPage(title: "Videos", systemImage: "play.rectangle", viewType: .favoriteVideos),
		LibraryPage(title: "Artists", systemImage: "music.mic", viewType: .favoriteArtists),
	]
	
	static let offline = [
		LibraryPage(title: "Playlists", systemImage: "music.note.list", viewType: .offlinePlaylists),
		LibraryPage(title: "Albums", systemImage: "square.stack", viewType: .offlineAlbums),
		LibraryPage(title: "Tracks", systemImage: "music.note", viewType: .offlineTracks),
		LibraryPage(title: "Videos", systemImage: "play.rectangle", viewType: .offlineVideos),
	]
}

/// Lists what the sidebar has in its sections
struct LibraryView: View {
	@Environment(Offline.self) private var offline
	
	var body: some View {
		List {
			Section("Collection") {
				ForEach(LibraryPage.collection) { page in
					LibraryRow(page: page)
				}
			}
			if offline.hasContent {
				Section("Offline") {
					ForEach(LibraryPage.offline) { page in
						LibraryRow(page: page)
					}
				}
			}
		}
		.pageTitle("Library")
	}
}

private struct LibraryRow: View {
	let page: LibraryPage
	
	@Environment(ViewState.self) private var viewState
	
	var body: some View {
		Button {
			viewState.push(view: TidalSwiftView(viewType: page.viewType))
		} label: {
			HStack {
				Label(page.title, systemImage: page.systemImage)
				Spacer()
				Image(systemName: "chevron.right")
					.font(.footnote.bold())
					.foregroundStyle(.tertiary)
					.accessibilityHidden(true)
			}
			.contentShape(.rect)
		}
		.foregroundStyle(.primary)
	}
}
