//
//  LyricsView.swift
//  TidalSwift
//
//  Created by Melvin Gundlach on 07.10.19.
//  Copyright © 2019 Melvin Gundlach. All rights reserved.
//

import SwiftUI
import TidalSwiftLib
import OSLog

private let logger = Logger(category: "LyricsView")

struct LyricsView: View {
	let session: Session
	let player: Player
	
	@Environment(QueueInfo.self) private var queueInfo
	@Environment(PlaybackInfo.self) private var playbackInfo
	
	@State private var loadingState: LoadingState = .loading
	
	@State private var lyrics: String?
	@State private var syncedLines: [SyncedLyricsLine]?
	@State private var fullyVisibleLines = Set<Int>()
	
	private var track: Track? {
		queueInfo.currentItem
	}
	
	var body: some View {
		let activeLine = playbackInfo.activeLyricsLine
		ScrollViewReader { proxy in
			VStack(spacing: 0) {
				SidePanelHeader(title: track?.title ?? "Lyrics", subtitle: track?.artists.formArtistString()) {
					if loadingState == .successful, syncedLines != nil {
						Text("LIVE")
							.font(.caption.bold())
							.foregroundStyle(.white)
							.padding(.horizontal, 6)
							.padding(.vertical, 2)
							.background(.red, in: Capsule())
							.padding(.trailing, 4)
					}
				}
				ScrollView {
					VStack(alignment: .leading) {
						if loadingState == .successful, let lyrics = lyrics {
							Group {
								if let syncedLines {
									VStack(alignment: .leading, spacing: 0) {
										ForEach(syncedLines.indices, id: \.self) { index in
											SyncedLyricsLineView(line: syncedLines[index], isActive: index == activeLine)
												.onTapGesture {
													player.seek(toSeconds: syncedLines[index].time)
												}
												.id(index)
												.onGeometryChange(for: Bool.self) { geometry in
													guard let scrollViewBounds = geometry.bounds(of: .scrollView) else {
														return false
													}
													return scrollViewBounds.contains(CGRect(origin: .zero, size: geometry.size))
												} action: { isFullyVisible in
													if isFullyVisible {
														fullyVisibleLines.insert(index)
													} else {
														fullyVisibleLines.remove(index)
													}
												}
										}
									}
								} else {
									Text(lyrics)
								}
							}
							.contextMenu {
								Button {
									logger.debug("Copy Lyrics")
									Pasteboard.copy(string: lyrics)
								} label: {
									Text("Copy")
								}
							}
						} else if track == nil {
							Text("No track")
								.foregroundStyle(.secondaryText)
						} else if loadingState == .loading {
							FullscreenLoadingSpinner(.loading)
						} else {
							Text("No Lyrics available")
								.foregroundStyle(.secondaryText)
						}
					}
					.frame(maxWidth: .infinity, alignment: .leading)
					.padding(EdgeInsets(top: 4, leading: 18, bottom: 18, trailing: 18))
				}
			}
			.onChange(of: activeLine) {
				if let activeLine, !fullyVisibleLines.contains(activeLine) {
					withAnimation {
						proxy.scrollTo(activeLine, anchor: .center)
					}
				}
			}
		}
		.modifier(LyricsFollowing(player: player))
		.task(id: track?.id) {
			await fetchLyrics()
		}
	}
	
	private func fetchLyrics() async {
		guard let track else {
			lyrics = nil
			syncedLines = nil
			player.setLyricsLineTimes([])
			loadingState = .error
			return
		}
		loadingState = .loading
		player.setLyricsLineTimes([])
		let response = await track.getLyrics(session: session)
		// The track changed in the meantime, and its own request sets the state
		guard !Task.isCancelled else {
			return
		}
		lyrics = response?.lyrics
		syncedLines = response?.syncedLines
		player.setLyricsLineTimes(syncedLines?.map(\.time) ?? [])
		loadingState = lyrics == nil ? .error : .successful
	}
}

/// Follows the synced lyrics only while they're visible
private struct LyricsFollowing: ViewModifier {
	let player: Player
	
	@Environment(ViewState.self) private var viewState
	
	func body(content: Content) -> some View {
		content
			.task {
				#if canImport(AppKit)
				// Occlusion also covers a minimized or hidden window
				let changes = NotificationCenter.default
					.notifications(named: NSWindow.didChangeOcclusionStateNotification, object: viewState.window)
					.map { _ in }
				updateFollowing()
				for await _ in changes {
					updateFollowing()
				}
				#else
				player.setLyricsFollowing(enabled: true)
				#endif
			}
			.onDisappear {
				player.setLyricsFollowing(enabled: false)
			}
	}
	
	#if canImport(AppKit)
	private func updateFollowing() {
		player.setLyricsFollowing(enabled: viewState.window?.occlusionState.contains(.visible) ?? true)
	}
	#endif
}

// Separate view, so SwiftUI only re-evaluates the lines whose state changed
private struct SyncedLyricsLineView: View {
	let line: SyncedLyricsLine
	let isActive: Bool
	
	var body: some View {
		// An empty line would collapse, but it marks a break in the song
		Text(line.text.isEmpty ? " " : line.text)
			.font(.title3)
			.fontWeight(isActive ? .bold : .regular)
			.foregroundStyle(isActive ? AnyShapeStyle(.primary) : AnyShapeStyle(.secondaryText))
			.padding(.vertical, 3)
			.frame(maxWidth: .infinity, alignment: .leading)
			.contentShape(Rectangle())
	}
}
