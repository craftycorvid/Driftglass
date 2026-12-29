//
//  AudioFormatTests.swift
//  TidalSwiftTests
//

import Testing
import TidalSwiftLib

struct AudioFormatTests {
	@Test func losslessAudioShowsBitDepthAndSampleRate() {
		#expect(AudioFormat(sampleRate: 96000, bitDepth: 24).label(for: .max) == "24-bit 96 kHz")
		#expect(AudioFormat(sampleRate: 48000, bitDepth: 16).label(for: .high) == "16-bit 48 kHz")
	}
	
	@Test func lossyAudioShowsOnlyTheBitrate() {
		#expect(AudioFormat(sampleRate: 48000, bitDepth: nil).label(for: .medium) == "320 kbps")
		#expect(AudioFormat(sampleRate: 48000, bitDepth: nil).label(for: .low) == "96 kbps")
	}
	
	/// The quality chosen says nothing about the file if Tidal delivered another one
	@Test func bitDepthCountsMoreThanTheQuality() {
		#expect(AudioFormat(sampleRate: 48000, bitDepth: 16).label(for: .medium) == "16-bit 48 kHz")
	}
	
	@Test func sampleRateIsShownIfNothingElseIsKnown() {
		#expect(AudioFormat(sampleRate: 48000, bitDepth: nil).label(for: nil) == "48 kHz")
		#expect(AudioFormat(sampleRate: 48000, bitDepth: nil).label(for: .high) == "48 kHz")
	}
}
