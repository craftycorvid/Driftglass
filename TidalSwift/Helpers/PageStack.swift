//
//  PageStack.swift
//  TidalSwift
//
//  Copyright © 2026 Melvin Gundlach. All rights reserved.
//

import Foundation

/// The tabs that replace the sidebar on an iPhone
nonisolated enum AppTab: CaseIterable {
	case home
	case feed
	case library
	case search
	
	/// The tab with pages that start with this one. Pages without a tab of their own are part of the library.
	init(startingWith viewType: ViewType) {
		self = Self.allCases.first { $0.root == viewType } ?? .library
	}
	
	/// The page the tab starts with
	var root: ViewType {
		switch self {
		case .home: .home
		case .feed: .feed
		case .library: .library
		case .search: .search
		}
	}
}

/// The open pages, with the visible one last. With a tab bar, every tab has its own.
struct PageStack {
	/// The pages of the selected tab, or all without a tab bar
	private(set) var pages: [PageState] = []
	/// The selected tab, or nil without a tab bar
	private(set) var tab: AppTab?
	/// The pages of the other tabs
	private var otherPages: [AppTab: [PageState]] = [:]
	
	/// What the pages show. A page keeps its state for as long as it's on the stack.
	var views: [TidalSwiftView] {
		get {
			pages.map(\.view)
		}
		set {
			if pages.count > newValue.count {
				pages.removeLast(pages.count - newValue.count)
			}
			for (page, view) in zip(pages, newValue) {
				page.view = view
			}
			pages += newValue.dropFirst(pages.count).map(PageState.init)
		}
	}
	
	func pages(in tab: AppTab) -> [PageState] {
		tab == self.tab ? pages : otherPages[tab] ?? []
	}
	
	/// Does nothing without a tab bar
	mutating func select(_ newTab: AppTab) {
		guard let tab, tab != newTab else { return }
		otherPages[tab] = pages
		pages = otherPages.removeValue(forKey: newTab) ?? []
		self.tab = newTab
	}
	
	/// Sorts the open pages into the tab they belong to. The others start with their first page.
	mutating func useTabs() {
		let tab = pages.first.map { AppTab(startingWith: $0.view.viewType) } ?? .home
		if pages.first?.view.viewType != tab.root {
			pages.insert(PageState(view: TidalSwiftView(viewType: tab.root)), at: 0)
		}
		self.tab = tab
		otherPages[tab] = nil
		for otherTab in AppTab.allCases where otherTab != tab && otherPages[otherTab] == nil {
			otherPages[otherTab] = [PageState(view: TidalSwiftView(viewType: otherTab.root))]
		}
	}
	
	/// Keeps only the pages of the selected tab, without the library's list, which the sidebar has itself
	mutating func useSidebar() {
		tab = nil
		otherPages = [:]
		if pages.first?.view.viewType == .library {
			pages.removeFirst()
		}
	}
	
	/// Closes all pages. With a tab bar, every tab starts over.
	mutating func removeAll() {
		pages = []
		otherPages = [:]
		if tab != nil {
			useTabs()
		}
	}
}
