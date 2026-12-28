//
//  RefreshAlbum.swift
//  TidalSwift
//
//  Created by Melvin Gundlach on 01.08.20.
//  Copyright © 2020 Melvin Gundlach. All rights reserved.
//

import Foundation
import TidalSwiftLib
import OSLog

private let logger = Logger(category: "RefreshAlbum")

extension ViewState {
	func album() {
		guard var view = stack.last else {
			return
		}
		guard let album = stack.last?.album else {
			view.loadingState = .error
			replaceCurrentView(with: view)
			return
		}
		
		view.tracks = cache.albumTracks[album.id] ?? offline.getTracks(for: album)
		view.albums = cache.albumOtherVersions[album.id]
		view.albumsMoreByArtist = cache.albumMoreByArtist[album.id]
		view.albumsRelated = cache.albumRelatedAlbums[album.id]
		view.artists = cache.albumRelatedArtists[album.id]
		view.loadingState = .loading
		replaceCurrentView(with: view)
		
		refreshTask?.cancel()
		refreshTask = Task { [self] in
			await refreshAlbum()
		}
	}
	
	private func refreshAlbum() async {
		guard var view = stack.last else {
			return
		}
		
		guard let album = stack.last?.album else {
			guard !Task.isCancelled else { return }
			view.loadingState = .error
			replaceCurrentView(with: view)
			return
		}
		
		async let otherVersions = session.albumOtherVersions(albumId: album.id)
		async let moreByArtist = session.albumMoreByArtist(albumId: album.id, limit: 50)
		async let relatedAlbums = session.albumRelatedAlbums(albumId: album.id, limit: 50)
		async let relatedArtists = session.albumRelatedArtists(albumId: album.id, limit: 50)
		
		// The album of a track has only a few details, but on the home page also the release date
		if album.releaseDate == nil || (album.artist == nil && album.artists == nil) {
			logger.debug("Album incomplete. Loading complete album: \(album.title)")
			if let tAlbum = await session.album(albumId: album.id) {
				guard !Task.isCancelled else { return }
				view.album = tAlbum
			} else {
				guard !Task.isCancelled else { return }
				view.loadingState = .error
				replaceCurrentView(with: view)
				return
			}
		}
		
		view.tracks = await session.albumTracks(albumId: album.id)
		
		if view.tracks != nil {
			guard !Task.isCancelled else { return }
			view.loadingState = .successful
			cache.albumTracks[album.id] = view.tracks
			cache.didStore(.album(album.id))
		} else {
			view.loadingState = .error
			view.tracks = offline.getTracks(for: album) ?? cache.albumTracks[album.id]
		}
		
		guard !Task.isCancelled else { return }
		replaceCurrentView(with: view)
		
		// These are below the tracks, which don't wait for them
		let (loadedVersions, loadedMore, loadedAlbums, loadedArtists) = await (otherVersions, moreByArtist, relatedAlbums, relatedArtists)
		guard !Task.isCancelled else { return }
		guard loadedVersions != nil || loadedMore != nil || loadedAlbums != nil || loadedArtists != nil else { return }
		// What couldn't be loaded stays as it was in the cache
		view.albums = loadedVersions ?? view.albums
		view.albumsMoreByArtist = loadedMore ?? view.albumsMoreByArtist
		view.albumsRelated = loadedAlbums ?? view.albumsRelated
		view.artists = loadedArtists ?? view.artists
		cache.albumOtherVersions[album.id] = view.albums
		cache.albumMoreByArtist[album.id] = view.albumsMoreByArtist
		cache.albumRelatedAlbums[album.id] = view.albumsRelated
		cache.albumRelatedArtists[album.id] = view.artists
		cache.didStore(.album(album.id))
		replaceCurrentView(with: view)
	}
}
