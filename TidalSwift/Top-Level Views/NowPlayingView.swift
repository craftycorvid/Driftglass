//
//  NowPlayingView.swift
//  TidalSwift
//
//  Copyright © 2026 Melvin Gundlach. All rights reserved.
//

#if os(iOS)
import SwiftUI
import TidalSwiftLib

/// The current track above the tab bar, which opens the large player
struct MiniPlayer: View {
	let session: Session
	let player: Player
	/// Leaves out the button for the next track, so there's space for the title
	var isNarrow = false
	
	@Environment(ViewState.self) private var viewState
	@Environment(PlaybackInfo.self) private var playbackInfo
	@Environment(QueueInfo.self) private var queueInfo
	
	var body: some View {
		HStack(spacing: 4) {
			Button {
				viewState.showsNowPlaying = true
			} label: {
				HStack(spacing: 10) {
					CoverThumbnail(url: queueInfo.currentItem?.getCoverUrl(session: session, resolution: 160), size: 32)
					VStack(alignment: .leading, spacing: 0) {
						if let track = queueInfo.currentItem {
							Text(track.title)
								.font(.subheadline.weight(.semibold))
							Text(track.artists.formArtistString())
								.font(.caption)
								.foregroundStyle(.secondaryText)
						} else {
							Text("Not Playing")
								.font(.subheadline)
								.foregroundStyle(.secondaryText)
						}
					}
					.lineLimit(1)
					Spacer(minLength: 0)
				}
				.frame(maxHeight: .infinity)
				.contentShape(.rect)
			}
			.accessibilityHint("Shows the player")
			Group {
				Button(playbackInfo.playing ? "Pause" : "Play", systemImage: playbackInfo.playing ? "pause.fill" : "play.fill") {
					player.togglePlay()
				}
				if !isNarrow {
					Button("Next", systemImage: "forward.fill") {
						player.next()
					}
				}
			}
			.font(.title3)
			.buttonStyle(.icon(size: 40))
		}
		.buttonStyle(.plain)
		.disabled(queueInfo.queue.isEmpty)
		.padding(.leading, 12)
		.padding(.trailing, 8)
	}
}

/// The player over the whole screen, with the cover, the lyrics or the queue
struct NowPlayingView: View {
	let session: Session
	let player: Player
	
	@Environment(TidalSwiftAppModel.self) private var appModel
	@Environment(ViewState.self) private var viewState
	@Environment(QueueInfo.self) private var queueInfo
	@Environment(PlaylistEditingValues.self) private var playlistEditingValues
	@Environment(\.verticalSizeClass) private var verticalSizeClass
	
	/// In landscape, there's only space for the controls next to the rest
	private var layout: AnyLayout {
		verticalSizeClass == .compact ? AnyLayout(HStackLayout(spacing: 0)) : AnyLayout(VStackLayout(spacing: 20))
	}
	
	/// Something else to show in front of the page, for which this one makes room
	private var hasOtherSheet: Bool {
		viewState.infoSheet != nil || playlistEditingValues.showAddTracksModal
	}
	
	var body: some View {
		layout {
			if let panel = appModel.sidePanel {
				SidePanelContent(panel: panel, session: session, player: player)
			} else {
				cover
			}
			VStack(spacing: 20) {
				// The lyrics and the queue have the title themselves
				if appModel.sidePanel == nil {
					title
				}
				PlaybackControls(player: player)
				panelButtons
			}
			.padding(.horizontal, 28)
		}
		.padding(.top, 24)
		.padding(.bottom, 12)
		.presentationDragIndicator(.visible)
		.presentationBackground {
			InfoSheetBackground(artworkUrl: queueInfo.currentItem?.getCoverUrl(session: session, resolution: 320))
		}
		.alertErrorHandling()
		.onChange(of: hasOtherSheet) {
			if hasOtherSheet {
				viewState.showsNowPlaying = false
			}
		}
	}
	
	private var cover: some View {
		Color.clear
			.overlay {
				CoverPlaceholder(title: "")
					.overlay {
						if let url = queueInfo.currentItem?.getCoverUrl(session: session, resolution: 640) {
							AsyncImage(url: url)
								.aspectRatio(contentMode: .fill)
						}
					}
					.aspectRatio(1, contentMode: .fit)
					.clipShape(.rect(cornerRadius: 14))
					.shadow(color: .black.opacity(0.25), radius: 16, y: 8)
			}
			.padding(28)
			.accessibilityHidden(true)
	}
	
	private var title: some View {
		HStack(spacing: 12) {
			if let track = queueInfo.currentItem {
				VStack(alignment: .leading, spacing: 2) {
					Button(track.title) {
						viewState.push(album: track.album)
					}
					.buttonStyle(.plain)
					.font(.title3.bold())
					ArtistLinks(artists: track.artists, wraps: false)
						.font(.body)
						.foregroundStyle(.secondaryText)
				}
				.lineLimit(1)
				Spacer(minLength: 0)
				TrackFavoriteButton(track: track)
				MoreMenu {
					TrackContextMenu(track: track, session: session, player: player)
				}
			}
		}
		.font(.title3)
	}
	
	private var panelButtons: some View {
		HStack {
			Button("Lyrics", systemImage: "quote.bubble") {
				appModel.toggle(.lyrics)
			}
			.buttonStyle(.icon(size: 40, isActive: appModel.sidePanel == .lyrics))
			.accessibilityAddTraits(appModel.sidePanel == .lyrics ? .isSelected : [])
			Spacer()
			QualityPill(player: player)
			Spacer()
			Button("Queue", systemImage: "list.dash") {
				appModel.toggle(.queue)
			}
			.buttonStyle(.icon(size: 40, isActive: appModel.sidePanel == .queue))
			.accessibilityAddTraits(appModel.sidePanel == .queue ? .isSelected : [])
		}
		.font(.title3)
	}
}
#endif
