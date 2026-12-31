//
//  PlayerInfoView.swift
//  TidalSwift
//
//  Created by Melvin Gundlach on 21.08.19.
//  Copyright © 2019 Melvin Gundlach. All rights reserved.
//

import SwiftUI
import TidalSwiftLib
import OSLog

private let logger = Logger(category: "PlayerInfoView")

/// The floating bar with the current track and the playback controls
struct PlayerInfoView: View {
	let session: Session
	let player: Player
	
	@Environment(TidalSwiftAppModel.self) private var appModel
	
	var body: some View {
		PlayerBarLayout {
			TrackInfoView(player: player, session: session)
			PlaybackControls(player: player)
			HStack(spacing: 4) {
				DownloadIndicator()
				Button("Lyrics", systemImage: "quote.bubble") {
					appModel.toggle(.lyrics)
				}
				.buttonStyle(.icon(isActive: appModel.sidePanel == .lyrics))
				.accessibilityAddTraits(appModel.sidePanel == .lyrics ? .isSelected : [])
				.help("Lyrics")
				Button("Queue", systemImage: "list.dash") {
					appModel.toggle(.queue)
				}
				.buttonStyle(.icon(isActive: appModel.sidePanel == .queue))
				.accessibilityAddTraits(appModel.sidePanel == .queue ? .isSelected : [])
				.help("Queue")
				VolumeControl(player: player)
				QualityPill(player: player)
					.padding(.leading, 8)
			}
		}
		.padding(.horizontal, 12)
		.frame(height: 76)
		.glassSurface(in: RoundedRectangle(cornerRadius: 26))
	}
}

/// Centers the playback controls in the bar as long as both sides have enough space, and gives way to the trailing side otherwise
private struct PlayerBarLayout: Layout {
	private let spacing: CGFloat = 20
	private let minLeadingWidth: CGFloat = 200
	private let centerWidths: ClosedRange<CGFloat> = 220...460
	
	private struct Widths {
		let leading: CGFloat
		let center: CGFloat
		let trailing: CGFloat
	}
	
	private func widths(in width: CGFloat, subviews: Subviews) -> Widths {
		let trailing = subviews[2].sizeThatFits(.unspecified).width
		let centered = width - 2 * spacing - 2 * max(trailing, minLeadingWidth)
		if centered >= centerWidths.lowerBound {
			let center = min(centered, centerWidths.upperBound)
			return Widths(leading: (width - center) / 2 - spacing, center: center, trailing: trailing)
		}
		let center = centerWidths.lowerBound
		return Widths(leading: max(width - 2 * spacing - center - trailing, 0), center: center, trailing: trailing)
	}
	
	func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
		let width = proposal.replacingUnspecifiedDimensions().width
		let widths = widths(in: width, subviews: subviews)
		let height: CGFloat = zip(subviews, [widths.leading, widths.center, widths.trailing])
			.map { subview, width in
				subview.sizeThatFits(ProposedViewSize(width: width, height: proposal.height)).height
			}
			.max() ?? 0
		return CGSize(width: width, height: height)
	}
	
	func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
		let widths = widths(in: bounds.width, subviews: subviews)
		subviews[0].place(
			at: CGPoint(x: bounds.minX, y: bounds.midY), anchor: .leading,
			proposal: ProposedViewSize(width: widths.leading, height: bounds.height)
		)
		subviews[1].place(
			at: CGPoint(x: bounds.minX + widths.leading + spacing, y: bounds.midY), anchor: .leading,
			proposal: ProposedViewSize(width: widths.center, height: bounds.height)
		)
		subviews[2].place(
			at: CGPoint(x: bounds.maxX, y: bounds.midY), anchor: .trailing,
			proposal: ProposedViewSize(width: widths.trailing, height: bounds.height)
		)
	}
}

private struct TrackInfoView: View {
	let player: Player
	let session: Session
	
	@Environment(QueueInfo.self) private var queueInfo
	@Environment(ViewState.self) private var viewState
	
	var body: some View {
		HStack(spacing: 4) {
			if let track = queueInfo.currentItem {
				HStack(spacing: 12) {
					CoverButton(
						url: track.getCoverUrl(session: session, resolution: 320),
						largeUrl: track.getCoverUrl(session: session, resolution: 1280),
						title: "\(track.title) – \(track.album.title)"
					)
					.frame(width: 52, height: 52)
					.clipShape(.rect(cornerRadius: 14))
					
					VStack(alignment: .leading, spacing: 1) {
						HStack(spacing: 4) {
							Text(track.title)
								.fontWeight(.semibold)
							if let version = track.version {
								Text(version)
									.foregroundStyle(.secondaryText)
									.layoutPriority(-1)
							}
						}
						.help(trackToolTipString(for: track))
						ArtistLinks(artists: track.artists, wraps: false)
							.font(.callout)
							.foregroundStyle(.secondaryText)
							// Otherwise the help belongs to the first artist
							.accessibilityElement(children: .contain)
							.help(track.artists.formArtistString())
						Button(track.album.title) {
							viewState.push(album: track.album)
						}
						.buttonStyle(.plainHoverLink)
						.font(.caption)
						.foregroundStyle(.secondaryText)
						.help(track.album.title)
					}
					.lineLimit(1)
				}
				TrackFavoriteButton(track: track)
				MoreMenu {
					TrackContextMenu(track: track, session: session, player: player)
				}
			}
			Spacer(minLength: 0)
		}
		.contentShape(.rect)
		.contextMenu {
			if let track = queueInfo.currentItem {
				TrackContextMenu(track: track, session: session, player: player)
			}
		}
	}
	
