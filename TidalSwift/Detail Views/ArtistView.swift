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
	private var appearances: [Album] = []
	private var videos: [Video] = []
	
	private enum BottomSectionType {
		case albums
		case epsAndSingles
		case appearances
		case videos
	}
	
	private let shortTopTrackCount = 5
	
	@State private var bottomSectionType: BottomSectionType = .albums
	@State private var showsAllTopTracks = false
	@Environment(FavoritesState.self) private var favoritesState
	@Environment(ArtistPhotos.self) private var artistPhotos
	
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
			if let appearances = view.albumsAppearances {
				self.appearances = appearances
			}
			if let videos = view.videos {
				self.videos = videos
			}
		}
	}
	
	var body: some View {
		ScrollView {
			if let artist {
				VStack(alignment: .leading, spacing: 0) {
					header(artist)
					if !topTracks.isEmpty {
						topTrackSection
					}
					bottomSection
						.padding(PAGEPADDING)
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
				url: artistPhotos.url(for: artist, resolution: 320),
				largeUrl: artistPhotos.url(for: artist, resolution: 750),
				title: artist.name
			)
		} info: {
			EmptyView()
		} actions: {
			FavoriteButton(isFavorite: favoritesState.contains(artist: artist)) {
				await favoritesState.addArtist(artistId: artist.id)
			} remove: {
				await favoritesState.removeArtist(artistId: artist.id)
			}
			#if canImport(AppKit)
			Button("Artist Bio", systemImage: "info.circle") {
				let controller = ResizableWindowControllerFactory.create(rootView:
					ArtistBioView(session: session, artist: artist)
						.environment(viewState)
				)
				controller.window?.title = "Bio – \(artist.name)"
				controller.showWindow(nil)
			}
			.help("Artist Bio")
			#endif
			if let url = artist.url {
				ShareLink(item: url.tidalShareUrl, preview: SharePreview(artist.name))
					.help("Share")
			}
		}
		.task(id: artist.id) {
			await artistPhotos.load(for: artist)
		}
	}
	
	private var topTrackSection: some View {
		VStack(alignment: .leading, spacing: 4) {
			SectionHeader(
				title: "Top Tracks",
				actionTitle: showsAllTopTracks ? "Show Less" : "Show All",
				action: topTracks.count > shortTopTrackCount ? { showsAllTopTracks.toggle() } : nil
			)
			.padding(.horizontal, PAGEPADDING)
			TrackList(tracks: showsAllTopTracks ? topTracks : Array(topTracks.prefix(shortTopTrackCount)),
					  showCover: true, showAlbumTrackNumber: false,
					  showArtist: true, showAlbum: true, playlist: nil,
					  session: session, player: player)
		}
	}
	
	private var bottomSection: some View {
		VStack(alignment: .leading, spacing: 20) {
			Picker("Releases", selection: $bottomSectionType) {
				Text("Albums (\(albums.count))").tag(BottomSectionType.albums)
				Text("EPs & Singles (\(epsAndSingles.count))").tag(BottomSectionType.epsAndSingles)
				Text("Appearances (\(appearances.count))").tag(BottomSectionType.appearances)
				Text("Videos (\(videos.count))").tag(BottomSectionType.videos)
			}
			.pickerStyle(.segmented)
			.labelsHidden()
			
			switch bottomSectionType {
			case .albums:
				AlbumGrid(albums: albums, showArtists: false, showReleaseDate: true, session: session, player: player)
			case .epsAndSingles:
				AlbumGrid(albums: epsAndSingles, showArtists: false, showReleaseDate: true, session: session, player: player)
			case .appearances:
				AlbumGrid(albums: appearances, showArtists: false, showReleaseDate: true, session: session, player: player)
			case .videos:
				VideoGrid(videos: videos, showArtists: false, session: session, player: player)
			}
		}
	}
}
