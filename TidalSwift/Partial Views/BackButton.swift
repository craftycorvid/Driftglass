//
//  BackButton.swift
//  TidalSwift
//
//  Created by Melvin Gundlach on 03.12.19.
//  Copyright © 2019 Melvin Gundlach. All rights reserved.
//

import SwiftUI
import OSLog

private let logger = Logger(category: "BackButton")

struct BackButton: View {
	@Environment(ViewState.self) private var viewState
	
	var body: some View {
		Button("Back", systemImage: "chevron.left") {
			logger.debug("Back")
			viewState.pop()
		}
		.help("Back")
		.disabled(viewState.stack.count < 2)
	}
}