	private func trackToolTipString(for track: Track) -> String {
		var s = track.title
		if let version = track.version {
			s += " (\(version))"
		}
		s += " – \(track.artists.formArtistString())"
		return s
	}
}

struct PlaybackControls: View {
	let player: Player
	
	@Environment(PlaybackInfo.self) private var playbackInfo
	@Environment(QueueInfo.self) private var queueInfo
	@Environment(\.isCompact) private var isCompact
	
	var body: some View {
		if isCompact {
			VStack(spacing: 20) {
				timeline
				buttons
			}
		} else {
			VStack(spacing: 2) {
				buttons
				timeline
			}
		}
	}
	
	private var buttons: some View {
		HStack(spacing: isCompact ? 14 : 10) {
			Button("Shuffle", systemImage: "shuffle") {
				playbackInfo.shuffle.toggle()
			}
			.foregroundStyle(playbackInfo.shuffle ? AnyShapeStyle(Color.playingHighlight) : AnyShapeStyle(.secondaryText))
			.accessibilityAddTraits(playbackInfo.shuffle ? .isSelected : [])
			.help("Shuffle")
			Group {
				Button("Previous", systemImage: "backward.fill") {
					player.previous()
				}
				Button(playbackInfo.playing ? "Pause" : "Play", systemImage: playbackInfo.playing ? "pause.fill" : "play.fill") {
					player.togglePlay()
				}
				.font(isCompact ? .largeTitle : .title)
				.buttonStyle(.icon(size: isCompact ? 64 : 38))
				Button("Next", systemImage: "forward.fill") {
					player.next()
				}
			}
			.font(isCompact ? .title : .title3)
			.disabled(queueInfo.queue.isEmpty)
			Button("Repeat", systemImage: playbackInfo.repeatState == .single ? "repeat.1" : "repeat") {
				player.playbackInfo.repeatState = player.playbackInfo.repeatState.next()
				logger.debug("Repeat: \(String(describing: player.playbackInfo.repeatState))")
			}
			.foregroundStyle(playbackInfo.repeatState == .off ? AnyShapeStyle(.secondaryText) : AnyShapeStyle(Color.playingHighlight))
			.accessibilityValue(repeatStateAccessibilityValue)
			.help("Repeat")
		}
		.buttonStyle(.icon(size: isCompact ? 48 : 30))
	}
	
	private var timeline: some View {
		HStack(spacing: 8) {
			Text(playbackInfo.elapsedTime)
				.frame(minWidth: 32, alignment: .trailing)
			ProgressBar(player: player)
			Text(playbackInfo.totalTime)
				.frame(minWidth: 32, alignment: .leading)
		}
		.font(.caption.monospacedDigit())
		.foregroundStyle(.secondaryText)
		.opacity(queueInfo.queue.isEmpty ? 0.5 : 1)
		.disabled(queueInfo.queue.isEmpty)
	}
	
	private var repeatStateAccessibilityValue: LocalizedStringResource {
		switch playbackInfo.repeatState {
		case .off: "Off"
		case .all: "All"
		case .single: "One"
		}
	}
}

/// The bit depth and sample rate, or the bitrate of Low, with the current and the best available quality in the tooltip
struct QualityPill: View {
	let player: Player
	
	var body: some View {
		let current = player.currentQualityString()
		let maximum = player.maxQualityString()
		let hasHigherMaximum = !maximum.isEmpty && maximum != current
		let format = player.currentFormatString()
		
		if !format.isEmpty {
			QualityBadge(text: format, quality: player.currentQuality)
				.help(hasHigherMaximum ? "Current quality: \(current)\nMaximum available quality: \(maximum)" : "Current quality: \(current)")
		}
	}
}

private struct ProgressBar: View {
	let player: Player
	
	@Environment(PlaybackInfo.self) private var playbackInfo
	@Environment(\.colorScheme) private var colorScheme: ColorScheme
	@Environment(\.isCompact) private var isCompact
	
	@State private var showsLoading = false
	
