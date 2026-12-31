//
//  PageStackTests.swift
//  TidalSwiftTests
//

import Testing
import TidalSwiftLib

/// The open pages, with and without a tab bar
struct PageStackTests {
	private func stack(_ viewTypes: ViewType..., hasTabs: Bool = true) -> PageStack {
		var stack = PageStack()
		stack.views = viewTypes.map { TidalSwiftView(viewType: $0) }
		if hasTabs {
			stack.useTabs()
		}
		return stack
	}
	
	private func viewTypes(_ stack: PageStack, in tab: AppTab) -> [ViewType] {
		stack.pages(in: tab).map(\.view.viewType)
	}
	
	// MARK: Pages
	
	@Test func pagesKeepTheirStateWhileTheyAreOnTheStack() {
		var stack = stack(.favoriteAlbums, hasTabs: false)
		let page = stack.pages[0]
		stack.views.append(TidalSwiftView(viewType: .album, album: TestData.album(1)))
		stack.views[0].albums = [TestData.album(1)]
		#expect(stack.pages.count == 2)
		#expect(stack.pages[0] === page)
		#expect(page.view.albums?.count == 1)
		
		stack.views.removeLast()
		#expect(stack.pages.count == 1)
		#expect(stack.pages[0] === page)
	}
	
	/// It's still visible while it moves away
	@Test func closedPageKeepsItsContent() {
		var stack = stack(.favoriteAlbums, .album, hasTabs: false)
		stack.views[1].album = TestData.album(1)
		let page = stack.pages[1]
		stack.views.removeLast()
		#expect(page.view.album?.id == 1)
		#expect(stack.views.map(\.viewType) == [.favoriteAlbums])
	}
	
	@Test func hasNoTabsUntilTheyAreUsed() {
		var stack = stack(.favoriteAlbums, hasTabs: false)
		stack.select(.home)
		#expect(stack.tab == nil)
		#expect(stack.views.map(\.viewType) == [.favoriteAlbums])
	}
	
	// MARK: Tabs
	
	@Test func startsWithTheFirstPageOfEveryTab() {
		let stack = stack()
		#expect(stack.tab == .home)
		for tab in AppTab.allCases {
			#expect(viewTypes(stack, in: tab) == [tab.root])
		}
	}
	
	@Test func everyTabKeepsItsPages() {
		var stack = stack()
		stack.views.append(TidalSwiftView(viewType: .album, album: TestData.album(1)))
		let homePages = stack.pages
		
		stack.select(.library)
		stack.views.append(TidalSwiftView(viewType: .favoriteTracks))
		#expect(stack.tab == .library)
		#expect(viewTypes(stack, in: .library) == [.library, .favoriteTracks])
		#expect(viewTypes(stack, in: .home) == [.home, .album])
		
		stack.select(.home)
		#expect(stack.pages == homePages)
		#expect(viewTypes(stack, in: .library) == [.library, .favoriteTracks])
	}
	
	@Test func selectingTheSameTabChangesNothing() {
		var stack = stack(.feed, .album)
		stack.select(.feed)
		#expect(stack.tab == .feed)
		#expect(stack.views.map(\.viewType) == [.feed, .album])
	}
	
	/// Such as the pages of the last launch
	@Test(arguments: [
		([.home, .album], .home, [.home, .album]),
		([.feed], .feed, [.feed]),
		([.search, .artist], .search, [.search, .artist]),
		([.library, .favoriteAlbums], .library, [.library, .favoriteAlbums]),
		([.favoriteAlbums, .album], .library, [.library, .favoriteAlbums, .album]),
		([.offlineTracks], .library, [.library, .offlineTracks]),
		([.artist], .library, [.library, .artist]),
	] as [([ViewType], AppTab, [ViewType])])
	func sortsOpenPagesIntoTheirTab(viewTypes: [ViewType], tab: AppTab, expected: [ViewType]) {
		var stack = stack()
		stack.views = viewTypes.map { TidalSwiftView(viewType: $0) }
		stack.useTabs()
		#expect(stack.tab == tab)
		#expect(stack.views.map(\.viewType) == expected)
		for otherTab in AppTab.allCases where otherTab != tab {
			#expect(self.viewTypes(stack, in: otherTab) == [otherTab.root])
		}
	}
	
	@Test func sidebarKeepsTheSelectedTabWithoutTheLibrarysList() {
		var library = stack(.library, .favoriteAlbums, .album)
		let page = library.pages[1]
		library.useSidebar()
		#expect(library.tab == nil)
		#expect(library.views.map(\.viewType) == [.favoriteAlbums, .album])
		#expect(library.pages[0] === page)
		
		var home = stack(.home, .album)
		home.useSidebar()
		#expect(home.views.map(\.viewType) == [.home, .album])
	}
	
	@Test func everyTabStartsOverAfterRemovingAll() {
		var tabs = stack(.library, .favoriteAlbums)
		tabs.select(.feed)
		tabs.removeAll()
		#expect(tabs.tab == .home)
		for tab in AppTab.allCases {
			#expect(viewTypes(tabs, in: tab) == [tab.root])
		}
		
		var sidebar = stack(.favoriteAlbums, hasTabs: false)
		sidebar.removeAll()
		#expect(sidebar.pages.isEmpty)
		#expect(sidebar.tab == nil)
	}
}
