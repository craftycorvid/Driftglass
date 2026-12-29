//
//  ViewState.swift
//  TidalSwift
//
//  Created by Melvin Gundlach on 16.10.19.
//  Copyright © 2019 Melvin Gundlach. All rights reserved.
//

import SwiftUI
import TidalSwiftLib
import OSLog

private let logger = Logger(category: "ViewState")

@Observable
final class ViewState {
	let session: Session
	let offline: Offline
	/// Plays videos opened by a link
	@ObservationIgnored let player: Player
	@ObservationIgnored var cache: ViewCache { didSet { cacheHasUnsavedChanges = true } }
	
	@ObservationIgnored var searchTerm: String = ""
	/// Kept here, so going back to the results shows the same category
	var searchCategory: SearchCategory = .topResults
	/// EPs and singles
	var feedIncludesEps = true { didSet { hasUnsavedChanges = true } }
	var homeFeed: HomeFeed = .forYou
	/// Kept here instead of in the view, so it isn't saved with the history
	var homeContents: [HomeFeed: HomeContent] = [:]
	var stack: [TidalSwiftView] = [] {
		didSet {
			hasUnsavedChanges = true
			if pages.count > stack.count {
				pages.removeLast(pages.count - stack.count)
			}
			while pages.count < stack.count {
				pages.append(PageState())
			}
		}
	}
	/// How the pages on the stack look, in the same order. A page has the same one for as long as it's on the stack.
	@ObservationIgnored private(set) var pages: [PageState] = []
	var history: [TidalSwiftView] = []
	/// The details shown in front of the page
	var infoSheet: InfoSheet?
	@ObservationIgnored var maxHistoryItems: Int = 100
	
	@ObservationIgnored var refreshTask: Task<Void, Never>?
	@ObservationIgnored var lastSearchTerm: String = ""
	
	@ObservationIgnored var hasUnsavedChanges = false
	@ObservationIgnored var cacheHasUnsavedChanges = false
	
	#if canImport(AppKit)
	/// The main window showing this view state, so other windows can bring it forward
	@ObservationIgnored weak var window: NSWindow?
	#endif
	
	init(session: Session, offline: Offline, player: Player, cache: ViewCache) {
		self.session = session
		self.offline = offline
		self.player = player
		self.cache = cache
	}
	
	func push(view: TidalSwiftView) {
		refreshTask?.cancel()
		stack.append(view)
		if view.viewType != .search {
			addToHistory(view)
		}
		refreshCurrentView()
	}
	
	/// Does nothing if the artist is shown already
	func push(artist: Artist) {
		guard stack.last?.viewType != .artist || stack.last?.artist?.id != artist.id else { return }
		let view = TidalSwiftView(viewType: .artist, artist: artist)
		push(view: view)
	}
	
	/// Does nothing if the album is shown already
	func push(album: Album) {
		guard stack.last?.viewType != .album || stack.last?.album?.id != album.id else { return }
		let view = TidalSwiftView(viewType: .album, album: album)
		push(view: view)
	}
	
	func push(playlist: Playlist) {
		let view = TidalSwiftView(viewType: .playlist, playlist: playlist)
		push(view: view)
	}
	
	func push(mix: MixesItem) {
		let view = TidalSwiftView(viewType: .mix, mix: mix)
		push(view: view)
	}
	
	/// Goes back to a folder of the favorite playlists, or to the root for nil, if it's on the stack, and opens it otherwise
	func show(folder: PlaylistFolder?) {
		let index = stack.lastIndex { view in
			if let folder {
				view.viewType == .playlistFolder && view.folder?.id == folder.id
			} else {
				view.viewType == .favoritePlaylists
			}
		}
		if let index {
			refreshTask?.cancel()
			stack.removeLast(stack.count - 1 - index)
			refreshCurrentView()
		} else if let folder {
			push(view: TidalSwiftView(viewType: .playlistFolder, folder: folder))
		} else {
			push(view: TidalSwiftView(viewType: .favoritePlaylists))
		}
	}
	
	/// Opens the details in the main window, also for other windows like the playback history
	func show(_ infoSheet: InfoSheet) {
		self.infoSheet = infoSheet
		#if canImport(AppKit)
		window?.makeKeyAndOrderFront(nil)
		#endif
	}
	
	func pop() {
		stack.removeLast()
		refreshCurrentView()
	}
	
	func clearStack() {
		stack.removeAll()
	}
	
	func addToHistory(_ view: TidalSwiftView) {
		history.addToHistory(view, maxItems: maxHistoryItems)
	}
	
	func clearHistory() {
		logger.debug("Clear History")
		history.removeAll()
		cache = ViewCache()
		homeContents = [:]
	}
	
	func clearEverything() {
		searchTerm = ""
		infoSheet = nil
		clearStack()
		clearHistory()
	}
}
