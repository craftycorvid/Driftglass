//
//  PageState.swift
//  TidalSwift
//
//  Copyright © 2026 Melvin Gundlach. All rights reserved.
//

import Foundation
import TidalSwiftLib

/// How a page on the stack was left, so it looks the same when going back to it. It isn't saved with the stack.
@Observable
final class PageState: Identifiable {
	/// The IDs of the sections showing all of their items
	private var expandedSections: Set<String> = []
	/// All items of the home page's lists that have loaded them, by the ID of their section
	var loadedItems: [String: [PageItem]] = [:]
	/// How far the page and its rows are scrolled, by the ID of their scroll view
	@ObservationIgnored var scrollOffsets: [String: CGFloat] = [:]
	
	func isExpanded(_ section: String) -> Bool {
		expandedSections.contains(section)
	}
	
	func toggle(_ section: String) {
		expandedSections.formSymmetricDifference([section])
	}
}
