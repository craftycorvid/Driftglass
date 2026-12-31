//
//  IconButtonStyle.swift
//  TidalSwift
//
//  Copyright © 2026 Melvin Gundlach. All rights reserved.
//

import SwiftUI

extension ButtonStyle where Self == IconButtonStyle {
	/// A symbol with a round background on hover, or always while active
	static func icon(size: CGFloat = 30, isActive: Bool = false) -> IconButtonStyle {
		.init(size: size, isActive: isActive)
	}
}

struct IconButtonStyle: ButtonStyle {
	let size: CGFloat
	let isActive: Bool
	
	func makeBody(configuration: Configuration) -> some View {
		IconButtonLabel(configuration: configuration, size: size, isActive: isActive)
	}
}

private struct IconButtonLabel: View {
	let configuration: ButtonStyleConfiguration
	let size: CGFloat
	let isActive: Bool
	
	@Environment(\.isEnabled) private var isEnabled
	@Environment(\.isCompact) private var isCompact
	@State private var isHovered = false
	
	var body: some View {
		configuration.label
			.labelStyle(.iconOnly)
			.frame(width: size, height: size)
			.background(.primary.opacity(backgroundOpacity), in: .circle)
			// A finger needs more space than a pointer
			.contentShape(Circle().inset(by: isCompact ? min((size - 44) / 2, 0) : 0))
			.opacity(isEnabled ? 1 : 0.4)
			.onHover { hovering in
				isHovered = hovering
			}
	}
	
	private var backgroundOpacity: Double {
		if configuration.isPressed && isEnabled {
			0.2
		} else if isActive {
			0.15
		} else if isHovered && isEnabled {
			0.1
		} else {
			0
		}
	}
}

/// A "…" button that opens the same menu as a right click
struct MoreMenu<Content: View>: View {
	@ViewBuilder let content: Content
	
	var body: some View {
		Menu {
			content
		} label: {
			Label("More", systemImage: "ellipsis")
		}
		.menuStyle(.button)
		.menuIndicator(.hidden)
		.buttonStyle(.icon())
		.fixedSize()
		.help("More")
	}
}
