//
//  SectionHeader.swift
//  TidalSwift
//
//  Copyright © 2026 Melvin Gundlach. All rights reserved.
//

import SwiftUI

/// The title of a section within a page, with a button for the rest of its content if there's more
struct SectionHeader<Controls: View>: View {
	let title: String
	var actionTitle = "View All"
	var action: (() -> Void)?
	/// Shown in front of the button
	@ViewBuilder let controls: Controls
	
	var body: some View {
		HStack {
			Text(title)
				.font(.title2.bold())
				.accessibilityAddTraits(.isHeader)
			Spacer()
			controls
			if let action {
				Button(actionTitle, action: action)
					.buttonStyle(.borderless)
					.foregroundStyle(.secondaryText)
			}
		}
	}
}

extension SectionHeader where Controls == EmptyView {
	init(title: String, actionTitle: String = "View All", action: (() -> Void)? = nil) {
		self.init(title: title, actionTitle: actionTitle, action: action) {
			EmptyView()
		}
	}
}
