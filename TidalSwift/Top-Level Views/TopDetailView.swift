//
//  MasterDetailView.swift
//  TidalSwift
//
//  Created by Melvin Gundlach on 20.08.19.
//  Copyright © 2019 Melvin Gundlach. All rights reserved.
//

import SwiftUI
import TidalSwiftLib
import OSLog

private let logger = Logger(category: "TopDetailView")

struct TopDetailView: View {
	let session: Session
	let player: Player
	
	@Environment(ViewState.self) private var viewState
	
	init(session: Session, player: Player) {
		self.session = session
		self.player = player
	}
	
	var body: some View {
		let selectionBinding = Binding<ViewType?>(
			get: { viewState.stack.last?.viewType },
			set: { newValue in
				Task {
	//				print("Selection View: \(newValue?.rawValue ?? "nil")")
					viewState.clearStack()
					if let viewType = newValue {
						viewState.push(view: TidalSwiftView(viewType: viewType))
					}
				}
			})
		return NavigationSplitView {
			SidebarView(selection: selectionBinding)
				.navigationSplitViewColumnWidth(min: 170, ideal: 210, max: 320)
		} detail: {
			DetailView(selection: selectionBinding, session: session, player: player)
				.frame(minWidth: 850)
		}
		.frame(minHeight: 500)
	}
}

private struct SidebarView: View {
	@Binding var selection: ViewType?
	
	@Environment(ViewState.self) private var viewState
	@Environment(Offline.self) private var offline
	
	/// Stays while one of its pages is open, so removing the last item doesn't remove the selected row
	private var showsOffline: Bool {
		offline.hasContent || viewState.stack.contains { $0.viewType.isOffline }
	}
	
	var body: some View {
		List(selection: $selection) {
			Section {
				Label("Home", systemImage: "house").tag(ViewType.home)
				Label("New Releases", systemImage: "sparkles").tag(ViewType.newReleases)
				Label("My Mixes", systemImage: "square.stack.3d.up").tag(ViewType.myMixes)
			}
			Section {
				Label("Playlists", systemImage: "music.note.list").tag(ViewType.favoritePlaylists)
				Label("Albums", systemImage: "square.stack").tag(ViewType.favoriteAlbums)
				Label("Tracks", systemImage: "music.note").tag(ViewType.favoriteTracks)
				Label("Videos", systemImage: "play.rectangle").tag(ViewType.favoriteVideos)
				Label("Artists", systemImage: "music.mic").tag(ViewType.favoriteArtists)
			} header: {
				SidebarHeader("Collection")
			}
			if showsOffline {
				Section {
					Label("Playlists", systemImage: "music.note.list").tag(ViewType.offlinePlaylists)
					Label("Albums", systemImage: "square.stack").tag(ViewType.offlineAlbums)
					Label("Tracks", systemImage: "music.note").tag(ViewType.offlineTracks)
					Label("Videos", systemImage: "play.rectangle").tag(ViewType.offlineVideos)
				} header: {
					SidebarHeader("Offline")
				}
			}
		}
		.listStyle(.sidebar)
		.labelStyle(SidebarLabelStyle())
	}
}

private extension EnvironmentValues {
	/// macOS dims the text of the rows in an inactive window, but nothing with its own color
	var dimsSidebar: Bool {
		#if os(macOS)
		!appearsActive
		#else
		false
		#endif
	}
}

/// Gives the icons the color of the text instead of the accent color
private struct SidebarLabelStyle: LabelStyle {
	@Environment(\.dimsSidebar) private var dimsSidebar
	
	func makeBody(configuration: Configuration) -> some View {
		Label {
			configuration.title
		} icon: {
			configuration.icon
				.foregroundStyle(dimsSidebar ? Color.secondary : .primary)
		}
	}
}

/// The system's own header color is hard to read, with a contrast of only about 2:1
private struct SidebarHeader: View {
	let title: LocalizedStringKey
	
	@Environment(\.dimsSidebar) private var dimsSidebar
	
	init(_ title: LocalizedStringKey) {
		self.title = title
	}
	
	var body: some View {
		Text(title)
			.foregroundStyle(dimsSidebar ? AnyShapeStyle(Color.secondary) : AnyShapeStyle(.secondaryText))
	}
}

/// The text and focus of the search field. The toolbar creates the field anew when its items change, so they can't be kept in there.
@Observable
final class SearchFieldState {
	fileprivate var text = ""
	
	#if canImport(AppKit)
	@ObservationIgnored fileprivate weak var textField: NSTextField?
	/// Set while the toolbar replaces a field that is being edited, so the new one can carry on
	@ObservationIgnored fileprivate var interruptedSelection: NSRange?
	
