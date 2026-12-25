//
//  TruncatingLineLayout.swift
//  TidalSwift
//
//  Copyright © 2026 Melvin Gundlach. All rights reserved.
//

import SwiftUI

/// Places its subviews next to each other on a single line. If they don't all fit, the last one with enough space is truncated and the rest is hidden, like in a single text.
/// The hidden ones are placed outside, so the result needs to be clipped.
struct TruncatingLineLayout: Layout {
	/// With less space than this, a subview is hidden instead of truncated
	private let minWidth: CGFloat = 24
	
	func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
		let sizes = subviews.map { $0.sizeThatFits(.unspecified) }
		let width = sizes.reduce(0) { $0 + $1.width }
		return CGSize(width: min(width, proposal.width ?? .infinity), height: sizes.map(\.height).max() ?? 0)
	}
	
	func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
		let sizes = subviews.map { $0.sizeThatFits(.unspecified) }
		var x = bounds.minX
		var isFull = false
		for (index, subview) in subviews.enumerated() {
			if isFull {
				subview.place(at: CGPoint(x: bounds.minX, y: bounds.minY - 10_000), proposal: .unspecified)
				continue
			}
			var width = sizes[index].width
			let space = bounds.maxX - x
			// Sums of widths can be off by a rounding error
			if width > space + 0.5 {
				width = space
				isFull = true
			} else if index + 1 < sizes.count, space - width < min(sizes[index + 1].width - 0.5, minWidth) {
				// Truncated as well, to show that there's more
				width -= 1
				isFull = true
			}
			subview.place(at: CGPoint(x: x, y: bounds.minY), proposal: ProposedViewSize(width: width, height: sizes[index].height))
			x += width
		}
	}
}
