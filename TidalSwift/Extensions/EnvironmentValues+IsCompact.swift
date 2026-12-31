//
//  EnvironmentValues+IsCompact.swift
//  TidalSwift
//
//  Copyright © 2026 Melvin Gundlach. All rights reserved.
//

import SwiftUI

extension EnvironmentValues {
	/// Whether the pages are in the layout with a tab bar. They're as narrow as an iPhone then, and a tap does what a double click does elsewhere.
	@Entry var isCompact = false
}
