//
//  TabsView.swift
//  TidalSwift
//
//  Copyright © 2026 Melvin Gundlach. All rights reserved.
//

#if os(iOS)
import SwiftUI
import TidalSwiftLib

/// The layout for an iPhone, with a tab bar instead of the sidebar and a small player above it
struct TabsView: View {
	let session: Session
	let player: Player
	
	@Environment(ViewState.self) private var viewState
	
	var body: some View {
		@Bindable var viewState = viewState
		
		Group {
			if #available(iOS 26.0, *) {
				tabView
					.tabBarMinimizeBehavior(.onScrollDown)
					.tabViewBottomAccessory {
						MiniPlayerAccessory(session: session, player: player)
					}
			} else {
				tabView
			}
		}
		.sheet(isPresented: $viewState.showsNowPlaying) {
			NowPlayingView(session: session, player: player)
		}
		.environment(\.isCompact, true)
	}
	
	private var selection: Binding<AppTab> {
		Binding {
			viewState.tab ?? .home
		} set: { tab in
			viewState.select(tab)
		}
	}
	
	@ViewBuilder private var tabView: some View {
		if #available(iOS 18.0, *) {
			TabView(selection: selection) {
				Tab(AppTab.home.title, systemImage: AppTab.home.systemImage, value: .home) {
					pages(of: .home)
				}
				Tab(AppTab.feed.title, systemImage: AppTab.feed.systemImage, value: .feed) {
					pages(of: .feed)
				}
				Tab(AppTab.library.title, systemImage: AppTab.library.systemImage, value: .library) {
					pages(of: .library)
				}
				Tab(AppTab.search.title, systemImage: AppTab.search.systemImage, value: .search, role: .search) {
					pages(of: .search)
				}
			}
		} else {
			TabView(selection: selection) {
				ForEach(AppTab.allCases, id: \.self) { tab in
					pages(of: tab)
						.tabItem {
							Label(tab.title, systemImage: tab.systemImage)
						}
						.tag(tab)
				}
			}
		}
	}
	
	private func pages(of tab: AppTab) -> some View {
		TabPages(tab: tab, session: session, player: player)
	}
}

/// The small player at the tab bar, which has less space for it while it's minimized
@available(iOS 26.0, *)
private struct MiniPlayerAccessory: View {
	let session: Session
	let player: Player
	
	@Environment(\.tabViewBottomAccessoryPlacement) private var placement
	@Environment(\.verticalSizeClass) private var verticalSizeClass
	
	var body: some View {
		// In landscape, there's enough space for everything between the tab and the search button
		MiniPlayer(session: session, player: player, isNarrow: placement == .inline && verticalSizeClass != .compact)
	}
}

private extension AppTab {
	var title: LocalizedStringKey {
		switch self {
		case .home: "Home"
		case .feed: "Feed"
		case .library: "Library"
		case .search: "Search"
		}
	}
	
	var systemImage: String {
		switch self {
		case .home:
			"house"
		case .feed:
			"bell"
		case .library:
			if #available(iOS 26.0, *) {
				"music.note.square.stack"
			} else {
				"square.stack"
			}
		case .search:
			"magnifyingglass"
		}
	}
}

/// The pages of a tab on top of each other
private struct TabPages: View {
	let tab: AppTab
	let session: Session
	let player: Player
	
	@Environment(ViewState.self) private var viewState
	
	private var path: Binding<[PageState]> {
		Binding {
			Array(viewState.pages(in: tab).dropFirst())
		} set: { path in
			// Opening pages is up to the view state, so this only goes back
			guard tab == viewState.tab else { return }
			viewState.pop(toCount: path.count + 1)
		}
	}
	
	var body: some View {
		NavigationStack(path: path) {
			Group {
				if let page = viewState.pages(in: tab).first {
					switch tab {
					case .home, .library:
						view(of: page)
							.toolbar {
								ToolbarItem {
									SettingsButton()
								}
							}
					case .feed:
						view(of: page)
					case .search:
						view(of: page)
							.modifier(SearchBar())
					}
				}
			}
			.navigationDestination(for: PageState.self) { page in
				view(of: page)
			}
		}
	}
	
	private func view(of page: PageState) -> some View {
		PageView(page: page, session: session, player: player)
			.toolbar {
				if page.view.loadingState != .successful {
					ToolbarItem {
						LoadingSpinner(page.view.loadingState, size: 16)
							.padding(.horizontal, 6)
					}
				}
			}
			.safeAreaInset(edge: .bottom, spacing: 0) {
				// Newer versions have a place for it at the tab bar
				if #unavailable(iOS 26.0) {
					MiniPlayer(session: session, player: player)
						.frame(height: 56)
						.glassSurface(in: RoundedRectangle(cornerRadius: 16))
						.padding(8)
				}
			}
	}
}

/// Searches when it's submitted, or opens a pasted link
private struct SearchBar: ViewModifier {
	@Environment(ViewState.self) private var viewState
	@State private var text = ""
	
	func body(content: Content) -> some View {
		content
			.searchable(text: $text, placement: .navigationBarDrawer(displayMode: .always), prompt: "Search")
			.onSubmit(of: .search, search)
			.onChange(of: text) {
				if text.isEmpty {
					search()
				}
			}
			.task {
				// The results of the last launch are still there
				if text.isEmpty {
					text = viewState.searchTerm
				}
			}
	}
	
	private func search() {
		if let link = TidalLink(string: text) {
			text = ""
			viewState.open(link)
			return
		}
		guard viewState.searchTerm != text else { return }
		viewState.searchTerm = text
		viewState.refreshCurrentView(ifShowing: .search)
	}
}
#endif
