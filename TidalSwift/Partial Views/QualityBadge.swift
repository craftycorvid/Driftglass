//
//  QualityBadge.swift
//  TidalSwift
//
//  Copyright © 2026 Melvin Gundlach. All rights reserved.
//

import SwiftUI

/// An audio quality in a colored capsule
struct QualityBadge: View {
	/// Its name or its details, like "24-bit / 96 kHz"
	let quality: String
	/// Fits into a line of text
	var isSmall = false
	
	var body: some View {
		Text(quality)
			.fontWeight(.semibold)
			.font(isSmall ? .caption2 : .caption)
			.lineLimit(1)
			.foregroundStyle(Color.qualityForeground)
			.padding(.horizontal, isSmall ? 7 : 12)
			.padding(.vertical, isSmall ? 1.5 : 0)
			.frame(height: isSmall ? nil : 28)
			.background(Color.qualityBackground, in: .capsule)
			.accessibilityElement()
			.accessibilityLabel("Audio Quality")
			.accessibilityValue(quality)
	}
}
