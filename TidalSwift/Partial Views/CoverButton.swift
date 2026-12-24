//
//  CoverButton.swift
//  TidalSwift
//
//  Copyright © 2026 Melvin Gundlach. All rights reserved.
//

import SwiftUI

/// A cover that opens a larger version in a window of its own, where the platform has windows for that
struct CoverButton: View {
	let url: URL?
	let largeUrl: URL?
	let title: String
	
	var body: some View {
		if let url {
			let cover = Color.clear
				.overlay {
					AsyncImage(url: url)
						.aspectRatio(contentMode: .fill)
				}
				.clipped()
				.contentShape(.rect)
			#if canImport(AppKit)
			if let largeUrl {
				Button {
					let controller = ImageWindowController(imageUrl: largeUrl, title: title)
					controller.window?.title = title
					controller.showWindow(nil)
				} label: {
					cover
						.accessibilityLabel("Show cover in new window")
						.help("Show cover in new window")
				}
				.buttonStyle(.plain)
			} else {
				cover
					.accessibilityHidden(true)
			}
			#else
			cover
				.accessibilityHidden(true)
			#endif
		} else {
			CoverPlaceholder(title: title)
				.accessibilityHidden(true)
		}
	}
}
