//
//  PlaylistFolderGridItem.swift
//  TidalSwift
//
//  Created by Melvin Gundlach on 30.11.26.
//  Copyright © 2026 Melvin Gundlach. All rights reserved.
//

import SwiftUI
import TidalSwiftLib

struct PlaylistFolderGridItem: View {
	let folder: PlaylistFolder
	
	@Environment(ViewState.self) private var viewState
	
	var body: some View {
		GridCard {
			Rectangle()
				.fill(.quaternary)
				.overlay {
					Image(systemName: "folder.fill")
						.font(.system(size: 60))
						.foregroundStyle(.secondary)
				}
				.accessibilityHidden(true)
		} details: {
			Text(folder.name)
				.fontWeight(.medium)
			if let numberOfItems = folder.numberOfItems {
				Text("\(numberOfItems) \(numberOfItems == 1 ? "Item" : "Items")")
					.font(.callout)
					.foregroundStyle(.secondaryText)
			}
		}
		.help(folder.name)
		.contentShape(Rectangle())
		.onTapGesture(perform: open)
		.accessibilityElement(children: .combine)
		.accessibilityLabel("Folder \(folder.name)")
		.accessibilityAddTraits(.isButton)
		.accessibilityAction(.default, open)
		.contextMenu {
			PlaylistFolderContextMenu(folder: folder)
		}
	}
	
	private func open() {
		viewState.show(folder: folder)
	}
}
