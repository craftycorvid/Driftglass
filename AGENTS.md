# Repository Guidelines

## About This Project

Driftglass is a macOS Tidal Music Streaming Client written in Swift, a fork of [TidalSwift](https://github.com/melgu/TidalSwift) with a Liquid Glass UI. It supports streaming, offline playback, downloads, lyrics, new releases from favorite artists, and playlist management — all via the unofficial Tidal API.

## Project Structure & Module Organization

`TidalSwift` contains the macOS app target (views, UI helpers, assets, and app lifecycle code). The folder and type names like `TidalSwiftAppModel` keep the original name, so changes from the original project still merge. Everything users see says Driftglass.
The API/client library (session endpoints, codable models, downloads, metadata, and networking) lives in its own repo, [TidalSwiftLib](https://github.com/melgu/TidalSwiftLib), usually checked out next to this one at `../TidalSwiftLib`. The `tidal` command line tool and its MCP server live in [TidalSwiftCLI](https://github.com/melgu/TidalSwiftCLI), which depends on the library as well. Each repo has its own guidelines; read the library's `AGENTS.md` before changing it.
`Driftglass.xcodeproj` defines the shared `Driftglass` scheme. The app is released for macOS only for now. iOS and visionOS versions are planned but still need UI work. The target already supports both and has to keep compiling for them: guard AppKit code with `#if canImport(AppKit)` and check new code with an iOS and a visionOS Simulator build. For now it depends on [a fork of TidalSwiftLib](https://github.com/craftycorvid/TidalSwiftLib), pinned to the last commit of its `play-reporting` branch, which adds the lists of the artist and album pages, the home page, the feed and play reporting. Before that branch is rebased or deleted, pin the app to another commit. Once the original library has these additions, the app should depend on it again by its GitHub URL, up to the next minor version, as the library is below 1.0.0 and a minor version can break its API.
`TidalSwift/AppIcon.icon` is the app icon for all platforms, edited with Icon Composer. The `Icon` image in the asset catalog and `README.assets/Icon*.png` are renders of it, so export them again after changing it.
`README.assets` stores images used in project documentation, not runtime app assets.
`dmg` holds the background and window layout of the disk image `release.sh` makes. `DS_Store` is the `.DS_Store` Finder saved for a volume named Driftglass, without the path of the image it was made with. Finder adds that path, so take it out again after changing the layout.
`docs` holds developer notes: API research, investigations, and plans for larger changes. Check it for background before working on a related area, and add findings there that are worth keeping but don't belong in code comments.

Keep app-facing code in `TidalSwift/...` and platform-agnostic API/domain logic in TidalSwiftLib. A change that spans both needs a commit in each repo. To work on both at once, drag the `../TidalSwiftLib` folder into the project in Xcode: a local package with the same name replaces the GitHub one until it's removed again, which must happen before committing. Then release a new library version and raise the app's requirement to it (File › Packages › Update to Latest Package Versions, or the package's settings for a new minor version).

## Architecture

### Key Subsystems

**Networking (TidalSwiftLib):** All Tidal API calls go through the library's `Session`, which holds auth state and stores the login in the login keychain under the `keychainService` passed to it. The app uses its bundle identifier.

**State Management (`TidalSwift/Helpers/`):**
- `ViewState.swift` — navigation stack, view history, and per-view cached content
- `PageStack.swift` — the open pages behind `ViewState`. With a tab bar, every tab has its own.
- `PageState.swift` — a page on the stack with its content, and how it was left (scroll position, opened sections), so going back restores it. Pages use `PageScrollView` instead of `ScrollView` for this.
- `PlaybackInfo.swift` — observable playback metadata (current track, position)
- `QueueInfo.swift` — observable queue state
- `SortingState.swift` — observable sort preferences

All state objects are `@Observable` classes, injected with `.environment(_:)` and read via `@Environment(Type.self)` (or passed directly, with `@Bindable` where a view needs bindings). Persisted properties set an `@ObservationIgnored` `hasUnsavedChanges` flag in `didSet`. `TidalSwiftAppModel` in `TidalSwiftApp.swift` owns all instances and saves flagged state to UserDefaults via JSON encoding from a 10-second task loop and on app quit. The project doesn't use Combine.

**Layouts (`TidalSwift/Top-Level Views/TopDetailView.swift`):** The Mac, visionOS and wide iPad windows have the sidebar and the player bar. An iPhone and narrow iPad windows have `TabsView` instead, with the tabs Home, Feed, Library and Search, a small player above them and `NowPlayingView` as a sheet. From iOS 26 on, the tab bar minimizes when scrolling down and the small player moves into it. Views that need another layout there read `@Environment(\.isCompact)`, not the size class, as an iPhone in landscape can have a regular one. Pages read their content from `@Environment(PageState.self)`, not from the top of the stack: with tabs, several pages exist at the same time. Use `onDoubleClick` for playing cards, so a single tap doesn't wait for a second one on an iPhone.

**Settings (`TidalSwift/Top-Level Views/SettingsView.swift`):** The Mac has a settings window with a tab for each group, the other platforms have a page with all groups, opened by a gear button. Add new settings to one of the groups. Many are in the menu bar as well, and both change them through `TidalSwiftAppModel`. Logging out has to set them back, as it promises to remove them.

**Player (`TidalSwift/Player.swift`):** `AVPlayer` wrapper that loads and plays the tracks of the queue, and handles repeat and unavailable tracks. The queue itself, with its order, shuffle and current track, is only changed through the methods of `QueueInfo`. Streams and track lists come from a `PlayerSource`, in the app `LibraryPlayerSource`.

**Error handling (`TidalSwift/Helpers/ErrorHandling.swift`):** Views report errors the user should know about through the `handleError` environment action, mostly with `handleError.task { … }`, and `.alertErrorHandling()` shows them in an alert. Each window needs it on its own; `ResizableWindowControllerFactory` adds it. Menu items use the `handleError` of `TidalSwiftAppModel`.

**Favorites (`TidalSwift/Helpers/FavoritesState.swift`):** Observable IDs of all favorites. Changes show right away and are taken back if Tidal doesn't accept them, which `OptimisticSet` takes care of.

**Offline (`TidalSwift/Offline.swift`):** Keeps favorite tracks, albums, playlists and videos in the Music folder for offline playback and syncs them. It's app-only, owned by `TidalSwiftAppModel` and read via `@Environment(Offline.self)`, so a library user can't start a sync that deletes the offline files.

**Play Reporting (`TidalSwift/PlayReporter.swift`):** Tells Tidal what was played, unless it's turned off in the Account menu. `Player` tells it when a track starts, stops, seeks and ends, the library measures and sends the plays. Unreported plays are kept in UserDefaults until Tidal confirms them. `QueueInfo.sources` holds what the tracks were played from, so pass a `source` when adding the tracks of an album, playlist, mix or artist to the queue.

**Downloads (TidalSwiftLib):** The library downloads and tags tracks, albums, artists, playlists and videos into the destination given by `DownloadOptions`, which also sets audio quality and Dolby Atmos. The app passes its offline settings and the Downloads folder.

### Swift Package Manager Dependencies

- `TidalSwiftLib` — the Tidal API, models and downloads
- `UpdateNotification` — in-app update checking

## Build, Test, and Development Commands

Use Xcode's MCP if possible.

- `open Driftglass.xcodeproj`
  Open the project in Xcode.
- `xcodebuild -project Driftglass.xcodeproj -scheme Driftglass -configuration Debug build`
  Build the macOS app from CLI.
- `xcodebuild test -project Driftglass.xcodeproj -scheme Driftglass -destination 'platform=macOS'`
  Run the unit tests.

`TidalSwiftTests` has unit tests for the app's logic, written with Swift Testing and run on macOS only. They run without the app, as starting it would use the stored login and sync the offline library, which can delete files. So the target compiles the app files it tests itself: add a new one to it in the file inspector, and keep logic worth testing in files that don't need the session, `Offline` or views. The player is tested with a real `AVPlayer` that plays silence, and gets everything else through the protocols in `PlayerDependencies.swift`. Tests must not touch the user's data: pass `MemoryDefaults` instead of the standard user defaults.

`TidalSwiftTests/Fixtures` has stored data as released versions wrote it, with made-up content. When the format of stored data changes, including the library's models in it, add a fixture written by the last release and leave the existing ones as they are, so every version's data stays readable. The ones named `Driftglass-…` are from releases of this app, the others from TidalSwift's.

If `xcodebuild` fails due to local simulator/cache issues, build directly in Xcode and capture the exact error in the PR.

## Coding Style & Naming Conventions

Indent with tabs, one per level, never spaces. Xcode and many tools default to four spaces, so check new code. `.editorconfig` encodes this for editors that support it.
Types use `UpperCamelCase`; functions/properties use `lowerCamelCase`; file names match the primary type/feature (`ArtistView.swift`, `SearchResults.swift`).
Prefer `async/await` over callback-style APIs for new async work (the codebase was recently migrated from callbacks).
Never mess with indentation or whitespace on unrelated lines, but make sure that new or edited blocks have correct indentation.
Blank lines inside a type or function carry the indentation of the surrounding block (e.g. a single tab between two methods), they are not left empty. Only blank lines at the top level of a file are empty. Editors and tools tend to strip this whitespace, so check the diff of new or edited code for bare blank lines (`git diff | grep -n '^+$'`).
Default Actor Isolation is set to `MainActor` and Approachable Concurrency is enabled.
Log with OSLog instead of `print`: declare `private let logger = Logger(category: "<FileName>")` per file, using the `Logger(category:)` init in `TidalSwift/Helpers/Logger.swift` (subsystem `boo.corvid.driftglass`). Log tokens, credentials and request headers only with `privacy: .private`, never `.public`.

## Commit & Pull Request Guidelines

Match the existing commit style: short, imperative, and specific (`Fix login`, `Update Xcode project`, `Bump build number`).
Keep commits scoped to one logical change.
PRs should include:
- concise summary of user-visible/technical changes
- linked issue (if available)
- manual test notes
- screenshots or recordings for UI changes

Issues and pull requests for the original projects have to follow their own contributing guidelines, including an AI policy: [TidalSwift](https://github.com/melgu/TidalSwift/blob/main/CONTRIBUTING.md), [TidalSwiftLib](https://github.com/melgu/TidalSwiftLib/blob/main/CONTRIBUTING.md). If you're an agent, tell the user about them before preparing one: they have to disclose the use of AI, understand the change, review everything before it's posted, and test it themselves with a real Tidal account. Anything beyond a small fix needs an issue first.

## Security & Configuration Tips

Do not add personal tokens, account data, or local secrets to commits.
Auth and API changes belong in TidalSwiftLib, whose `Config.swift` holds sensitive integration settings.
