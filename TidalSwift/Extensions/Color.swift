//
//  Colors.swift
//  TidalSwift
//
//  Created by Melvin Gundlach on 06.10.19.
//  Copyright © 2019 Melvin Gundlach. All rights reserved.
//

import SwiftUI

// MARK: Playback Progress Bar

extension Color {
	static func playbackProgressBarForeground(for colorScheme: ColorScheme) -> Color {
		if colorScheme == .light {
			return .black
		} else {
			return .white
		}
	}
	
	static func playbackProgressBarBackground(for colorScheme: ColorScheme) -> Color {
		if colorScheme == .light {
			return .secondary
		} else {
			return .secondary
		}
	}
}


// MARK: - Secondary Text

extension ShapeStyle where Self == SecondaryTextStyle {
	/// For text next to something more important. The system's `.secondary` is hard to read, with a contrast of only about 3:1 on glass.
	static var secondaryText: SecondaryTextStyle { .init() }
}

struct SecondaryTextStyle: ShapeStyle {
	func resolve(in environment: EnvironmentValues) -> AnyShapeStyle {
		environment.isDimmed || !environment.isEnabled ? AnyShapeStyle(.secondary) : AnyShapeStyle(.primary.opacity(0.7))
	}
}

nonisolated private extension EnvironmentValues {
	@Entry var isDimmed = false
}

extension View {
	/// For something that can't be played. Its secondary text gets the same color, as it would be brighter than the title otherwise.
	func dimmed(_ isDimmed: Bool) -> some View {
		foregroundStyle(isDimmed ? .secondary : .primary)
			.environment(\.isDimmed, isDimmed)
	}
}

// MARK: - SF Symbols: Colorizing Images

extension View {
	func secondaryIconColor() -> some View {
		self.opacity(0.7)
	}
}

// MARK: - Color from Hex

extension Color {
	public init?(hex: String) {
		let r, g, b, a: Double
		
		if hex.hasPrefix("#") {
			let start = hex.index(hex.startIndex, offsetBy: 1)
			let hexColor = String(hex[start...])
			
			if hexColor.count == 8 {
				let scanner = Scanner(string: hexColor)
				var hexNumber: UInt64 = 0
				
				if scanner.scanHexInt64(&hexNumber) {
					r = Double((hexNumber & 0xff000000) >> 24) / 255
					g = Double((hexNumber & 0x00ff0000) >> 16) / 255
					b = Double((hexNumber & 0x0000ff00) >> 8) / 255
					a = Double(hexNumber & 0x000000ff) / 255
					
					self.init(red: r, green: g, blue: b, opacity: a)
					return
				}
			} else if hexColor.count == 6 {
				let scanner = Scanner(string: hexColor)
				var hexNumber: UInt64 = 0
				
				if scanner.scanHexInt64(&hexNumber) {
					r = Double((hexNumber & 0xff0000) >> 16) / 255
					g = Double((hexNumber & 0x00ff00) >> 8) / 255
					b = Double(hexNumber & 0x0000ff) / 255
					
					self.init(red: r, green: g, blue: b)
					return
				}
			}
		}
		
		return nil
	}
}
