//
//  QueueView.swift
//  TidalSwift
//
//  Created by Melvin Gundlach on 05.09.19.
//  Copyright © 2019 Melvin Gundlach. All rights reserved.
//

import SwiftUI
import TidalSwiftLib

struct QueueView: View {
	unowned let session: Session
	unowned let player: Player
	
	@Environment(QueueInfo.self) private var queueInfo
	@Environment(TidalSwiftAppModel.self) private var appModel
	
	private func calculateTotalTime(for tracks: [Track]) -> Int {
		var result = 0
		for track in tracks {
			result += track.duration
		}
		return result
	}
	
	var body: some View {
		let queue = Array(queueInfo.queue.enumerated())
		let currentIndex = queueInfo.currentIndex
		
		VStack(spacing: 0) {
			SidePanelHeader(title: "Queue", subtitle: summary) {
				Button("Add Queue to Playlist", systemImage: "text.badge.plus", action: appModel.addQueueToPlaylist)
					.buttonStyle(.icon())
					.disabled(queueInfo.queue.isEmpty)
					.help("Add Queue to Playlist")
			}
			if queueInfo.queue.isEmpty {
				ContentUnavailableView("Empty Queue", systemImage: "list.dash")
					.frame(maxHeight: .infinity)
			} else {
				ScrollView {
					LazyVStack(alignment: .leading, spacing: 0) {
						if let track = queueInfo.currentItem {
							CurrentTrackCard(track: track, session: session)
								.modifier(QueueTrackActions(track: track, index: currentIndex, session: session, player: player))
						}
						HStack {
							sectionTitle("Next Up")
							Spacer(minLength: 5)
							Button("Clear") {
								player.clearQueue(leavingCurrent: true)
							}
							.buttonStyle(.borderless)
							.foregroundStyle(.secondaryText)
							.disabled(queueInfo.queue.count < 2)
						}
						.padding(EdgeInsets(top: 16, leading: 8, bottom: 4, trailing: 8))
						ForEach(queue.dropFirst(currentIndex + 1), id: \.offset) { index, track in
							QueueRow(track: track, index: index, session: session, player: player)
						}
						if currentIndex > 0 {
							sectionTitle("Earlier in Queue")
								.padding(EdgeInsets(top: 16, leading: 8, bottom: 4, trailing: 8))
							ForEach(queue.prefix(currentIndex), id: \.offset) { index, track in
								QueueRow(track: track, index: index, session: session, player: player)
							}
						}
					}
					.padding(EdgeInsets(top: 0, leading: 10, bottom: 14, trailing: 10))
				}
			}
		}
	}
	
	private var summary: String? {
		let count = queueInfo.queue.count
		guard count > 0 else { return nil }
		let time = secondsToHoursMinutesSecondsString(seconds: calculateTotalTime(for: queueInfo.queue))
		return "\(count) \(count == 1 ? "Track" : "Tracks"), \(time)"
	}
	
	private func sectionTitle(_ title: String) -> some View {
		Text(title)
			.font(.headline)
			.accessibilityAddTraits(.isHeader)
	}
}

private struct CurrentTrackCard: View {
	let track: Track
	let session: Session
	
	var body: some View {
		HStack(spacing: 12) {
			CoverThumbnail(url: track.getCoverUrl(session: session, resolution: 160), size: 56, cornerRadius: CORNERRADIUS)
			VStack(alignment: .leading, spacing: 2) {
				Text("Now Playing")
					.font(.caption)
					.foregroundStyle(.secondaryText)
				Text(track.title)
					.font(.headline)
					.foregroundStyle(Color.playingHighlight)
				Text(track.artists.formArtistString())
					.font(.callout)
					.foregroundStyle(.secondaryText)
			}
			.lineLimit(1)
			Spacer(minLength: 0)
			Image(systemName: "speaker.wave.2.fill")
				.foregroundStyle(Color.playingHighlight)
				.accessibilityHidden(true)
		}
		.padding(8)
		.background(.primary.opacity(0.08), in: .rect(cornerRadius: 14))
	}
}

private struct QueueRow: View {
	let track: Track
	let index: Int
	let session: Session
	let player: Player
	
	@State private var isHovered = false
	
	var body: some View {
		HStack(spacing: 10) {
			Text("\(index + 1)")
				.font(.callout.monospacedDigit())
				.foregroundStyle(.secondaryText)
				.frame(minWidth: 20, alignment: .leading)
			VStack(alignment: .leading, spacing: 1) {
				Text(track.title)
				Text(track.artists.formArtistString())
					.font(.caption)
					.foregroundStyle(.secondaryText)
			}
			.lineLimit(1)
			Spacer(minLength: 5)
			Button("Remove from Queue", systemImage: "xmark") {
				player.removeTrack(atIndex: index)
			}
			.font(.caption)
			.foregroundStyle(.secondaryText)
			.buttonStyle(.icon(size: 26))
			.help("Remove from Queue")
		}
		.padding(.horizontal, 8)
		.frame(height: 44)
		.background(.primary.opacity(isHovered ? 0.07 : 0), in: .rect(cornerRadius: 10))
		.onHover { hovering in
			isHovered = hovering
		}
		.modifier(QueueTrackActions(track: track, index: index, session: session, player: player))
	}
}

private struct QueueTrackActions: ViewModifier {
	let track: Track
	let index: Int
	let session: Session
	let player: Player
	
	@Environment(\.isCompact) private var isCompact
	
	func body(content: Content) -> some View {
		content
			.contentShape(.rect)
			.onTapGesture(count: isCompact ? 1 : 2) {
				player.play(atIndex: index)
			}
			.accessibilityAction {
				player.play(atIndex: index)
			}
			.contextMenu {
				TrackContextMenu(track: track, session: session, player: player)
			}
	}
}
