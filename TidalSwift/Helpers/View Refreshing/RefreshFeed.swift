//
//  RefreshFeed.swift
//  TidalSwift
//
//  Created by Melvin Gundlach on 01.08.20.
//  Copyright © 2020 Melvin Gundlach. All rights reserved.
//

import Foundation
import TidalSwiftLib

extension ViewState {
	func feed() {
		var view = TidalSwiftView(viewType: .feed)
		view.albums = cache.feed
		view.loadingState = .loading
		replaceCurrentView(with: view)
		
		refreshTask?.cancel()
		refreshTask = Task { [self] in
			await refreshFeed()
		}
	}
	
	func refreshFeed() async {
		let albums = await session.feed()?.map(\.album)
		
		guard !Task.isCancelled else { return }
		var view = TidalSwiftView(viewType: .feed)
		if albums != nil {
			view.albums = albums
			view.loadingState = .successful
			cache.feed = albums
		} else {
			view.albums = cache.feed
			view.loadingState = .error
		}
		
		replaceCurrentView(with: view)
	}
}
