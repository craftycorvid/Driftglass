//
//  GridCard.swift
//  TidalSwift
//
//  Copyright © 2026 Melvin Gundlach. All rights reserved.
//

import SwiftUI

extension [GridItem] {
	/// Columns for `GridCard`s, which share the available width
	static func cards(isCompact: Bool) -> [GridItem] {
		// Leaves space for two on any iPhone
		[GridItem(.adaptive(minimum: isCompact ? 130 : 180), spacing: isCompact ? 16 : 20, alignment: .top)]
	}
}

/// A cover with its title and details below, as wide as the space it's given
struct GridCard<Cover: View, Details: View>: View {
	var aspectRatio: CGFloat = 1
	var isRound = false
	/// Shows a play button on hover. Accessibility needs an action of its own, as the button is hidden from it.
	var play: (() -> Void)?
	@ViewBuilder let cover: Cover
	@ViewBuilder let details: Details
	
	@Environment(\.accessibilityReduceMotion) private var reduceMotion
	@State private var isHovered = false
	
	private var shape: AnyShape {
		isRound ? AnyShape(.circle) : AnyShape(.rect(cornerRadius: CORNERRADIUS))
	}
	
	var body: some View {
		VStack(alignment: .leading, spacing: 8) {
			Color.clear
				.aspectRatio(aspectRatio, contentMode: .fit)
				.overlay {
					cover
				}
				.clipShape(shape)
				.overlay {
					// Keeps dark covers apart from the page
					shape.stroke(.primary.opacity(0.12), lineWidth: 0.5)
				}
				.overlay(alignment: .bottomTrailing) {
					if isHovered, let play {
						Button("Play", systemImage: "play.fill", action: play)
							.buttonStyle(.icon(size: 36))
							.glassSurface(in: .circle)
							.padding(8)
							.accessibilityHidden(true)
							.transition(.opacity)
					}
				}
			VStack(alignment: .leading, spacing: 2) {
				details
			}
			.lineLimit(1)
		}
		.contentShape(.rect)
		.onHover { hovering in
			withAnimation(reduceMotion ? nil : .easeInOut(duration: 0.15)) {
				isHovered = hovering
			}
		}
	}
}

/// Stands in for a missing cover
struct CoverPlaceholder: View {
	let title: String
	
	var body: some View {
		Rectangle()
			.fill(.quaternary)
			.overlay {
				Text(title)
					.multilineTextAlignment(.center)
					.lineLimit(5)
					.padding(8)
			}
	}
}

/// Marks a cover as available offline
struct OfflineBadge: View {
	var body: some View {
		Image(systemName: "arrow.down.circle.fill")
			.font(.title2)
			.foregroundStyle(.white)
			.shadow(radius: 3)
			.padding(8)
			.accessibilityLabel("Available Offline")
	}
}
