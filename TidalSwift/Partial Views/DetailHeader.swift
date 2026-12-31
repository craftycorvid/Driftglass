//
//  DetailHeader.swift
//  TidalSwift
//
//  Copyright © 2026 Melvin Gundlach. All rights reserved.
//

import SwiftUI

/// The top of an album, artist, playlist or mix page
struct DetailHeader<Cover: View, Info: View, Actions: View>: View {
	let title: String
	var isRound = false
	@ViewBuilder let cover: Cover
	/// The lines below the title
	@ViewBuilder let info: Info
	@ViewBuilder let actions: Actions
	
	@Environment(\.isCompact) private var isCompact
	
	var body: some View {
		if isCompact {
			VStack(spacing: 16) {
				cover(size: 220)
				details(alignment: .center)
					.multilineTextAlignment(.center)
			}
			.frame(maxWidth: .infinity)
			.padding(PAGEPADDING)
		} else {
			HStack(alignment: .center, spacing: 24) {
				cover(size: 180)
				details(alignment: .leading)
				Spacer(minLength: 0)
			}
			.padding(PAGEPADDING)
		}
	}
	
	private func cover(size: CGFloat) -> some View {
		cover
			.frame(width: size, height: size)
			.clipShape(isRound ? AnyShape(.circle) : AnyShape(.rect(cornerRadius: CORNERRADIUS)))
	}
	
	private func details(alignment: HorizontalAlignment) -> some View {
		VStack(alignment: alignment, spacing: 4) {
			Text(title)
				.font(isCompact ? .title.bold() : .largeTitle.bold())
				.lineLimit(2)
				.help(title)
				.accessibilityAddTraits(.isHeader)
			info
			HStack(spacing: 8) {
				actions
			}
			.labelStyle(.iconOnly)
			.buttonStyle(.bordered)
			.buttonBorderShape(.circle)
			.controlSize(.large)
			.padding(.top, 8)
		}
	}
}

/// Adds to the offline content or removes from it
struct OfflineButton: View {
	let isOffline: Bool
	var isWorking = false
	let toggle: () -> Void
	
	var body: some View {
		Button("Available Offline", systemImage: isOffline || isWorking ? "arrow.down.circle.fill" : "arrow.down.circle", action: toggle)
			.disabled(isWorking)
			.accessibilityAddTraits(isOffline ? .isSelected : [])
			.help(isOffline ? "Remove from Offline" : "Make Available Offline")
	}
}
