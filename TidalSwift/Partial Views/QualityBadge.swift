//
//  QualityBadge.swift
//  TidalSwift
//
//  Copyright © 2026 Melvin Gundlach. All rights reserved.
//

import SwiftUI
import TidalSwiftLib

/// An audio quality in a colored capsule, which is gold for Max and gray for Low
struct QualityBadge: View {
	/// The name of the quality or its details, like "24-bit 96 kHz"
	let text: String
	/// Nil for Dolby Atmos
	let quality: AudioQuality?
	/// Fits into a line of text
	var isSmall = false
	
	var body: some View {
		Text(text)
			.fontWeight(.semibold)
			.font(isSmall ? .caption2 : .caption)
			.lineLimit(1)
			.foregroundStyle(colors.foreground)
			.padding(.horizontal, isSmall ? 7 : 12)
			.padding(.vertical, isSmall ? 1.5 : 0)
			.frame(height: isSmall ? nil : 28)
			.background(colors.background, in: .capsule)
			.accessibilityElement()
			.accessibilityLabel("Audio Quality")
			.accessibilityValue(text)
	}
	
	private var colors: (foreground: Color, background: Color) {
		switch quality {
		case .max: (.qualityMaxForeground, .qualityMaxBackground)
		case .low, .medium: (.qualityLowForeground, .qualityLowBackground)
		case .high, nil: (.qualityForeground, .qualityBackground)
		}
	}
}
