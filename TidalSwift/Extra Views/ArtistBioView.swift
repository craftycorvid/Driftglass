//
//  ArtistBio.swift
//  TidalSwift
//
//  Created by Melvin Gundlach on 06.10.19.
//  Copyright © 2019 Melvin Gundlach. All rights reserved.
//

import SwiftUI
import TidalSwiftLib
import OSLog

private let logger = Logger(category: "ArtistBioView")

struct ArtistBioView: View {
	let session: Session
	let artist: Artist
	
	@State private var bio: ArtistBio?
	@State private var loadingState: LoadingState = .loading
	
	var body: some View {
		VStack(alignment: .leading, spacing: 24) {
			InfoSheetTitle(title: artist.name)
			if let bio {
				VStack(alignment: .leading, spacing: 12) {
					Text("About")
						.font(.title2.bold())
						.accessibilityAddTraits(.isHeader)
					Text(bio.text)
						.lineSpacing(3)
					Text("\(bio.source) – Last Updated: \(bio.lastUpdatedString)")
						.font(.callout)
						.foregroundStyle(.secondaryText)
				}
				.contextMenu {
					Button {
						logger.debug("Copy Artist Bio")
						Pasteboard.copy(string: bio.text)
					} label: {
						Text("Copy")
					}
				}
			} else if loadingState == .loading {
				FullscreenLoadingSpinner(.loading)
			} else {
				Text("No Bio available")
					.foregroundStyle(.secondaryText)
			}
		}
		.task(id: artist.id) {
			let t = await artist.bio(session: session)
			if let t {
				bio = t
				loadingState = .successful
			} else {
				loadingState = .error
			}
		}
	}
}
