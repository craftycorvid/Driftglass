//
//  QualityBadge.swift
//  TidalSwift
//
//  Copyright © 2026 Melvin Gundlach. All rights reserved.
//

import SwiftUI

/// The name of an audio quality in a colored capsule
struct QualityBadge: View {
	let quality: String
	/// Shown behind the quality, for a track that's available in a higher one
	var maximum: String?
	/// Fits into a line of text
	var isSmall = false
	
	var body: some View {
		HStack(spacing: isSmall ? 3 : 5) {
			Text(quality)
				.fontWeight(.semibold)
			if let maximum {
				Text(maximum)
					.opacity(0.75)
			}
		}
		.font(isSmall ? .caption2 : .caption)
		.lineLimit(1)
		.foregroundStyle(Color.qualityForeground)
		.padding(.horizontal, isSmall ? 7 : 12)
		.padding(.vertical, isSmall ? 1.5 : 0)
		.frame(height: isSmall ? nil : 28)
		.background(Color.qualityBackground, in: .capsule)
		.accessibilityElement()
		.accessibilityLabel("Audio Quality")
		.accessibilityValue(maximum.map { "\(quality), up to \($0)" } ?? quality)
	}
}
