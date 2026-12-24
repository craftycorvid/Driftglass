//
//  View+PageTitle.swift
//  TidalSwift
//
//  Copyright © 2026 Melvin Gundlach. All rights reserved.
//

import SwiftUI

extension View {
	/// The page's title in the toolbar, with a subtitle where the platform shows one
	func pageTitle(_ title: String, subtitle: String = "") -> some View {
		navigationTitle(title)
			#if os(macOS)
			.navigationSubtitle(subtitle)
			#endif
	}
}
