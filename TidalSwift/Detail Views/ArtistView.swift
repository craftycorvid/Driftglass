//
//  ArtistView.swift
//  TidalSwift
//
//  Created by Melvin Gundlach on 22.10.19.
//  Copyright © 2019 Melvin Gundlach. All rights reserved.
//

import SwiftUI
import TidalSwiftLib
import OSLog

private let logger = Logger(category: "ArtistView")

struct ArtistView: View {
	let session: Session
	let player: Player
	let viewState: ViewState
	
	var artist: Artist?
	private var topTracks: [Track] = []
	private var albums: [Album] = []
	private var epsAndSingles: [Album] = []
	private var liveAlbums: [Album] = []
	private var compilations: [Album] = []
	private var playlists: [Playlist] = []
	private var appearances: [Album] = []
	private var videos: [Video] = []
	private var fansAlsoLike: [Artist] = []
	/// Artists with the same ID are equal, so without this, the view wouldn't update if only their pictures change
	private var pictureUrls: [URL?] = []
	
	private let shortTopTrackCount = 5
	
	@Environment(FavoritesState.self) private var favoritesState
	@Environment(PageState.self) private var page
	
	init(session: Session, player: Player, viewState: ViewState) {
		self.session = session
		self.player = player
		self.viewState = viewState
		
		if let view = viewState.stack.last {
			if let artist = view.artist {
				self.artist = artist
			}
			if let topTracks = view.tracks {
				self.topTracks = topTracks
			}
			if let albums = view.albums {
				self.albums = albums
			}
			if let epsAndSingles = view.albumsEpsAndSingles {
				self.epsAndSingles = epsAndSingles
			}
			if let liveAlbums = view.albumsLive {
				self.liveAlbums = liveAlbums
			}
			if let compilations = view.albumsCompilations {
				self.compilations = compilations
			}
			if let playlists = view.playlists {
				self.playlists = playlists
			}
			if let appearances = view.albumsAppearances {
				self.appearances = appearances
			}
			if let videos = view.videos {
				self.videos = videos
			}
			if let fansAlsoLike = view.artists {
				self.fansAlsoLike = fansAlsoLike
			}
			pictureUrls = ([artist].compactMap(\.self) + fansAlsoLike).map { $0.pictureUrl(session: session, resolution: 320) }
		}
	}
	
	var body: some View {
		PageScrollView {
			if let artist {
				VStack(alignment: .leading, spacing: 0) {
					header(artist)
					VStack(alignment: .leading, spacing: 28) {
						if !topTracks.isEmpty {
							topTrackSection
						}
						sections
					}
					.padding(.bottom, PAGEPADDING)
				}
			} else {
				Text("Couldn't load Artist")
					.padding(PAGEPADDING)
			}
		}
		.pageTitle(artist?.name ?? "Artist")
	}
	
	private func header(_ artist: Artist) -> some View {
		DetailHeader(title: artist.name, isRound: true) {
			CoverButton(
				url: artist.pictureUrl(session: session, resolution: 320),
				largeUrl: artist.pictureUrl(session: session, resolution: 750),
				title: artist.name
			)
		} info: {
			EmptyView()
		} actions: {
			FavoriteButton(isFavorite: favoritesState.contains(artist: artist)) {
				try await favoritesState.addArtist(artistId: artist.id)
			} remove: {
				try await favoritesState.removeArtist(artistId: artist.id)
			}
			Button("Artist Bio", systemImage: "info.circle") {
				viewState.show(.artistBio(artist))
			}
			.help("Artist Bio")
			if let url = artist.url {
				ShareLink(item: url.tidalShareUrl, preview: SharePreview(artist.name))
					.help("Share")
			}
		}
	}
	
	private var topTrackSection: some View {
		let title = "Top Tracks"
		let showsAll = page.isExpanded(title)
		return VStack(alignment: .leading, spacing: 4) {
			SectionHeader(
				title: title,
				actionTitle: showsAll ? "Show Less" : "Show All",
				action: topTracks.count > shortTopTrackCount ? { page.toggle(title) } : nil
			)
			.padding(.horizontal, PAGEPADDING)
			TrackList(tracks: showsAll ? topTracks : Array(topTracks.prefix(shortTopTrackCount)),
					  showCover: true, showAlbumTrackNumber: false,
					  showArtist: true, showAlbum: true, playlist: nil, source: (artist?.id).map(PlaySource.artist),
					  session: session, player: player)
		}
	}
	
	@ViewBuilder
	private var sections: some View {
		albumSection("Albums", albums)
		albumSection("EPs & Singles", epsAndSingles)
		albumSection("Live Albums", liveAlbums)
		albumSection("Compilations", compilations)
		CardShelfSection(title: "Playlists", items: playlists) { playlist in
			PlaylistGridItem(playlist: playlist, session: session, player: player)
		}
		CardShelfSection(title: "Videos", items: videos) { video in
			VideoGridItem(video: video, showArtist: false, session: session, player: player)
		}
		CardShelfSection(title: "Fans Also Like", items: fansAlsoLike) { artist in
			ArtistGridItem(artist: artist, session: session, player: player)
		}
		albumSection("Appearances", appearances)
	}
	
	private func albumSection(_ title: String, _ albums: [Album]) -> some View {
		CardShelfSection(title: title, items: albums) { album in
			AlbumGridItem(album: album, showArtists: false, showReleaseDate: true, session: session, player: player)
		}
	}
}
