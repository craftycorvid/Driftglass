//
//  ChangelogView.swift
//  TidalSwift
//
//  Copyright © 2026 Melvin Gundlach. All rights reserved.
//

import SwiftUI
import TidalSwiftLib
import OSLog

private let logger = Logger(category: "ChangelogView")

/// The releases of the update feed with their release notes, newest first
struct ChangelogView: View {
	@State private var releases: [Release] = []
	@State private var loadingState: LoadingState = .loading
	
	var body: some View {
		VStack(alignment: .leading, spacing: 24) {
			InfoSheetTitle(title: "Changelog")
			if !releases.isEmpty {
				ForEach(releases) { release in
					ReleaseView(release: release)
				}
			} else if loadingState == .loading {
				FullscreenLoadingSpinner(.loading)
			} else {
				Text("Couldn't load the changelog")
					.foregroundStyle(.secondaryText)
			}
		}
		.task {
			do {
				releases = try await Release.load()
				loadingState = .successful
			} catch {
				logger.error("Loading the changelog failed: \(String(describing: error))")
				loadingState = .error
			}
		}
	}
}

private struct ReleaseView: View {
	let release: Release
	
	var body: some View {
		VStack(alignment: .leading, spacing: 12) {
			VStack(alignment: .leading, spacing: 2) {
				Text(release.title ?? "Version \(release.version)")
					.font(.title2.bold())
					.accessibilityAddTraits(.isHeader)
				Text(details)
					.font(.callout)
					.foregroundStyle(.secondaryText)
			}
			VStack(alignment: .leading, spacing: 6) {
				ForEach(Array(release.notes.enumerated()), id: \.offset) { i, note in
					switch note {
					case .heading(let text):
						Text(text)
							.fontWeight(.semibold)
							.padding(.top, i == 0 ? 0 : 8)
							.accessibilityAddTraits(.isHeader)
					case .item(let text):
						HStack(alignment: .firstTextBaseline, spacing: 8) {
							Text("•")
								.foregroundStyle(.secondaryText)
								.accessibilityHidden(true)
							Text(text)
						}
					case .paragraph(let text):
						Text(text)
					}
				}
			}
			.lineSpacing(3)
			if let infoUrl = release.infoUrl {
				Link("View on GitHub", destination: infoUrl)
					.buttonStyle(.hoverLink)
			}
		}
	}
	
	private var details: String {
		[
			release.date.map(DateFormatter.dateOnly.string(from:)),
			release.build.map { "Version \(release.version) (\($0))" } ?? "Version \(release.version)"
		].compactMap { $0 }.joined(separator: " · ")
	}
}

// MARK: - Update Feed

/// An entry of the update feed, which `UpdateNotification` only shows in a view of its own
private struct Release: Decodable, Identifiable {
	enum Note {
		case heading(String)
		case item(String)
		case paragraph(String)
	}
	
	let version: String
	let build: String?
	let date: Date?
	let title: String?
	let text: String?
	let infoUrl: URL?
	
	var id: String { "\(version)-\(build ?? "")" }
	
	/// The lines of the text. One right above a list is the list's heading.
	var notes: [Note] {
		let marker = "- "
		let lines = (text ?? "").split(separator: "\n").map(String.init)
		return lines.enumerated().map { i, line in
			if line.hasPrefix(marker) {
				.item(String(line.dropFirst(marker.count)))
			} else if i + 1 < lines.count, lines[i + 1].hasPrefix(marker) {
				.heading(line)
			} else {
				.paragraph(line)
			}
		}
	}
	
	static func load() async throws -> [Release] {
		struct Feed: Decodable {
			let items: [Release]
		}
		
		let request = URLRequest(url: TidalSwiftAppModel.updateFeedUrl, cachePolicy: .reloadIgnoringLocalCacheData)
		let (data, _) = try await URLSession.shared.data(for: request)
		return try JSONDecoder().decode(Feed.self, from: data).items
	}
}
