//
//  View+PageTitle.swift
//  TidalSwift
//
//  Copyright © 2026 Melvin Gundlach. All rights reserved.
//

import SwiftUI

extension View {
	/// The page's title in the toolbar, with a subtitle where the platform shows one
	/// - Parameter isInHeader: Whether the page itself starts with the title. An iPhone has no space to show it twice.
	func pageTitle(_ title: String, subtitle: String = "", isInHeader: Bool = false) -> some View {
		navigationTitle(title)
			#if os(macOS)
			.navigationSubtitle(subtitle)
			#elseif os(iOS)
			.modifier(HeaderTitle(isInHeader: isInHeader))
			#endif
	}
}

#if os(iOS)
/// Leaves the title out of the toolbar, but the back button of the next page still has it
private struct HeaderTitle: ViewModifier {
	let isInHeader: Bool
	
	@Environment(\.isCompact) private var isCompact
	
	private var removedItem: ToolbarDefaultItemKind? {
		guard isCompact, isInHeader, #available(iOS 18.0, *) else { return nil }
		return .title
	}
	
	func body(content: Content) -> some View {
		content
			.navigationBarTitleDisplayMode(isCompact && isInHeader ? .inline : .automatic)
			.toolbar(removing: removedItem)
	}
}
#endif
