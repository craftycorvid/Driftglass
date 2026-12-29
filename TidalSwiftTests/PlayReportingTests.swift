//
//  PlayReportingTests.swift
//  TidalSwiftTests
//

import Foundation
import Testing
import TidalSwiftLib

final class FakePlayReporter: PlayReporting {
	struct Start: Equatable {
		let trackId: Int
		let source: PlaySource?
	}
	
	private(set) var starts: [Start] = []
	private(set) var finishes = 0
	private(set) var isPlaying = false
	/// Whether there's a track whose play can still be reported
	private(set) var isFollowing = false
	
	func start(track: Track, stream: AudioStream, source: PlaySource?) {
		starts.append(Start(trackId: track.id, source: source))
		isFollowing = true
	}
	
	func update(isPlaying: Bool) {
		self.isPlaying = isPlaying
	}
	
	func seek(to seconds: Double) {}
	
	/// Like the real one, waits for the player to go on
	func finish() {
		finishes += 1
		isPlaying = false
	}
	
	func stop() {
		isFollowing = false
	}
}

struct PlayReportingTests {
	private let reporter = FakePlayReporter()
	private let nowPlaying = FakeNowPlayingCenter()
	
	private func makePlayer(trackDuration: Double = 60) throws -> (Player, FakePlayerSource) {
		let source = try FakePlayerSource(duration: trackDuration)
		return (Player(source: source, nowPlaying: nowPlaying, playReporter: reporter, audioQuality: .high), source)
	}
	
	@Test func reportsWhereTheTracksArePlayedFrom() async throws {
		let (player, source) = try makePlayer()
		source.trackLists["7"] = TestData.tracks(1, 2)
		player.add(album: TestData.album(7), .now)
		await wait(for: "the first track") { reporter.starts.count == 1 && reporter.isPlaying }
		player.next()
		await wait(for: "the second track") { reporter.starts.count == 2 }
		#expect(reporter.starts == [.init(trackId: 1, source: .album(7)), .init(trackId: 2, source: .album(7))])
	}
	
	@Test func anotherQueueForgetsTheSources() async throws {
		let (player, source) = try makePlayer()
		source.trackLists["7"] = TestData.tracks(1, 2)
		player.add(album: TestData.album(7), .now)
		await wait(for: "the album") { reporter.starts.count == 1 }
		player.add(tracks: TestData.tracks(1), .now)
		await wait(for: "the single track") { reporter.starts.count == 2 }
		#expect(reporter.starts.last == .init(trackId: 1, source: nil))
		#expect(player.queueInfo.sources.isEmpty)
	}
	
	@Test func clearingTheQueueStops() async throws {
		let (player, _) = try makePlayer()
		player.add(tracks: TestData.tracks(1, 2), .now)
		await wait(for: "the track") { reporter.isFollowing }
		player.clearQueue(leavingCurrent: true)
		#expect(reporter.isFollowing)
		player.clearQueue()
		#expect(!reporter.isFollowing)
	}
	
	@Test func everyRepetitionIsAPlay() async throws {
		let (player, _) = try makePlayer(trackDuration: 0.3)
		player.playbackInfo.repeatState = .single
		player.add(tracks: TestData.tracks(1), .now)
		await wait(for: "two repetitions") { reporter.finishes >= 2 && reporter.isPlaying }
		#expect(reporter.starts.count == 1)
		#expect(reporter.isFollowing)
		player.clearQueue()
	}
	
	/// The original's player ignores the setting while it repeats a track
	@Test func pausesAfterARepeatedTrack() async throws {
		let (player, _) = try makePlayer(trackDuration: 0.3)
		player.playbackInfo.repeatState = .single
		player.playbackInfo.pauseAfter = true
		player.add(tracks: TestData.tracks(1, 2), .now)
		await wait(for: "the end of the track") { reporter.finishes == 1 }
		#expect(!player.playbackInfo.playing)
		#expect(player.queueInfo.currentItem?.id == 1)
	}
}
