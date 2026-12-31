//
//  SidePanelView.swift
//  TidalSwift
//
//  Copyright © 2026 Melvin Gundlach. All rights reserved.
//

import SwiftUI
import TidalSwiftLib

/// What the panel next to the page shows
enum SidePanel {
	case queue
	case lyrics
}

struct SidePanelView: View {
	let panel: SidePanel
	let session: Session
	let player: Player
	
	var body: some View {
		SidePanelContent(panel: panel, session: session, player: player)
			.clipShape(.rect(cornerRadius: 20))
			.glassSurface(in: RoundedRectangle(cornerRadius: 20))
	}
}

struct SidePanelContent: View {
	let panel: SidePanel
	let session: Session
	let player: Player
	
	var body: some View {
		Group {
			switch panel {
			case .queue:
				QueueView(session: session, player: player)
			case .lyrics:
				LyricsView(session: session, player: player)
			}
		}
		.frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
	}
}

/// The title of a side panel, with its buttons and one to close it
struct SidePanelHeader<Actions: View>: View {
	let title: String
	var subtitle: String?
	@ViewBuilder let actions: Actions
	
	@Environment(TidalSwiftAppModel.self) private var appModel
	
	var body: some View {
		HStack(spacing: 0) {
			VStack(alignment: .leading, spacing: 2) {
				Text(title)
					.font(.title2.bold())
					.accessibilityAddTraits(.isHeader)
				if let subtitle {
					Text(subtitle)
						.font(.callout)
						.foregroundStyle(.secondaryText)
				}
			}
			.lineLimit(1)
			Spacer(minLength: 5)
			actions
			Button("Close", systemImage: "xmark") {
				appModel.sidePanel = nil
			}
			.buttonStyle(.icon())
			.help("Close")
		}
		.padding(EdgeInsets(top: 14, leading: 18, bottom: 8, trailing: 10))
	}
}
