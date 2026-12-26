//
//  CoverButton.swift
//  TidalSwift
//
//  Copyright © 2026 Melvin Gundlach. All rights reserved.
//

import SwiftUI

/// A cover that opens a larger version in front of the page
struct CoverButton: View {
	let url: URL?
	let largeUrl: URL?
	let title: String
	
	@Environment(ViewState.self) private var viewState
	
	var body: some View {
		if let url {
			let cover = Color.clear
				.overlay {
					AsyncImage(url: url)
						.aspectRatio(contentMode: .fill)
				}
				.clipped()
				.contentShape(.rect)
			if let largeUrl {
				Button {
					viewState.show(.image(largeUrl, title: title))
				} label: {
					cover
						.accessibilityLabel("Show large cover")
						.help("Show large cover")
				}
				.buttonStyle(.plain)
			} else {
				cover
					.accessibilityHidden(true)
			}
		} else {
			CoverPlaceholder(title: title)
				.accessibilityHidden(true)
		}
	}
}
