//
//  InfoSheetView.swift
//  TidalSwift
//
//  Copyright © 2026 Melvin Gundlach. All rights reserved.
//

import SwiftUI
import TidalSwiftLib

/// Details that open in front of the page
enum InfoSheet: Identifiable {
	case artistBio(Artist)
	case albumCredits(Album)
	case trackCredits(Track)
	/// A cover or another picture in large
	case image(URL, title: String)
	case account
	case changelog
	
	var id: String {
		switch self {
		case .artistBio(let artist):
			"artistBio-\(artist.id)"
		case .albumCredits(let album):
			"albumCredits-\(album.id)"
		case .trackCredits(let track):
			"trackCredits-\(track.id)"
		case .image(let url, _):
			"image-\(url.absoluteString)"
		case .account:
			"account"
		case .changelog:
			"changelog"
		}
	}
}

/// A glass panel in the colors of the artwork, with the content scrolling below its close button. A picture fills all of it.
struct InfoSheetView: View {
	let sheet: InfoSheet
	let session: Session
	/// The sheet stays smaller than this
	let windowSize: CGSize
	
	@Environment(ArtistPhotos.self) private var artistPhotos
	@Environment(\.dismiss) private var dismiss
	
	var body: some View {
		Group {
			if case .image(let url, let title) = sheet {
				image(url, title: title)
			} else {
				ScrollView {
					content
						.frame(maxWidth: .infinity, alignment: .leading)
						.padding(EdgeInsets(top: 60, leading: 24, bottom: 24, trailing: 24))
				}
				#if os(macOS)
				.frame(width: min(620, windowSize.width - 80), height: min(580, windowSize.height - 80))
				#endif
			}
		}
		.overlay(alignment: .topLeading) {
			Button("Close", systemImage: "xmark") {
				dismiss()
			}
			.buttonStyle(.icon())
			.glassSurface(in: .circle)
			.keyboardShortcut(.cancelAction)
			.help("Close")
			.padding(16)
		}
		#if !os(visionOS)
		.presentationBackground {
			InfoSheetBackground(artworkUrl: artworkUrl)
		}
		#endif
	}
	
	@ViewBuilder
	private func image(_ url: URL, title: String) -> some View {
		let image = AsyncImage(url: url)
			.accessibilityElement(children: .ignore)
			.accessibilityLabel(title)
			.accessibilityAddTraits(.isImage)
		#if os(macOS)
		FittingLayout(maxSize: CGSize(width: min(800, windowSize.width - 80), height: min(800, windowSize.height - 80))) {
			image
		}
		#else
		image
			.frame(maxWidth: .infinity, maxHeight: .infinity)
		#endif
	}
	
	@ViewBuilder private var content: some View {
		switch sheet {
		case .artistBio(let artist):
			ArtistBioView(session: session, artist: artist)
		case .albumCredits(let album):
			CreditsView(session: session, album: album)
		case .trackCredits(let track):
			CreditsView(session: session, track: track)
		case .image:
			EmptyView()
		case .account:
			AccountInfoView(session: session)
		case .changelog:
			ChangelogView()
		}
	}
	
	private var artworkUrl: URL? {
		switch sheet {
		case .artistBio(let artist):
			artistPhotos.url(for: artist, resolution: 320)
		case .albumCredits(let album):
			album.getCoverUrl(session: session, resolution: 320)
		case .trackCredits(let track):
			track.getCoverUrl(session: session, resolution: 320)
		case .image(let url, _):
			url
		case .account, .changelog:
			nil
		}
	}
}

#if os(macOS)
/// Makes a picture as large as possible, so the panel gets its aspect ratio
private struct FittingLayout: Layout {
	let maxSize: CGSize
	
	func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
		// A picture only takes the part of a square that has its aspect ratio. While it's loading, the placeholder takes the whole square.
		guard let size = subviews.first?.sizeThatFits(ProposedViewSize(width: 100, height: 100)), size.width > 0, size.height > 0 else { return .zero }
		let scale = min(maxSize.width / size.width, maxSize.height / size.height)
		return CGSize(width: size.width * scale, height: size.height * scale)
	}
	
	func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
		subviews.first?.place(at: bounds.origin, proposal: ProposedViewSize(bounds.size))
	}
}
#endif

#if !os(visionOS)
private struct InfoSheetBackground: View {
	let artworkUrl: URL?
	
	@Environment(\.colorScheme) private var colorScheme
	
	var body: some View {
		ZStack {
			if #available(anyAppleOS 26.0, *) {
				Color.clear
					.glassEffect(.regular, in: .rect)
			} else {
				Rectangle()
					.fill(.regularMaterial)
			}
			if let artworkUrl {
				Color.clear
					.overlay {
						AsyncImage(url: artworkUrl, hasPlaceholder: false)
							.aspectRatio(contentMode: .fill)
					}
					.clipped()
					.blur(radius: 80, opaque: true)
					.overlay {
						colorScheme == .dark ? Color.black.opacity(0.5) : Color.white.opacity(0.6)
					}
					.overlay {
						// Keeps the text readable on bright artwork, without making the rest darker
						if colorScheme == .dark {
							Color(white: 0.3)
								.blendMode(.darken)
						}
					}
					.compositingGroup()
					.opacity(0.8)
			}
		}
		.ignoresSafeArea()
		.accessibilityHidden(true)
	}
}
#endif

// MARK: - Content

/// The title of an info sheet
struct InfoSheetTitle: View {
	let title: String
	var subtitle: String?
	
	var body: some View {
		VStack(alignment: .leading, spacing: 2) {
			Text(title)
				.font(.largeTitle.bold())
				.accessibilityAddTraits(.isHeader)
			if let subtitle {
				Text(subtitle)
					.font(.title3)
					.foregroundStyle(.secondaryText)
			}
		}
	}
}

/// Labeled values next to each other, as many as fit
struct InfoGrid<Content: View>: View {
	@ViewBuilder let content: Content
	
	var body: some View {
		LazyVGrid(columns: [GridItem(.adaptive(minimum: 220), spacing: 24, alignment: .topLeading)], alignment: .leading, spacing: 16) {
			content
		}
	}
}

/// A value below its label
struct InfoField<Value: View>: View {
	let label: String
	@ViewBuilder let value: Value
	
	var body: some View {
		VStack(alignment: .leading, spacing: 2) {
			Text(label)
				.font(.callout)
				.foregroundStyle(.secondaryText)
			value
				.fontWeight(.medium)
		}
		.accessibilityElement(children: .contain)
	}
}

extension InfoField where Value == Text {
	init(_ label: String, _ value: String?) {
		self.init(label: label) {
			Text(value ?? "–")
		}
	}
	
	init(_ label: String, _ value: Bool) {
		self.init(label, value ? "Yes" : "No")
	}
}
