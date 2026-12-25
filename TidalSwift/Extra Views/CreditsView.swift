//
//  CreditsView.swift
//  TidalSwift
//
//  Created by Melvin Gundlach on 07.10.19.
//  Copyright © 2019 Melvin Gundlach. All rights reserved.
//

import SwiftUI
import TidalSwiftLib

struct CreditsView: View {
	let session: Session
	var track: Track?
	var album: Album?
	
	@State private var credits: [Credit]?
	@State private var loadingState: LoadingState = .loading
	
	var body: some View {
		VStack(alignment: .leading, spacing: 24) {
			InfoSheetTitle(title: title, subtitle: subtitle)
			VStack(alignment: .leading, spacing: 12) {
				Text("Credits")
					.font(.title2.bold())
					.accessibilityAddTraits(.isHeader)
				if let credits, !credits.isEmpty {
					InfoGrid {
						ForEach(credits) { credit in
							InfoField(label: credit.type) {
								FlowLayout {
									ForEach(Array(credit.contributors.enumerated()), id: \.offset) { i, contributor in
										HStack(alignment: .lastTextBaseline, spacing: 0) {
											ContributorLink(contributor: contributor)
											if i < credit.contributors.count - 1 {
												Text(i == credit.contributors.count - 2 ? " & " : ", ")
											}
										}
									}
								}
							}
						}
					}
				} else if loadingState == .loading {
					FullscreenLoadingSpinner(.loading)
				} else {
					Text("No Credits available")
						.foregroundStyle(.secondaryText)
				}
			}
		}
		.task {
			var t: [Credit]?
			if let track {
				t = await track.getCredits(session: session)
			} else if let album {
				t = await album.credits(session: session)
			}
			
			if let t {
				credits = t
				loadingState = .successful
			} else {
				loadingState = .error
			}
		}
	}
	
	private var title: String {
		if let track {
			track.version.map { "\(track.title) (\($0))" } ?? track.title
		} else {
			album?.title ?? ""
		}
	}
	
	private var subtitle: String? {
		track?.artists.formArtistString() ?? album?.artists?.formArtistString() ?? album?.artist?.name
	}
}

/// A contributor's name, linking to their artist view if they have an ID
private struct ContributorLink: View {
	let contributor: Contributor
	
	@Environment(ViewState.self) private var viewState
	
	var body: some View {
		if let id = contributor.id {
			Button(contributor.name) {
				viewState.infoSheet = nil
				viewState.open(.artist(id: id))
			}
			.buttonStyle(.plainHoverLink)
		} else {
			Text(contributor.name)
		}
	}
}
