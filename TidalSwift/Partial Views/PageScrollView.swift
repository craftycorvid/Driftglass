//
//  PageScrollView.swift
//  TidalSwift
//
//  Copyright © 2026 Melvin Gundlach. All rights reserved.
//

import SwiftUI

/// A scroll view of a page, which is still scrolled as far as before when going back to the page.
/// Before macOS 15 it starts at the beginning again.
struct PageScrollView<Content: View>: View {
	var axis: Axis = .vertical
	/// Tells the rows of a page apart from each other and from the page itself
	var id = "Page"
	@ViewBuilder let content: Content
	
	@Environment(ViewState.self) private var viewState
	@Environment(PageState.self) private var page
	@Environment(\.isCompact) private var isCompact
	
	var body: some View {
		// With a tab bar, the pages below the visible one stay as they are
		if !isCompact, #available(macOS 15.0, iOS 18.0, visionOS 2.0, *) {
			RestoredScrollView(axis: axis, offset: page.scrollOffsets[id] ?? 0) { offset in
				// A page that's just been left loses its content before it disappears, which scrolls it to the start
				if viewState.pages.last === page {
					page.scrollOffsets[id] = offset
				}
			} content: {
				content
			}
		} else {
			ScrollView(axis == .vertical ? .vertical : .horizontal) {
				content
			}
		}
	}
}

@available(macOS 15.0, iOS 18.0, visionOS 2.0, *)
private struct RestoredScrollView<Content: View>: View {
	private let axis: Axis
	private let onScroll: (CGFloat) -> Void
	private let content: Content
	
	@State private var position: ScrollPosition
	
	/// The offset is where it starts, later changes of it have no effect
	init(axis: Axis, offset: CGFloat, onScroll: @escaping (CGFloat) -> Void, @ViewBuilder content: () -> Content) {
		self.axis = axis
		self.onScroll = onScroll
		self.content = content()
		_position = State(initialValue: axis == .vertical ? ScrollPosition(y: offset) : ScrollPosition(x: offset))
	}
	
	var body: some View {
		ScrollView(axis == .vertical ? .vertical : .horizontal) {
			content
		}
		.scrollPosition($position)
		.onScrollGeometryChange(for: CGFloat.self) { [axis] geometry in
			// The position doesn't count the insets, like the one below the toolbar
			switch axis {
			case .vertical:
				geometry.contentOffset.y + geometry.contentInsets.top
			case .horizontal:
				geometry.contentOffset.x + geometry.contentInsets.leading
			}
		} action: { _, offset in
			onScroll(offset)
		}
	}
}
