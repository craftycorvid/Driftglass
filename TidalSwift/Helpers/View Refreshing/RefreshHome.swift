//
//  RefreshHome.swift
//  TidalSwift
//
//  Copyright © 2026 Melvin Gundlach. All rights reserved.
//

import Foundation
import TidalSwiftLib

/// The lists of the home page
struct HomeContent {
	let modules: [HomeFeedModule]
	let loadDate = Date()
	
	/// Tidal chooses other recommendations every time, so coming back to the page shouldn't change them right away
	var isCurrent: Bool {
		loadDate.timeIntervalSinceNow > -10 * 60
	}
}

extension ViewState {
	func home() {
		refreshTask?.cancel()
		
		let feed = homeFeed
		var view = TidalSwiftView(viewType: .home)
		guard homeContents[feed]?.isCurrent != true else {
			view.loadingState = .successful
			replaceCurrentView(with: view)
			return
		}
		view.loadingState = .loading
		replaceCurrentView(with: view)
		
		refreshTask = Task { [self] in
			await refreshHome(feed)
		}
	}
	
	private func refreshHome(_ feed: HomeFeed) async {
		let modules = await session.homeFeed(feed)
		
		guard !Task.isCancelled else { return }
		var view = TidalSwiftView(viewType: .home)
		if let modules {
			homeContents[feed] = HomeContent(modules: modules)
			view.loadingState = .successful
		} else {
			view.loadingState = .error
		}
		replaceCurrentView(with: view)
	}
}
