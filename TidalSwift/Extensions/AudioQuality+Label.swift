//
//  AudioQuality+Label.swift
//  TidalSwift
//
//  Copyright © 2026 Melvin Gundlach. All rights reserved.
//

import TidalSwiftLib

extension AudioQuality {
	/// The short name shown in a badge
	var label: String {
		switch self {
		case .low:
			"LOW 96"
		case .medium:
			"LOW 320"
		case .high:
			"HIGH"
		case .max:
			"MAX"
		}
	}
	
	/// In kbps. Nil for lossless audio, whose bitrate depends on the music.
	var lossyBitrate: Int? {
		switch self {
		case .low: 96
		case .medium: 320
		case .high, .max: nil
		}
	}
}

/// Something with details about the audio versions it's available in
protocol AudioVersions {
	var audioQuality: AudioQuality? { get }
	var hasHiRes: Bool { get }
	var hasDolbyAtmos: Bool { get }
	var hasStereo: Bool { get }
}

extension AudioVersions {
	/// The highest available stereo quality. Nil if there's none or it's unknown.
	var maxQuality: AudioQuality? {
		// Tidal reports Atmos-only music as LOW, which says nothing about the Atmos stream
		guard hasStereo else {
			return nil
		}
		return hasHiRes ? .max : audioQuality
	}
	
	/// The highest available quality, like "MAX · ATMOS". Empty if it's unknown.
	var maxQualityString: String {
		guard hasStereo else {
			return hasDolbyAtmos ? "ATMOS" : ""
		}
		guard let maxQuality else {
			return ""
		}
		return maxQuality.label + (hasDolbyAtmos ? " · ATMOS" : "")
	}
}

extension Track: AudioVersions {}

extension Album: AudioVersions {
	var hasDolbyAtmos: Bool {
		audioModes?.contains(.dolbyAtmos) ?? false
	}
	
	var hasStereo: Bool {
		guard let audioModes else { return true }
		return audioModes.contains(.stereo) || audioModes.contains(.mono)
	}
}
