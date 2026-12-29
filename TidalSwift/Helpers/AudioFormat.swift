//
//  AudioFormat.swift
//  TidalSwift
//
//  Copyright © 2026 Melvin Gundlach. All rights reserved.
//

import AVFoundation
import TidalSwiftLib

/// The sample rate and bit depth of a track
struct AudioFormat: Equatable {
	/// In Hz
	let sampleRate: Int
	/// Only lossless audio has one
	let bitDepth: Int?
	
	/// Like "24-bit 96 kHz". Lossy audio only has the bitrate of its quality, like "320 kbps", as in Tidal's own apps.
	func label(for quality: AudioQuality?) -> String {
		if bitDepth == nil, let bitrate = quality?.lossyBitrate {
			return "\(bitrate) kbps"
		}
		let kilohertz = (Double(sampleRate) / 1000).formatted(.number.precision(.fractionLength(0...2)))
		return [bitDepth.map { "\($0)-bit" }, "\(kilohertz) kHz"].compactMap(\.self).joined(separator: " ")
	}
}

extension AudioFormat {
	/// What Tidal says about a stream. Nil if it doesn't, as for Dolby Atmos.
	init?(of stream: AudioStream) {
		guard let sampleRate = stream.sampleRate else { return nil }
		self.init(sampleRate: sampleRate, bitDepth: stream.bitDepth)
	}
	
	/// Reads the format from a stored file
	init?(ofFileAt url: URL) async {
		let tracks = try? await AVURLAsset(url: url).loadTracks(withMediaType: .audio)
		// The stream's basic description has only half the sample rate of HE-AAC
		guard let description = try? await tracks?.first?.load(.formatDescriptions).first,
			  let format = CMAudioFormatDescriptionGetRichestDecodableFormat(description)?.pointee.mASBD,
			  format.mSampleRate > 0
		else { return nil }
		self.init(sampleRate: Int(format.mSampleRate), bitDepth: Self.bitDepth(of: format))
	}
	
	/// Core Audio has the bit depth of FLAC in the flags
	private static func bitDepth(of format: AudioStreamBasicDescription) -> Int? {
		guard format.mFormatID == kAudioFormatFLAC else { return nil }
		return switch format.mFormatFlags {
		case kAppleLosslessFormatFlag_16BitSourceData: 16
		case kAppleLosslessFormatFlag_20BitSourceData: 20
		case kAppleLosslessFormatFlag_24BitSourceData: 24
		case kAppleLosslessFormatFlag_32BitSourceData: 32
		default: nil
		}
	}
}