	func focus() {
		textField?.window?.makeFirstResponder(textField)
	}
	
	fileprivate func endEditing() {
		textField?.window?.makeFirstResponder(nil)
	}
	
	fileprivate func resumeEditing() {
		guard let interruptedSelection, let textField, textField.window != nil else { return }
		self.interruptedSelection = nil
		focus()
		textField.currentEditor()?.selectedRange = interruptedSelection
	}
	#else
	fileprivate var isFocused = false
	
	func focus() {
		isFocused = true
	}
	
	fileprivate func endEditing() {
		isFocused = false
	}
	#endif
}

extension FocusedValues {
	/// Lets the Find command focus the search field
	@Entry var searchField: SearchFieldState?
}

/// Stays a text field instead of `.searchable`, see docs/ios-search-field.md
private struct SearchField: View {
	@Binding var selection: ViewType?
	@Bindable var state: SearchFieldState
	
	@Environment(ViewState.self) private var viewState
	
	#if !canImport(AppKit)
	@FocusState private var isFocused: Bool
	#endif
	
	var body: some View {
		HStack(spacing: 6) {
			Image(systemName: "magnifyingglass")
				.foregroundStyle(.secondary)
				.accessibilityHidden(true)
			#if canImport(AppKit)
			ToolbarTextField(state: state, onCommit: commit)
			#else
			TextField("Search", text: $state.text)
				.textFieldStyle(.plain)
				.focused($isFocused)
				.onSubmit(commit)
				.onChange(of: isFocused) {
					state.isFocused = isFocused
				}
				.onChange(of: state.isFocused) {
					isFocused = state.isFocused
				}
			#endif
		}
		.padding(.horizontal, 10)
		.frame(width: 220)
		.contentShape(.rect)
		.onTapGesture {
			state.focus()
		}
	}
	
	private func commit() {
		logger.debug("Search Commit: \(state.text)")
		if let link = TidalLink(string: state.text) {
			state.endEditing()
			state.text = ""
			viewState.open(link)
			return
		}
		viewState.searchTerm = state.text
		if !state.text.isEmpty /*&& searchTerm != viewState.lastSearchTerm*/ {
			selection = .search
		}
	}
}

#if canImport(AppKit)
/// `@FocusState` has no effect inside a toolbar on macOS, so this uses the window's first responder instead
private struct ToolbarTextField: NSViewRepresentable {
	let state: SearchFieldState
	let onCommit: () -> Void
	
	func makeNSView(context: Context) -> NSTextField {
		let textField = ReplaceableTextField()
		textField.state = state
		textField.placeholderString = String(localized: "Search")
		textField.isBordered = false
		textField.drawsBackground = false
		textField.focusRingType = .none
		textField.usesSingleLineMode = true
		textField.cell?.isScrollable = true
		textField.setContentHuggingPriority(.defaultLow, for: .horizontal)
		textField.setContentCompressionResistancePriority(.defaultLow, for: .horizontal)
		textField.delegate = context.coordinator
		state.textField = textField
		return textField
	}
	
	func updateNSView(_ textField: NSTextField, context: Context) {
		context.coordinator.parent = self
		if textField.stringValue != state.text {
			textField.stringValue = state.text
		}
	}
	
	func makeCoordinator() -> Coordinator {
		Coordinator(parent: self)
	}
	
	private final class ReplaceableTextField: NSTextField {
		weak var state: SearchFieldState?
		
		override func viewDidMoveToWindow() {
			super.viewDidMoveToWindow()
			Task { [state] in
				state?.resumeEditing()
			}
		}
	}
	
	final class Coordinator: NSObject, NSTextFieldDelegate {
		var parent: ToolbarTextField
		
		init(parent: ToolbarTextField) {
			self.parent = parent
		}
		
		func controlTextDidChange(_ notification: Notification) {
			guard let textField = notification.object as? NSTextField else { return }
			parent.state.text = textField.stringValue
		}
		
		func controlTextDidEndEditing(_ notification: Notification) {
			// The toolbar creates the new field before it removes the old one. If this is still the current one, the user ended the editing.
			guard notification.object as? NSTextField !== parent.state.textField else { return }
			parent.state.interruptedSelection = (notification.userInfo?["NSFieldEditor"] as? NSText)?.selectedRange
		}
		
