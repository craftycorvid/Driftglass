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
		async let ownAlbums = ownAlbums(artistId: artist.id)
		async let epsAndSingles = epsAndSingles(artistId: artist.id)
		async let appearances = appearances(artistId: artist.id)
		async let videos = session.artistVideos(artistId: artist.id)
		async let playlists = session.artistPlaylists(artistId: artist.id)
		async let fansAlsoLike = fansAlsoLike(artistId: artist.id)
		
		let (loadedTracks, loadedAlbums, loadedVideos) = await (tracks, ownAlbums, videos)
		// What couldn't be loaded stays as it was in the cache
		view.tracks = loadedTracks ?? view.tracks
		view.albums = loadedAlbums?.albums ?? view.albums
		view.albumsLive = loadedAlbums?.live ?? view.albumsLive
		view.albumsCompilations = loadedAlbums?.compilations ?? view.albumsCompilations
		view.videos = loadedVideos ?? view.videos
		view.albumsEpsAndSingles = await epsAndSingles ?? view.albumsEpsAndSingles
		view.playlists = await playlists ?? view.playlists
		view.artists = await fansAlsoLike ?? view.artists
		
		// Hundreds of appearances take a few seconds, and they're at the end of the page
		guard !Task.isCancelled else { return }
		replaceCurrentView(with: view)
		view.albumsAppearances = await appearances ?? view.albumsAppearances
		
		guard !Task.isCancelled else { return }
		if loadedTracks != nil && loadedAlbums != nil && loadedVideos != nil {
			view.loadingState = .successful
			cache.artistTopTracks[artist.id] = view.tracks
			cache.artistAlbums[artist.id] = view.albums
			cache.artistAlbumsEpsAndSingles[artist.id] = view.albumsEpsAndSingles
			cache.artistAlbumsLive[artist.id] = view.albumsLive
			cache.artistAlbumsCompilations[artist.id] = view.albumsCompilations
			cache.artistAlbumsAppearances[artist.id] = view.albumsAppearances
			cache.artistPlaylists[artist.id] = view.playlists
			cache.artistFansAlsoLike[artist.id] = view.artists
			cache.artistVideos[artist.id] = view.videos
			cache.didStore(.artist(artist.id))
		} else {
			view.loadingState = .error
		}
		replaceCurrentView(with: view)
	}
	
	// Tidal's lists for the artist's page have one version of each release, usually the explicit one in the best quality. The album's page leads to the others.
	// If they can't be loaded, there are older lists with all versions.
	
	private func ownAlbums(artistId: Int) async -> (albums: [Album], live: [Album], compilations: [Album])? {
		async let pageAlbums = session.artistPageAlbums(artistId: artistId)
		async let pageLive = session.artistLiveAlbums(artistId: artistId)
		async let pageCompilations = session.artistCompilations(artistId: artistId)
		let (albums, live, compilations) = await (pageAlbums, pageLive, pageCompilations)
		if let albums, let live, let compilations {
			return (albums, live, compilations)
		}
		
		// The older list has them all in one. What can't be sorted stays among the albums.
		guard let allAlbums = await session.artistAlbums(artistId: artistId) else { return nil }
		let allLive = allAlbums.versions(of: live ?? [])
		let allCompilations = allAlbums.versions(of: compilations ?? [])
		let sorted = Set((allLive + allCompilations).map(\.id))
		return (allAlbums.filter { !sorted.contains($0.id) }, allLive, allCompilations)
	}
	
	private func epsAndSingles(artistId: Int) async -> [Album]? {
		if let albums = await session.artistPageEpsAndSingles(artistId: artistId) {
			return albums
		}
		return await session.artistAlbums(artistId: artistId, filter: .epsAndSingles)
	}
	
	private func appearances(artistId: Int) async -> [Album]? {
		if let albums = await session.artistPageAppearances(artistId: artistId) {
			return albums
		}
		return await session.artistAlbums(artistId: artistId, filter: .appearances)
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
