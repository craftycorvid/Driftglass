//
//  PlayReporter.swift
//  TidalSwift
//

import Foundation
import TidalSwiftLib
import OSLog

private let logger = Logger(category: "PlayReporter")

/// Tells Tidal what was played, so it shows up in Recently played on all devices and counts for recommendations.
/// Plays without a connection are stored and reported later.
@Observable
final class PlayReporter {
	private static let isEnabledKey = "reportsPlays"
	private static let unreportedPlaysKey = "UnreportedPlays"
	/// Enough for days of listening without a connection
	private static let maximumUnreportedPlays = 1000
	private static let retryInterval: Duration = .seconds(5 * 60)
	
	private let session: Session
	/// Measures the current track. Nil while plays aren't reported.
	@ObservationIgnored private var tracker: PlayTracker?
	@ObservationIgnored private var isReporting = false
	@ObservationIgnored private var retryTask: Task<Void, Never>?
	
	/// Stored right away, as the app can quit at any time
	@ObservationIgnored private var unreportedPlays: [Play] {
		didSet {
			UserDefaults.standard.set(try? JSONEncoder().encode(unreportedPlays), forKey: Self.unreportedPlaysKey)
		}
	}
	
	/// On, unless turned off in the Account menu. Turning it off also forgets what wasn't reported yet.
	var isEnabled: Bool {
		didSet {
			UserDefaults.standard.set(isEnabled, forKey: Self.isEnabledKey)
			if !isEnabled {
				discardPlays()
			}
		}
	}
	
	init(session: Session) {
		self.session = session
		isEnabled = UserDefaults.standard.object(forKey: Self.isEnabledKey) as? Bool ?? true
		let data = UserDefaults.standard.data(forKey: Self.unreportedPlaysKey)
		unreportedPlays = data.flatMap { try? JSONDecoder().decode([Play].self, from: $0) } ?? []
	}
	
	// MARK: Current Track
	
	/// The player has a new track, which doesn't have to play yet
	func start(track: Track, stream: AudioStream, source: PlaySource?) {
		stop()
		guard isEnabled else { return }
		tracker = PlayTracker(track: track, stream: stream, source: source)
	}
	
	/// The player started or stopped, also to buffer
	func update(isPlaying: Bool) {
		if isPlaying {
			tracker?.resume()
		} else {
			tracker?.pause()
		}
	}
	
	func seek(to seconds: Double) {
		tracker?.seek(to: seconds)
	}
	
	/// The track ended. Playing it again is another play.
	func finish() {
		guard let play = tracker?.finish() else { return }
		unreportedPlays = (unreportedPlays + [play]).suffix(Self.maximumUnreportedPlays)
		Task {
			await reportPlays()
		}
	}
	
	/// Another track follows, or none
	func stop() {
		finish()
		tracker = nil
	}
	
	// MARK: Reporting
	
	/// Reports everything that wasn't yet, and tries again later if that fails
	func reportPlays() async {
		guard !isReporting, !unreportedPlays.isEmpty else { return }
		isReporting = true
		defer { isReporting = false }
		retryTask?.cancel()
		
		let appVersion = Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? ""
		// Another track can end in the meantime
		while !unreportedPlays.isEmpty {
			let report = await session.report(unreportedPlays, appName: "Driftglass", appVersion: appVersion)
			let reportedIds = Set((report.accepted + report.rejected).map(\.id))
			unreportedPlays.removeAll { reportedIds.contains($0.id) }
			logger.debug("Reported \(report.accepted.count) plays, \(report.unsent.count) left")
			if !report.unsent.isEmpty {
				retryLater()
				return
			}
		}
	}
	
	private func retryLater() {
		retryTask = Task { [weak self] in
			try? await Task.sleep(for: Self.retryInterval)
			guard !Task.isCancelled else { return }
			await self?.reportPlays()
		}
	}
	
	/// For logging out, as the plays belong to the account
	func reset() {
		discardPlays()
		isEnabled = true
	}
	
	private func discardPlays() {
		tracker = nil
		retryTask?.cancel()
		unreportedPlays = []
	}
}
