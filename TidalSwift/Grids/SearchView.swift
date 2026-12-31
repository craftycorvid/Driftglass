//
//  SearchView.swift
//  TidalSwift
//
//  Created by Melvin Gundlach on 05.09.19.
//  Copyright © 2019 Melvin Gundlach. All rights reserved.
//

import SwiftUI
import TidalSwiftLib
import OSLog

private let logger = Logger(category: "SearchView")

enum SearchCategory: String, CaseIterable {
	case topResults = "Top Results"
	case artists = "Artists"
	case albums = "Albums"
	case tracks = "Tracks"
	case playlists = "Playlists"
	case videos = "Videos"
}

struct SearchView: View {
	let session: Session
	let player: Player
	
	@Environment(ViewState.self) private var viewState
	@Environment(PageState.self) private var page
	@Environment(\.isCompact) private var isCompact
	
	init(session: Session, player: Player) {
		logger.debug("init SearchView")
		self.session = session
		self.player = player
	}
	
	var body: some View {
		PageScrollView {
			VStack(alignment: .leading, spacing: 0) {
				if !isCompact {
					categoryPicker
				} else if page.view.searchResponse != nil {
					categoryButtons
				}
				
				if let response = page.view.searchResponse {
					if response.isEmpty(in: viewState.searchCategory) {
						ContentUnavailableView("No Results", systemImage: "magnifyingglass")
							.frame(maxWidth: .infinity)
							.padding(.top, 100)
					} else {
						results(response)
					}
				} else if isCompact {
					missingResults
				}
			}
			.frame(maxWidth: .infinity, alignment: .leading)
			.padding(.bottom, PAGEPADDING)
		}
		.pageTitle("Search")
	}
	
	private var categoryPicker: some View {
		@Bindable var viewState = viewState
		
		return Picker("Category", selection: $viewState.searchCategory) {
			ForEach(SearchCategory.allCases, id: \.self) { category in
				Text(category.rawValue).tag(category)
			}
		}
		.pickerStyle(.segmented)
		.labelsHidden()
		.fixedSize()
		.padding(PAGEPADDING)
	}
	
	/// The picker is too wide for an iPhone, so these scroll to the side
	private var categoryButtons: some View {
		ScrollView(.horizontal) {
			HStack(spacing: 8) {
				ForEach(SearchCategory.allCases, id: \.self) { category in
					let isSelected = category == viewState.searchCategory
					Button(category.rawValue) {
						viewState.searchCategory = category
					}
					.tint(isSelected ? .accentColor : .secondary)
					.accessibilityAddTraits(isSelected ? .isSelected : [])
				}
			}
			.buttonStyle(.bordered)
			.buttonBorderShape(.capsule)
			.padding(.horizontal, PAGEPADDING)
		}
		.scrollIndicators(.never)
		.padding(.vertical, 12)
	}
	
	/// The search field hides the toolbar, which shows the loading state elsewhere
	private var missingResults: some View {
		Group {
			switch page.view.loadingState {
			case .loading:
				ProgressView()
			case .successful:
				ContentUnavailableView("Find Music", systemImage: "magnifyingglass", description: Text("Artists, albums, tracks, playlists and videos"))
			case .error:
				ContentUnavailableView {
					Label("Couldn't Search", systemImage: "wifi.exclamationmark")
				} actions: {
					Button("Try Again") {
						viewState.refreshCurrentView()
					}
				}
			}
		}
		.frame(maxWidth: .infinity)
		.padding(.top, 60)
	}
	
