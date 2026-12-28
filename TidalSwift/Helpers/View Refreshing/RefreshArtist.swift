//
//  RefreshArtist.swift
//  TidalSwift
//
//  Created by Melvin Gundlach on 01.08.20.
//  Copyright © 2020 Melvin Gundlach. All rights reserved.
//

import Foundation
import TidalSwiftLib
import OSLog

private let logger = Logger(category: "RefreshArtist")

extension ViewState {
	func artist() {
		guard var view = stack.last else {
			return
		}
		guard let artist = stack.last?.artist else {
			view.loadingState = .error
			replaceCurrentView(with: view)
			return
		}
		
		view.tracks = cache.artistTopTracks[artist.id]
		view.albums = cache.artistAlbums[artist.id]
		view.albumsEpsAndSingles = cache.artistAlbumsEpsAndSingles[artist.id]
		view.albumsLive = cache.artistAlbumsLive[artist.id]
		view.albumsCompilations = cache.artistAlbumsCompilations[artist.id]
		view.albumsAppearances = cache.artistAlbumsAppearances[artist.id]
		view.playlists = cache.artistPlaylists[artist.id]
		view.artists = cache.artistFansAlsoLike[artist.id]
		view.videos = cache.artistVideos[artist.id]
		view.loadingState = .loading
		replaceCurrentView(with: view)
		
		refreshTask?.cancel()
		refreshTask = Task { [self] in
			await refreshArtist()
		}
	}
	
	private func refreshArtist() async {
		guard var view = stack.last else {
			return
		}
		
		guard let artist = stack.last?.artist else {
			guard !Task.isCancelled else { return }
			view.loadingState = .error
			replaceCurrentView(with: view)
			return
		}
		
		if artist.url == nil || artist.pictureUrl(session: session, resolution: 320) == nil {
			logger.debug("Album incomplete. Loading complete Artist: \(artist.name)")
			if let tArtist = await session.artist(artistId: artist.id) {
				guard !Task.isCancelled else { return }
				view.artist = tArtist
				// Shows the picture before the lists are loaded
				replaceCurrentView(with: view)
			} else {
				guard !Task.isCancelled else { return }
				view.loadingState = .error
				replaceCurrentView(with: view)
				return
			}
		}
		
		async let tracks = session.artistTopTracks(artistId: artist.id, limit: 30, offset: 0)
		async let albums = session.artistAlbums(artistId: artist.id)
		async let epsAndSingles = session.artistAlbums(artistId: artist.id, filter: .epsAndSingles)
		async let appearances = session.artistAlbums(artistId: artist.id, filter: .appearances)
		async let videos = session.artistVideos(artistId: artist.id)
		async let liveAlbums = session.artistLiveAlbums(artistId: artist.id)
		async let compilations = session.artistCompilations(artistId: artist.id)
		async let playlists = session.artistPlaylists(artistId: artist.id)
		async let fansAlsoLike = fansAlsoLike(artistId: artist.id)
		
		view.tracks = await tracks
		view.albumsEpsAndSingles = await epsAndSingles
		view.albumsAppearances = await appearances
		view.videos = await videos
		view.playlists = await playlists
		view.artists = await fansAlsoLike
		
		// Without Tidal's lists, they stay among the albums
		let allAlbums = await albums
		let live = allAlbums?.versions(of: await liveAlbums ?? []) ?? []
		let compiled = allAlbums?.versions(of: await compilations ?? []) ?? []
		let sorted = Set((live + compiled).map(\.id))
		view.albumsLive = live
		view.albumsCompilations = compiled
		view.albums = allAlbums?.filter { !sorted.contains($0.id) }
		
		guard !Task.isCancelled else { return }
		if view.tracks != nil && view.albums != nil && view.videos != nil {
			view.loadingState = .successful
			cache.artistTopTracks[artist.id] = view.tracks
			cache.artistAlbums[artist.id] = view.albums
			cache.artistAlbumsLive[artist.id] = view.albumsLive
			cache.artistAlbumsCompilations[artist.id] = view.albumsCompilations
			// These may have failed to load, which shouldn't clear them from the cache
			if let albumsEpsAndSingles = view.albumsEpsAndSingles {
				cache.artistAlbumsEpsAndSingles[artist.id] = albumsEpsAndSingles
			}
			if let albumsAppearances = view.albumsAppearances {
				cache.artistAlbumsAppearances[artist.id] = albumsAppearances
			}
			if let playlists = view.playlists {
				cache.artistPlaylists[artist.id] = playlists
			}
			if let artists = view.artists {
				cache.artistFansAlsoLike[artist.id] = artists
			}
			cache.artistVideos[artist.id] = view.videos
			cache.didStore(.artist(artist.id))
		} else {
			view.tracks = view.tracks ?? cache.artistTopTracks[artist.id]
			if view.albums == nil {
				view.albums = cache.artistAlbums[artist.id]
				// Sorted out of the albums, so they're missing as well
				view.albumsLive = cache.artistAlbumsLive[artist.id]
				view.albumsCompilations = cache.artistAlbumsCompilations[artist.id]
			}
			view.albumsEpsAndSingles = view.albumsEpsAndSingles ?? cache.artistAlbumsEpsAndSingles[artist.id]
			view.albumsAppearances = view.albumsAppearances ?? cache.artistAlbumsAppearances[artist.id]
			view.playlists = view.playlists ?? cache.artistPlaylists[artist.id]
			view.artists = view.artists ?? cache.artistFansAlsoLike[artist.id]
			view.videos = view.videos ?? cache.artistVideos[artist.id]
			view.loadingState = .error
		}
		replaceCurrentView(with: view)
	}
	
	/// Falls back to an older list of Tidal, which has other artists
	private func fansAlsoLike(artistId: Int) async -> [Artist]? {
		if let artists = await session.artistFansAlsoLike(artistId: artistId, limit: 50) {
			return artists
		}
		return await session.artistSimilar(artistId: artistId)
	}
}

private extension [Album] {
	/// All versions of the releases, like the clean and the explicit one. Tidal's lists of live albums and compilations have only one of them.
	func versions(of releases: [Album]) -> [Album] {
		let versions = filter { album in
			releases.contains { $0.id == album.id || ($0.title == album.title && $0.releaseDate == album.releaseDate) }
		}
		let missing = releases.filter { release in
			!contains { $0.id == release.id }
		}
		return versions + missing
	}
}
