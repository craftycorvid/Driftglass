//
//  ArtistContextMenu.swift
//  TidalSwift
//
//  Created by Melvin Gundlach on 01.08.20.
//  Copyright © 2020 Melvin Gundlach. All rights reserved.
//

import SwiftUI
import TidalSwiftLib
import OSLog

private let logger = Logger(category: "ArtistContextMenu")

struct ArtistContextMenu: View {
	let artist: Artist
	let session: Session
	let player: Player
	
	@Environment(ViewState.self) private var viewState
	@Environment(Offline.self) private var offline
	@Environment(FavoritesState.self) private var favoritesState
	@Environment(\.handleError) private var handleError
	
	var body: some View {
		Group {
			Button {
				player.add(artist: artist, .now)
			} label: {
				Text("Add Now")
			}
			Button {
				player.add(artist: artist, .next)
			} label: {
				Text("Add Next")
			}
			Button {
				player.add(artist: artist, .last)
			} label: {
				Text("Add Last")
			}
			Divider()
			Group {
				if favoritesState.contains(artist: artist) {
					Button {
						handleError.task {
							logger.debug("Remove from Favorites")
							if try await favoritesState.removeArtist(artistId: artist.id) {
								viewState.refreshCurrentView(ifShowing: .favoriteArtists)
							}
						}
					} label: {
						Text("Remove from My Collection")
					}
				} else {
					Button {
						handleError.task {
							logger.debug("Add to Favorites")
							try await favoritesState.addArtist(artistId: artist.id)
						}
					} label: {
						Text("Add to My Collection")
					}
				}
			}
			Divider()
			Button {
				logger.debug("Offline")
			} label: {
				Text("Offline")
			}
			Button {
				Task {
					logger.debug("Download all Albums of \(artist.name)")
					await session.helpers.download.downloadAllAlbums(from: artist, options: offline.downloadOptions)
				}
			} label: {
				Text("Download all Albums")
			}
			Divider()
			Group {
				Button {
					Task {
						logger.debug("Radio")
						if let radioTracks = await artist.radio(session: session) {
							player.add(tracks: radioTracks, .now)
						}
					}
				} label: {
					Text("Radio")
				}
				if let pictureUrl = artist.pictureUrl(session: session, resolution: 750) {
					Button {
						logger.debug("Picture")
						viewState.show(.image(pictureUrl, title: artist.name))
					} label: {
						Text("Picture")
					}
				}
				Button {
					logger.debug("Bio")
					viewState.show(.artistBio(artist))
				} label: {
					Text("Bio")
				}
				if let url = artist.url {
					Button {
						logger.debug("Share Artist")
						Pasteboard.copy(string: url.tidalShareUrl.absoluteString)
					} label: {
						Text("Copy URL")
					}
				}
			}
		}
	}
}