	@ViewBuilder
	private func results(_ response: SearchResponse) -> some View {
		switch viewState.searchCategory {
		case .topResults:
			TopSearchResults(response: response, session: session, player: player)
		case .artists:
			ArtistGrid(artists: response.artists, session: session, player: player)
				.padding(.horizontal, PAGEPADDING)
		case .albums:
			AlbumGrid(albums: response.albums, showArtists: true, session: session, player: player)
				.padding(.horizontal, PAGEPADDING)
		case .tracks:
			TrackList(tracks: response.tracks, showCover: true, showAlbumTrackNumber: false,
					  showArtist: true, showAlbum: true, playlist: nil, session: session, player: player)
		case .playlists:
			PlaylistGrid(playlists: response.playlists, session: session, player: player)
				.padding(.horizontal, PAGEPADDING)
		case .videos:
			VideoGrid(videos: response.videos, showArtists: true, session: session, player: player)
				.padding(.horizontal, PAGEPADDING)
		}
	}
}

private extension SearchResponse {
	func isEmpty(in category: SearchCategory) -> Bool {
		switch category {
		case .topResults:
			artists.isEmpty && albums.isEmpty && tracks.isEmpty && playlists.isEmpty && videos.isEmpty
		case .artists: artists.isEmpty
		case .albums: albums.isEmpty
		case .tracks: tracks.isEmpty
		case .playlists: playlists.isEmpty
		case .videos: videos.isEmpty
		}
	}
}

/// The first results of every category
private struct TopSearchResults: View {
	let response: SearchResponse
	let session: Session
	let player: Player
	
	@Environment(ViewState.self) private var viewState
	
	private let trackCount = 4
	private let cardCount = 4
	private let shelfCount = 10
	
	var body: some View {
		VStack(alignment: .leading, spacing: 28) {
			if let artist = response.artists.first {
				ArtistResultCard(artist: artist, session: session, player: player)
					.padding(.horizontal, PAGEPADDING)
			}
			if !response.tracks.isEmpty {
				section(.tracks, isComplete: response.tracks.count <= trackCount) {
					TrackList(tracks: Array(response.tracks.prefix(trackCount)), showCover: true, showAlbumTrackNumber: false,
							  showArtist: true, showAlbum: true, playlist: nil, session: session, player: player)
				}
			}
			if !response.albums.isEmpty {
				section(.albums, isComplete: response.albums.count <= cardCount) {
					LazyVGrid(columns: [GridItem(.adaptive(minimum: 260), spacing: 12)], spacing: 12) {
						ForEach(response.albums.prefix(cardCount)) { album in
							AlbumResultCard(album: album, session: session, player: player)
						}
					}
					.padding(.horizontal, PAGEPADDING)
				}
			}
			if response.artists.count > 1 {
				section(.artists, isComplete: response.artists.count <= shelfCount) {
					CardShelf(id: SearchCategory.artists.rawValue, items: Array(response.artists.prefix(shelfCount))) { artist in
						ArtistGridItem(artist: artist, session: session, player: player)
					}
				}
			}
			if !response.playlists.isEmpty {
				section(.playlists, isComplete: response.playlists.count <= shelfCount) {
					CardShelf(id: SearchCategory.playlists.rawValue, items: Array(response.playlists.prefix(shelfCount))) { playlist in
						PlaylistGridItem(playlist: playlist, session: session, player: player)
					}
				}
			}
			if !response.videos.isEmpty {
				section(.videos, isComplete: response.videos.count <= shelfCount) {
					CardShelf(id: SearchCategory.videos.rawValue, items: Array(response.videos.prefix(shelfCount))) { video in
						VideoGridItem(video: video, showArtist: true, session: session, player: player)
					}
				}
			}
		}
	}
	
	private func section(_ category: SearchCategory, isComplete: Bool, @ViewBuilder content: () -> some View) -> some View {
		VStack(alignment: .leading, spacing: 8) {
			SectionHeader(title: category.rawValue, action: isComplete ? nil : { viewState.searchCategory = category })
				.padding(.horizontal, PAGEPADDING)
			content()
		}
	}
}

private struct ArtistResultCard: View {
	let artist: Artist
	let session: Session
	let player: Player
	
	@Environment(ViewState.self) private var viewState
	@Environment(FavoritesState.self) private var favoritesState
	@Environment(\.isCompact) private var isCompact
	
