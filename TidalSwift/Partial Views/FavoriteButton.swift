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

/// A heart that adds to the favorites or removes from them
struct FavoriteButton: View {
	let isFavorite: Bool
	/// Returns whether Tidal accepted the change
	let add: () async -> Bool
	/// Returns whether Tidal accepted the change
	let remove: () async -> Bool
	
	@Environment(ViewState.self) private var viewState
	
	var body: some View {
		Button("My Collection", systemImage: isFavorite ? "heart.fill" : "heart") {
			Task {
				logger.debug("\(isFavorite ? "Remove from Favorites" : "Add to Favorites")")
				if await (isFavorite ? remove() : add()) {
					viewState.refreshCurrentView()
				}
			}
		}
		.accessibilityAddTraits(isFavorite ? .isSelected : [])
		.help(isFavorite ? "Remove from My Collection" : "Add to My Collection")
	}
}

/// Also keeps the offline favorite tracks in sync
struct TrackFavoriteButton: View {
	let track: Track
	
	@Environment(FavoritesState.self) private var favoritesState
	@Environment(Offline.self) private var offline
	
	var body: some View {
		FavoriteButton(isFavorite: favoritesState.contains(track: track)) {
			await synced(favoritesState.addTrack(trackId: track.id))
		} remove: {
			await synced(favoritesState.removeTrack(trackId: track.id))
		}
		.buttonStyle(.icon())
	}
	
	private func synced(_ success: Bool) -> Bool {
		if success {
			offline.asyncSyncFavoriteTracks()
		}
		return success
	}
}
