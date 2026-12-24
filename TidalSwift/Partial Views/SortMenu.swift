//
//  SortMenu.swift
//  TidalSwift
//
//  Copyright © 2026 Melvin Gundlach. All rights reserved.
//

import SwiftUI

/// Chooses how a collection is sorted, for the toolbar
struct SortMenu<Sorting: Hashable>: View {
	struct Option {
		let title: String
		let sorting: Sorting
		
		init(_ title: String, _ sorting: Sorting) {
			self.title = title
			self.sorting = sorting
		}
	}
	
	@Binding var sorting: Sorting
	@Binding var reversed: Bool
	let options: [Option]
	
	var body: some View {
		Menu {
			Picker("Sort By", selection: $sorting) {
				ForEach(options, id: \.sorting) { option in
					Text(option.title).tag(option.sorting)
				}
			}
			.pickerStyle(.inline)
			Divider()
			Toggle("Reverse Order", isOn: $reversed)
		} label: {
			Label(currentTitle, systemImage: reversed ? "arrow.up" : "arrow.down")
				.labelStyle(.titleAndIcon)
		}
		.accessibilityLabel("Sort By")
		.accessibilityValue(currentTitle)
		.help("Sort By")
	}
	
	/// The stored sorting isn't always on offer, like the date added for offline playlists
	private var currentTitle: String {
		options.first { $0.sorting == sorting }?.title ?? "Sort"
	}
}
