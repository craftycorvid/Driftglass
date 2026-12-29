//
//  FavoriteButton.swift
//  TidalSwift
//
//  Copyright © 2026 Melvin Gundlach. All rights reserved.
//

import SwiftUI
import TidalSwiftLib
import OSLog

private let logger = Logger(category: "FavoriteButton")

/// A heart that adds to the favorites or removes from them, and tells if that fails
struct FavoriteButton: View {
	let isFavorite: Bool
	let add: () async throws -> Void
	let remove: () async throws -> Void
	
	@Environment(\.handleError) private var handleError
	
	var body: some View {
		Button("My Collection", systemImage: isFavorite ? "heart.fill" : "heart") {
			handleError.task {
				logger.debug("\(isFavorite ? "Remove from Favorites" : "Add to Favorites")")
				try await (isFavorite ? remove() : add())
			}
		}
		.accessibilityAddTraits(isFavorite ? .isSelected : [])
		.help(isFavorite ? "Remove from My Collection" : "Add to My Collection")
	}
}

/// Also keeps the offline favorite tracks in sync
struct TrackFavoriteButton: View {
	let track: Track
	
	@Environment(ViewState.self) private var viewState
	@Environment(FavoritesState.self) private var favoritesState
	@Environment(Offline.self) private var offline
	
	var body: some View {
		FavoriteButton(isFavorite: favoritesState.contains(track: track)) {
			if try await favoritesState.addTrack(trackId: track.id) {
				didChange()
			}
		} remove: {
			if try await favoritesState.removeTrack(trackId: track.id) {
				didChange()
			}
		}
		.buttonStyle(.icon())
	}
	
	private func didChange() {
		offline.asyncSyncFavoriteTracks()
		viewState.refreshCurrentView(ifShowing: .favoriteTracks)
	}
}
