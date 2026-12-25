//
//  SectionHeader.swift
//  TidalSwift
//
//  Copyright © 2026 Melvin Gundlach. All rights reserved.
//

import SwiftUI

/// The title of a section within a page, with a button for the rest of its content if there's more
struct SectionHeader: View {
	let title: String
	var actionTitle = "View All"
	var action: (() -> Void)?
	
	var body: some View {
		HStack {
			Text(title)
				.font(.title2.bold())
				.accessibilityAddTraits(.isHeader)
			Spacer()
			if let action {
				Button(actionTitle, action: action)
					.buttonStyle(.borderless)
					.foregroundStyle(.secondaryText)
			}
		}
	}
}
