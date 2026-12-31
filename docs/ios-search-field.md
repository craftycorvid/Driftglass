# iOS Search Field

The toolbar's search field doesn't handle Esc or keyboard dismissal properly on iOS. Analysis from September 2026; nothing implemented yet. Updated December 2026, when the field moved from the sidebar to the toolbar, and when iPhones got a tab bar.

This is only about the layout with the sidebar, on iPad and visionOS. With the tab bar, `SearchBar` in `TidalSwift/Top-Level Views/TabsView.swift` uses `.searchable` in the Search tab, similar to option 2.

## Current state

`SearchField` in `TidalSwift/Top-Level Views/TopDetailView.swift` is a toolbar item. Its text and focus are in `SearchFieldState`, because the toolbar creates the field anew whenever the page's own toolbar items change.

`@FocusState` has no effect inside a toolbar on macOS: setting it doesn't focus the field, and it doesn't change when the field is focused (seen on macOS 27). So macOS uses an `NSTextField` (`ToolbarTextField`) and the window's first responder, while iOS and visionOS use a plain `TextField` with a `@FocusState`. Four behaviors are built around the focus:

- When the window opens, `ContentView` gives up the initial focus, because AppKit gives it to the sidebar and Space should control playback right away. macOS only.
- Esc drops focus, so Space controls playback again. macOS only, through `cancelOperation(_:)`.
- `.focusedSceneValue(\.searchField, searchField)` lets the Find command (⌘F) in `TidalSwiftCommands` (`TidalSwift/TidalSwiftApp.swift`) focus the field.
- If the toolbar replaces the field during editing, for example because a page finished loading, the new one continues with the same selection. macOS only.

On iPad, pressing Esc on a hardware keyboard (e.g. Magic Keyboard) does nothing. It's also unverified whether the virtual keyboard dismisses as expected after submitting.

Deployment targets: macOS 14, iOS 17, visionOS 1.

## Option 1: `onKeyPress(.escape)` on iOS

Smallest change. `onKeyPress` is available from iOS 17, so it fits the `TextField` in the `#else` branch:

```swift
.onKeyPress(.escape) {
	isFocused = false
	return .handled
}
```

Open point: it's untested whether a focused `UITextField` on iPadOS passes Esc through to `onKeyPress`. The simulator can check this if its hardware keyboard is connected.

On macOS nothing changes. The field editor handles Esc as `cancelOperation`, which `ToolbarTextField` already hooks into.

## Option 2: `.searchable` on iOS only

Use `.searchable` on iOS and keep the custom field on macOS.

Pros on iOS:

- Esc from a hardware keyboard, the Cancel button and keyboard dismissal all work natively.
- The field goes into the navigation bar, which is the expected place on iPad.

Things to handle:

- Submitting goes through `.onSubmit(of: .search)`, which then sets `viewState.searchTerm` / opens a pasted `TidalLink` and selects `.search`, like the current `commit()`. `.searchable` is mainly meant for filtering the current view, but this works.
- ⌘F needs `.searchFocused(_:)`, which requires iOS 18. Below that, an `#available` fallback is needed and ⌘F won't focus the field.

## Why not `.searchable` on macOS too

- On macOS it's backed by `NSSearchField`, where Esc clears the text but keeps focus. "Esc, then Space plays" would break.
- ⌘F would need `.searchFocused(_:)`, which requires macOS 15, above the macOS 14 target.

## Virtual keyboard

Independent of the option chosen:

- A SwiftUI `TextField` on iOS is expected to close the keyboard on Return. Not verified yet.
- `.submitLabel(.search)` makes the Return key read "Search".
- `.scrollDismissesKeyboard(.interactively)` on the results lists lets scrolling dismiss the keyboard.

## Suggested order

Try Option 1 in the simulator first. If Esc doesn't reach `onKeyPress`, go with Option 2.
