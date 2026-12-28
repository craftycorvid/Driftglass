//
//  QualityBadge.swift
//  TidalSwift
//
//  Copyright © 2026 Melvin Gundlach. All rights reserved.
//

import SwiftUI

/// An audio quality in a colored capsule, which is gold for Max
struct QualityBadge: View {
	/// Its name or its details, like "24-bit 96 kHz"
	let quality: String
	let isMax: Bool
	/// Fits into a line of text
	var isSmall = false
	
	var body: some View {
		Text(quality)
			.fontWeight(.semibold)
			.font(isSmall ? .caption2 : .caption)
			.lineLimit(1)
			.foregroundStyle(isMax ? Color.qualityMaxForeground : .qualityForeground)
			.padding(.horizontal, isSmall ? 7 : 12)
			.padding(.vertical, isSmall ? 1.5 : 0)
			.frame(height: isSmall ? nil : 28)
			.background(isMax ? Color.qualityMaxBackground : .qualityBackground, in: .capsule)
			.accessibilityElement()
			.accessibilityLabel("Audio Quality")
			.accessibilityValue(quality)
	}
}
