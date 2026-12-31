//
//  HomeView.swift
//  TidalSwift
//
//  Copyright © 2026 Melvin Gundlach. All rights reserved.
//

import SwiftUI
import TidalSwiftLib

/// Tidal's own home page
struct HomeView: View {
	let session: Session
	let player: Player
	
	@Environment(ViewState.self) private var viewState
	@Environment(PageState.self) private var page
	
	var body: some View {
		@Bindable var viewState = viewState
		
		PageScrollView {
			VStack(alignment: .leading, spacing: 0) {
				Picker("Category", selection: $viewState.homeFeed) {
					ForEach(HomeFeed.allCases, id: \.self) { feed in
						Text(feed.title).tag(feed)
					}
				}
				.pickerStyle(.segmented)
				.labelsHidden()
				.fixedSize()
				.padding(PAGEPADDING)
				
				if let content = viewState.homeContents[viewState.homeFeed] {
					VStack(alignment: .leading, spacing: 28) {
						ForEach(content.modules) { module in
							if module.id == "SHORTCUT_LIST" {
								ShortcutGrid(items: Array(module.items.prefix(6)), session: session, player: player)
							} else {
								HomeSection(id: "\(content.loadDate.timeIntervalSinceReferenceDate) \(module.id)", module: module, session: session, player: player)
							}
						}
					}
					// New content starts with short lists again
					.id(content.loadDate)
				} else {
					Group {
						if page.view.loadingState == .error {
							ContentUnavailableView {
								Label("Couldn't Load Home", systemImage: "wifi.exclamationmark")
							} actions: {
								Button("Try Again") {
									viewState.refreshCurrentView()
								}
							}
						} else {
							ProgressView()
						}
					}
					.frame(maxWidth: .infinity)
					.padding(.top, 100)
				}
			}
			.frame(maxWidth: .infinity, alignment: .leading)
			.padding(.bottom, PAGEPADDING)
		}
		.pageTitle("Home")
		.onChange(of: viewState.homeFeed) {
			viewState.refreshCurrentView()
		}
	}
}

private extension HomeFeed {
	var title: LocalizedStringKey {
		switch self {
		case .forYou:
			"For You"
		case .staffPicks:
			"Staff Picks"
		case .uploads:
			"Uploads"
		}
	}
}

/// A list of the home page, which loads the rest of its items once all are shown
private struct HomeSection: View {
	/// Different after the page has loaded new lists
	let id: String
	let module: HomeFeedModule
	let session: Session
	let player: Player
	
	@Environment(PageState.self) private var page
	@State private var loadingFailed = false
	
	private let shortTrackCount = 5
	
	private var showsAll: Bool {
		page.isExpanded(id)
	}
	
	/// Nil until they're loaded
	private var allItems: [PageItem]? {
		page.loadedItems[id]
	}
	
	/// Tidal shows what "Because you listened to" refers to next to it
	private var title: String {
		let context: String? = switch module.context {
		case let .album(album): album.title
		case let .artist(artist): artist.name
		case let .mix(mix): mix.title
		case let .playlist(playlist): playlist.title
		case let .track(track): track.title
		case let .video(video): video.title
		case nil: nil
		}
		return [module.title, context].compactMap(\.self).joined(separator: " ")
	}
	
	private var items: [PageItem] {
		showsAll ? allItems ?? module.items : module.items
	}
	
	private var isTrackList: Bool {
		module.items.allSatisfy { $0.track != nil }
	}
	
	var body: some View {
		VStack(alignment: .leading, spacing: 12) {
			if isTrackList {
				trackSection
			} else {
				CardShelfSection(title: title, id: id, items: items, hasMore: !module.isComplete) { item in
					ZStack(alignment: .top) {
						cardSpace
						card(item)
					}
				}
			}
			if showsAll && allItems == nil {
				Group {
					if loadingFailed {
						HStack {
							Text("Couldn't load everything")
								.foregroundStyle(.secondaryText)
							Button("Try Again") {
								Task {
									await loadAllItems()
								}
							}
						}
					} else {
						ProgressView()
							.controlSize(.small)
					}
				}
				.frame(maxWidth: .infinity)
				.padding(.horizontal, PAGEPADDING)
			}
		}
		.task(id: showsAll) {
			if showsAll && allItems == nil {
				await loadAllItems()
			}
		}
	}
	
	private var trackSection: some View {
		VStack(alignment: .leading, spacing: 4) {
			SectionHeader(
				title: title,
				actionTitle: showsAll ? "Show Less" : "Show All",
				action: !module.isComplete || module.items.count > shortTrackCount ? { page.toggle(id) } : nil
			)
			.padding(.horizontal, PAGEPADDING)
			TrackList(tracks: Array(items.compactMap(\.track).prefix(showsAll ? items.count : shortTrackCount)),
					  showCover: true, showAlbumTrackNumber: false,
					  showArtist: true, showAlbum: true, playlist: nil,
					  session: session, player: player)
		}
	}
	
	/// Makes all cards of a mixed list as high as the highest one. The row is as high as its first card, which would shrink the covers of higher ones.
	private var cardSpace: some View {
		GridCard {
			Color.clear
		} details: {
			Text(verbatim: " ")
			ForEach(1..<max(module.items.map(\.cardLineCount).max() ?? 1, 1), id: \.self) { _ in
				Text(verbatim: " ")
					.font(.callout)
			}
		}
		.hidden()
	}
	
	@ViewBuilder
	private func card(_ item: PageItem) -> some View {
		switch item {
		case let .album(album):
			AlbumGridItem(album: album, showArtists: true, session: session, player: player)
		case let .artist(artist):
			ArtistGridItem(artist: artist, session: session, player: player)
		case let .mix(mix):
			MixGridItem(mix: mix, session: session, player: player)
		case let .playlist(playlist):
			PlaylistGridItem(playlist: playlist, session: session, player: player)
		case let .track(track):
			TrackGridItem(track: track, session: session, player: player)
		case let .video(video):
			VideoGridItem(video: video, showArtist: true, session: session, player: player)
		}
	}
	
	private func loadAllItems() async {
		loadingFailed = false
		let loadedItems = await session.homeFeedItems(of: module)
		guard !Task.isCancelled else { return }
		guard let loadedItems else {
			loadingFailed = true
			return
		}
		// Tidal can choose others this time, but the ones already shown stay where they are
		var ids = Set<String>()
		page.loadedItems[id] = (module.items + loadedItems).filter { ids.insert($0.id).inserted }
	}
}

private extension PageItem {
	/// The lines of text below the cover
	var cardLineCount: Int {
		switch self {
		case .artist, .playlist: 1
		case .mix, .track, .video: 2
		case .album: 3
		}
	}
}