		func control(_ control: NSControl, textView: NSTextView, doCommandBy commandSelector: Selector) -> Bool {
			switch commandSelector {
			case #selector(NSResponder.insertNewline(_:)):
				textView.selectAll(nil) // So the next search can replace the text
				parent.onCommit()
				return true
			case #selector(NSResponder.cancelOperation(_:)):
				// Esc gives up focus, so Space can control playback again
				parent.state.endEditing()
				return true
			default:
				return false
			}
		}
	}
}
#endif

private struct DetailView: View {
	@Binding var selection: ViewType?
	let session: Session
	let player: Player
	
	@Environment(ViewState.self) private var viewState
	@Environment(TidalSwiftAppModel.self) private var appModel
	@Environment(\.accessibilityReduceMotion) private var reduceMotion
	
	@State private var searchField = SearchFieldState()
	
	var body: some View {
		HStack(spacing: 0) {
			PageView(session: session, player: player)
				.frame(maxWidth: .infinity, maxHeight: .infinity)
				// Next to the page instead of around it, as its items would otherwise come before those of the page
				.overlay {
					Color.clear
						.allowsHitTesting(false)
						.toolbar {
							searchToolbar
						}
				}
			if let panel = appModel.sidePanel {
				SidePanelView(panel: panel, session: session, player: player)
					.frame(width: 320)
					.padding([.top, .trailing], 8)
					.transition(.move(edge: .trailing).combined(with: .opacity))
			}
		}
		.animation(reduceMotion ? nil : .smooth(duration: 0.25), value: appModel.sidePanel)
		.safeAreaInset(edge: .bottom, spacing: 0) {
			PlayerInfoView(session: session, player: player)
				.padding(8)
		}
		.focusedSceneValue(\.searchField, searchField)
		.background {
			Color.pageBackground
				.ignoresSafeArea()
		}
		.toolbar {
			ToolbarItem(placement: .navigation) {
				BackButton()
			}
			if let loadingState = viewState.stack.last?.loadingState, loadingState != .successful {
				ToolbarItem {
					LoadingSpinner(size: 16)
						.padding(.horizontal, 6)
				}
				toolbarSpacer
			}
		}
	}
	
	@ToolbarContentBuilder private var searchToolbar: some ToolbarContent {
		toolbarSpacer
		ToolbarItem {
			SearchField(selection: $selection, state: searchField)
		}
	}
	
	/// Gives the items on both sides their own glass
	@ToolbarContentBuilder private var toolbarSpacer: some ToolbarContent {
		#if os(visionOS)
		ToolbarItemGroup {}
		#else
		if #available(anyAppleOS 26.0, *) {
			ToolbarSpacer(.fixed)
		}
		#endif
	}
}

/// The view on top of the stack
private struct PageView: View {
	let session: Session
	let player: Player
	
	@Environment(ViewState.self) private var viewState
	
	var body: some View {
		Group {
			if let viewType = viewState.stack.last?.viewType {
				Group {
					// Search
					if viewType == .search {
						SearchView(session: session, player: player)
					}
					
					// Discover
					else if viewType == .home {
						HomeView(session: session, player: player)
					} else if viewType == .newReleases {
						NewReleases(session: session, player: player)
					} else if viewType == .myMixes {
						MyMixes(session: session, player: player)
					}
					
					// Favorites
					else if viewType == .favoritePlaylists || viewType == .playlistFolder {
						FavoritePlaylists(session: session, player: player)
					} else if viewType == .favoriteAlbums {
						FavoriteAlbums(session: session, player: player)
					} else if viewType == .favoriteTracks {
						FavoriteTracks(session: session, player: player)
					} else if viewType == .favoriteVideos {
						FavoriteVideos(session: session, player: player)
					} else if viewType == .favoriteArtists {
						FavoriteArtists(session: session, player: player)
					}
					
					else if viewType == .offlinePlaylists {
						OfflinePlaylistsView(session: session, player: player)
					} else if viewType == .offlineAlbums {
						OfflineAlbumsView(session: session, player: player)
					} else if viewType == .offlineTracks {
						OfflineTracksView(session: session, player: player)
					} else if viewType == .offlineVideos {
						OfflineVideosView(session: session, player: player)
					}
					
					// Single Things
					else if viewType == .artist {
						ArtistView(session: session, player: player, viewState: viewState)
							// Another artist starts at the top
							.id(viewState.stack.last?.artist?.id)
					} else if viewType == .album {
						AlbumView(session: session, player: player)
							// Another version of the album starts at the top
							.id(viewState.stack.last?.album?.id)
					} else if viewType == .playlist {
						PlaylistView(session: session, player: player)
					} else if viewType == .mix {
						MixPlaylistView(session: session, player: player)
					}
				}
			} else {
				Color.clear
					.pageTitle("Driftglass")
			}
		}
	}
}
