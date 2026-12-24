//
//  Track+Attributes.swift
//  TidalSwift
//
//  Copyright © 2026 Melvin Gundlach. All rights reserved.
//

import SwiftUI
import TidalSwiftLib

extension Track {
	var attributeHStack: some View {
		HStack(spacing: 2) {
			if explicit {
				Image(systemName: "e.square")
			}
			if hasHiRes {
				Image(systemName: "m.square.fill")
			}
			if audioModes?.contains(.sony360RealityAudio) ?? false {
				Image(systemName: "headphones")
			}
			if audioModes?.contains(.dolbyAtmos) ?? false {
				Image(systemName: "hifispeaker.fill")
			}
		}
		.secondaryIconColor()
	}
	
	var hasAttributes: Bool {
		explicit ||
			hasHiRes ||
			audioModes?.contains(.sony360RealityAudio) ?? false ||
			audioModes?.contains(.dolbyAtmos) ?? false
	}
}
