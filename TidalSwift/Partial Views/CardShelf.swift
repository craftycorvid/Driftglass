//
//  CardShelf.swift
//  TidalSwift
//
//  Copyright © 2026 Melvin Gundlach. All rights reserved.
//

import SwiftUI

/// A row of `GridCard`s, which scrolls to the side
struct CardShelf<Item: Identifiable, Card: View>: View {
	/// Tells it apart from the other rows of the page
	let id: String
	let items: [Item]
	/// Tells which cards are completely visible, whenever that changes
	var onScroll: (Range<Int>) -> Void = { _ in }
	@ViewBuilder let card: (Item) -> Card
	
	private let coordinateSpace = "CardShelf"
	
	var body: some View {
		PageScrollView(axis: .horizontal, id: id) {
			LazyHStack(alignment: .top, spacing: CardShelfLayout.spacing) {
				ForEach(items) { item in
					card(item)
						.frame(width: CardShelfLayout.cardWidth)
				}
			}
			.onGeometryChange(for: Range<Int>.self) { [count = items.count, coordinateSpace] proxy in
				CardShelfLayout.visibleCards(in: proxy.bounds(of: .named(coordinateSpace)), count: count)
			} action: { visibleCards in
				onScroll(visibleCards)
			}
		}
		.contentMargins(.horizontal, PAGEPADDING, for: .scrollContent)
		.scrollIndicators(.never)
		.coordinateSpace(.named(coordinateSpace))
	}
}

nonisolated private enum CardShelfLayout {
	static let cardWidth: CGFloat = 160
	static let spacing: CGFloat = 20
	
	/// The width at which nothing has to scroll
	static func width(count: Int) -> CGFloat {
		CGFloat(count) * (cardWidth + spacing) - spacing
	}
	
	/// The cards that aren't cut off by the bounds, which start at the first card
	static func visibleCards(in bounds: CGRect?, count: Int) -> Range<Int> {
		guard let bounds else { return 0..<count }
		// Scrolling can end a fraction of a point off
		let tolerance: CGFloat = 1
		let first = ((bounds.minX - tolerance) / (cardWidth + spacing)).rounded(.up)
		let end = ((bounds.maxX + tolerance + spacing) / (cardWidth + spacing)).rounded(.down)
		let lowerBound = min(max(Int(first), 0), count)
		return lowerBound..<min(max(Int(end), lowerBound), count)
	}
}

/// A titled shelf, which can be opened to a grid of all its cards if they don't fit. Without items, there's nothing.
struct CardShelfSection<Item: Identifiable, Card: View>: View {
	let title: String
	/// Only needed if the page can have sections with the same title
	var id: String?
	let items: [Item]
	/// Whether there are more items, which can be added once all are shown
	var hasMore = false
	@ViewBuilder let card: (Item) -> Card
	
	/// Nil until it's known
	@State private var width: CGFloat?
	@State private var visibleCards = 0..<0
	@Environment(PageState.self) private var page
	@Environment(\.isCompact) private var isCompact
	@Environment(\.accessibilityReduceMotion) private var reduceMotion
	
	private let columns = [GridItem(.adaptive(minimum: CardShelfLayout.cardWidth, maximum: CardShelfLayout.cardWidth), spacing: CardShelfLayout.spacing, alignment: .top)]
	
	private var sectionId: String {
		id ?? title
	}
	
	private var showsAll: Bool {
		page.isExpanded(sectionId)
	}
	
	private var needsMoreSpace: Bool {
		guard let width else { return false }
		return CardShelfLayout.width(count: items.count) + 2 * PAGEPADDING > width
	}
	
	private var canShowAll: Bool {
		hasMore || needsMoreSpace
	}
	
	var body: some View {
		if !items.isEmpty {
			ScrollViewReader { scrollView in
				VStack(alignment: .leading, spacing: 8) {
					SectionHeader(
						title: title,
						actionTitle: showsAll ? "Show Less" : "Show All",
						action: canShowAll ? { page.toggle(sectionId) } : nil,
						controls: {
							// A finger can scroll the row itself
							if needsMoreSpace && !showsAll && !isCompact {
								scrollButtons(scrollView)
							}
						}
					)
					.frame(minHeight: 26)
					.padding(.horizontal, PAGEPADDING)
					// Until the width is known, an open section is as high as it was, so the page can start where it was left
					if showsAll && (canShowAll || width == nil) {
						LazyVGrid(columns: columns, alignment: .leading, spacing: 24) {
							ForEach(items) { item in
								card(item)
							}
						}
						.padding(.horizontal, PAGEPADDING)
					} else {
						CardShelf(id: sectionId, items: items, onScroll: { visibleCards = $0 }, card: card)
					}
				}
				.onGeometryChange(for: CGFloat.self) { proxy in
					proxy.size.width
				} action: { width in
					self.width = width
				}
			}
		}
	}
	
	private func scrollButtons(_ scrollView: ScrollViewProxy) -> some View {
		HStack(spacing: 2) {
			Button("Scroll Left", systemImage: "chevron.left") {
				scroll(scrollView, to: visibleCards.lowerBound - max(visibleCards.count, 1))
			}
			.disabled(visibleCards.lowerBound <= 0)
			.help("Scroll Left")
			Button("Scroll Right", systemImage: "chevron.right") {
				scroll(scrollView, to: max(visibleCards.upperBound, visibleCards.lowerBound + 1))
			}
			.disabled(visibleCards.upperBound >= items.count)
			.help("Scroll Right")
		}
		.buttonStyle(.icon(size: 26))
	}
	
	/// Makes the card the first one in the row, or shows the end of the row if there aren't enough cards after it.
	/// This isn't done with `scrollPosition(id:)`, which can ignore changes after a card that couldn't become the first one.
	private func scroll(_ scrollView: ScrollViewProxy, to index: Int) {
		withAnimation(reduceMotion ? nil : .easeInOut(duration: 0.35)) {
			if index + visibleCards.count < items.count {
				scrollView.scrollTo(items[max(index, 0)].id, anchor: .leading)
			} else {
				scrollView.scrollTo(items[items.count - 1].id, anchor: .trailing)
			}
		}
	}
}
