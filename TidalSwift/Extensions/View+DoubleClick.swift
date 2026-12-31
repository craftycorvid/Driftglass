//
//  View+DoubleClick.swift
//  TidalSwift
//
//  Copyright © 2026 Melvin Gundlach. All rights reserved.
//

import SwiftUI

extension View {
	/// For cards that also open with a single click. On an iPhone they only do that, right away, as they'd have to wait for a second tap otherwise.
	func onDoubleClick(perform action: @escaping () -> Void) -> some View {
		modifier(DoubleClick(action: action))
	}
}

private struct DoubleClick: ViewModifier {
	let action: () -> Void
	
	@Environment(\.isCompact) private var isCompact
	
	func body(content: Content) -> some View {
		if isCompact {
			content
		} else {
			content
				.onTapGesture(count: 2, perform: action)
		}
	}
}
