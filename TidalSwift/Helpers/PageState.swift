//
//  PageState.swift
//  TidalSwift
//
//  Copyright © 2026 Melvin Gundlach. All rights reserved.
//

import Foundation
import TidalSwiftLib

/// A page on the stack, with how it was left, so it looks the same when going back to it. Only what it shows is saved with the stack.
@Observable
final class PageState: Identifiable {
	/// What the page shows. It keeps that after it's been closed, as it's still visible while it moves away.
	var view: TidalSwiftView
	/// The IDs of the sections showing all of their items
	private var expandedSections: Set<String> = []
	/// All items of the home page's lists that have loaded them, by the ID of their section
	var loadedItems: [String: [PageItem]] = [:]
	/// How far the page and its rows are scrolled, by the ID of their scroll view
	@ObservationIgnored var scrollOffsets: [String: CGFloat] = [:]
	
	init(view: TidalSwiftView) {
		self.view = view
	}
	
	func isExpanded(_ section: String) -> Bool {
		expandedSections.contains(section)
	}
	
	func toggle(_ section: String) {
		expandedSections.formSymmetricDifference([section])
	}
}

// For the path of a navigation stack
extension PageState: Hashable {
	nonisolated static func == (lhs: PageState, rhs: PageState) -> Bool {
		lhs === rhs
	}
	
	nonisolated func hash(into hasher: inout Hasher) {
		hasher.combine(ObjectIdentifier(self))
	}
}