	private var pictureSize: CGFloat {
		isCompact ? 72 : 112
	}
	
	var body: some View {
		HStack(spacing: isCompact ? 14 : 20) {
			CoverThumbnail(url: artist.pictureUrl(session: session, resolution: 320), size: pictureSize, cornerRadius: pictureSize / 2)
			VStack(alignment: .leading, spacing: 4) {
				Text("Artist")
					.foregroundStyle(.secondaryText)
				Text(artist.name)
					.font(isCompact ? .title3.bold() : .largeTitle.bold())
					.lineLimit(2)
			}
			Spacer(minLength: 0)
			HStack(spacing: 8) {
				Button("Play", systemImage: "play.fill") {
					player.add(artist: artist, .now)
				}
				.labelStyle(PlayLabelStyle(showsTitle: !isCompact))
				.buttonStyle(.borderedProminent)
				FavoriteButton(isFavorite: favoritesState.contains(artist: artist)) {
					try await favoritesState.addArtist(artistId: artist.id)
				} remove: {
					try await favoritesState.removeArtist(artistId: artist.id)
				}
				.labelStyle(.iconOnly)
				.buttonStyle(.bordered)
			}
			.buttonBorderShape(.capsule)
			.controlSize(.large)
		}
		.padding(16)
		.modifier(ResultCard(cornerRadius: 20) {
			viewState.push(artist: artist)
		})
		.contextMenu {
			ArtistContextMenu(artist: artist, session: session, player: player)
		}
	}
}

private struct PlayLabelStyle: LabelStyle {
	let showsTitle: Bool
	
	func makeBody(configuration: Configuration) -> some View {
		if showsTitle {
			Label(configuration)
		} else {
			Label(configuration)
				.labelStyle(.iconOnly)
		}
	}
}

private struct AlbumResultCard: View {
	let album: Album
	let session: Session
	let player: Player
	
	@Environment(ViewState.self) private var viewState
	
	var body: some View {
		HStack(spacing: 12) {
			CoverThumbnail(url: album.getCoverUrl(session: session, resolution: 320), size: 72, cornerRadius: CORNERRADIUS)
			VStack(alignment: .leading, spacing: 2) {
				HStack(spacing: 4) {
					Text(album.title)
						.fontWeight(.medium)
					if album.hasAttributes {
						album.attributeHStack
							.layoutPriority(1)
					}
				}
				Text(details)
					.font(.callout)
					.foregroundStyle(.secondaryText)
			}
			.lineLimit(1)
			Spacer(minLength: 0)
		}
		.padding(8)
		.onDoubleClick {
			player.add(album: album, .now)
		}
		.modifier(ResultCard(cornerRadius: 14) {
			if album.streamReady ?? false {
				viewState.push(album: album)
			}
		})
		.accessibilityElement(children: .combine)
		.accessibilityAction(named: "Play") {
			player.add(album: album, .now)
		}
		.contextMenu {
			AlbumContextMenu(album: album, session: session, player: player)
		}
	}
	
	/// Like "Artist · 2020"
	private var details: String {
		[
			album.artists?.formArtistString() ?? album.artist?.name,
			album.releaseDate?.formatted(.dateTime.year()),
		]
			.compactMap { $0 }
			.joined(separator: " · ")
	}
}

/// A filled background that opens something on click
private struct ResultCard: ViewModifier {
	let cornerRadius: CGFloat
	let open: () -> Void
	
	@State private var isHovered = false
	
	func body(content: Content) -> some View {
		content
			.background(.primary.opacity(isHovered ? 0.12 : 0.07), in: .rect(cornerRadius: cornerRadius))
			.contentShape(.rect(cornerRadius: cornerRadius))
			.onHover { hovering in
				isHovered = hovering
			}
			.onTapGesture(perform: open)
			.accessibilityAddTraits(.isButton)
			.accessibilityAction(.default, open)
	}
}