	var body: some View {
		let fraction = Binding(
			get: { playbackInfo.fraction },
			set: { newFraction in
				playbackInfo.fraction = newFraction
				player.seek(to: Double(newFraction))
			}
		)
		
		GeometryReader { geometry in
			ZStack(alignment: .leading) {
				Rectangle()
					.foregroundStyle(Color.playbackProgressBarBackground(for: colorScheme))
				Rectangle()
					.foregroundStyle(Color.playbackProgressBarForeground(for: colorScheme))
					.frame(width: geometry.size.width * min(max(playbackInfo.fraction, 0), 1))
				if showsLoading {
					LoadingSweep(fraction: min(max(playbackInfo.fraction, 0), 1))
						.transition(.opacity)
				}
			}
			.clipShape(.rect(cornerRadius: 3))
			// A finger needs more space than a pointer
			.contentShape(Rectangle().inset(by: isCompact ? -18 : 0))
			.gesture(
				DragGesture(minimumDistance: 0)
					.onChanged { value in
						// While a new track loads, dragging would only move the bar
						guard geometry.size.width > 0, playbackInfo.seekable else { return }
						fraction.wrappedValue = min(max(value.location.x / geometry.size.width, 0), 1)
					}
			)
		}
		.frame(height: 5)
		.task(id: playbackInfo.loading) {
			if playbackInfo.loading {
				// Short loads, like most seeks, would only make the indicator flash
				try? await Task.sleep(for: .milliseconds(150))
				guard !Task.isCancelled else { return }
			}
			withAnimation(.easeInOut(duration: 0.2)) {
				showsLoading = playbackInfo.loading
			}
		}
		.help(timeInfo)
		.accessibilityRepresentation {
			Slider(value: fraction, in: 0...1) {
				Text("Playback Position")
			}
			.accessibilityValue(timeInfo)
		}
	}
	
	private var timeInfo: String {
		let times = playbackInfo.totalTime.isEmpty ? "" : "\(playbackInfo.elapsedTime) / \(playbackInfo.totalTime)"
		guard showsLoading else {
			return times
		}
		return times.isEmpty ? "Loading" : "\(times) (Loading)"
	}
}

private struct LoadingSweep: View {
	let fraction: CGFloat
	
	@Environment(\.colorScheme) private var colorScheme: ColorScheme
	@Environment(\.accessibilityReduceMotion) private var reduceMotion
	
	@State private var start = Date.now
	
	private let sweepDuration = 1.2
	private let pulseDuration = 1.6
	private let highlightOpacity = 0.65
	
	var body: some View {
		let highlight = Color.playbackProgressBarForeground(for: colorScheme).opacity(highlightOpacity)
		
		TimelineView(.animation) { timeline in
			let elapsed = timeline.date.timeIntervalSince(start)
			GeometryReader { geometry in
				let width = geometry.size.width
				if reduceMotion {
					// Pulses the unplayed part instead of moving across the bar
					let phase = elapsed.truncatingRemainder(dividingBy: pulseDuration) / pulseDuration
					Rectangle()
						.foregroundStyle(highlight)
						.opacity(0.5 - 0.5 * cos(2 * .pi * phase))
						.frame(width: width * (1 - fraction))
						.offset(x: width * fraction)
				} else {
					let bandWidth = width / 3
					let progress = elapsed.truncatingRemainder(dividingBy: sweepDuration) / sweepDuration
					LinearGradient(colors: [.clear, highlight, .clear], startPoint: .leading, endPoint: .trailing)
						.frame(width: bandWidth)
						.offset(x: -bandWidth + progress * (width + bandWidth))
				}
			}
		}
		.allowsHitTesting(false)
	}
}

private struct VolumeControl: View {
	let player: Player
	
	@Environment(PlaybackInfo.self) private var playbackInfo
	
	var body: some View {
		@Bindable var playbackInfo = playbackInfo
		
		HStack {
			Button(action: player.toggleMute) {
				speakerSymbol
					.frame(width: 20, alignment: .leading)
					.accessibilityLabel("Mute")
					.accessibilityAddTraits(playbackInfo.volume == 0 ? .isSelected : [])
			}
			.buttonStyle(.plain)
			Slider(value: $playbackInfo.volume, in: 0...1) {
				Text("Volume")
			}
			.labelsHidden()
			.controlSize(.small)
			.tint(.secondary)
			.frame(width: 80, height: 30)
			.layoutPriority(1)
		}
	}
	
	@ViewBuilder
	private var speakerSymbol: some View {
		if playbackInfo.volume > 0.66 {
			Image(systemName: "speaker.3.fill")
		} else if playbackInfo.volume > 0.33 {
			Image(systemName: "speaker.2.fill")
		} else if playbackInfo.volume > 0 {
			Image(systemName: "speaker.1.fill")
		} else {
			Image(systemName: "speaker.fill") // or 􀊣
		}
	}
}
