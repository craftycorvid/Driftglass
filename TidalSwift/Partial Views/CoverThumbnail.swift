//
//  CoverThumbnail.swift
//  TidalSwift
//
//  Copyright © 2026 Melvin Gundlach. All rights reserved.
//

import SwiftUI

/// A small square cover for rows
struct CoverThumbnail: View {
	let url: URL?
	let size: CGFloat
	var cornerRadius: CGFloat = SMALLCORNERRADIUS
	
	var body: some View {
		Group {
			if let url {
				AsyncImage(url: url)
					.aspectRatio(contentMode: .fill)
			} else {
				Rectangle()
					.fill(.quaternary)
			}
		}
		.frame(width: size, height: size)
		.clipShape(.rect(cornerRadius: cornerRadius))
		.accessibilityHidden(true)
	}
}
