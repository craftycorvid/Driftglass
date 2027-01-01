//
//  View+Confirmation.swift
//  TidalSwift
//
//  Copyright © 2027 Melvin Gundlach. All rights reserved.
//

import SwiftUI

extension View {
	/// Asks before logging out, as that can't be undone
	func logoutConfirmation(isPresented: Binding<Bool>, logout: @escaping () -> Void) -> some View {
		alert("Log Out?", isPresented: isPresented) {
			Button("Log Out", role: .destructive, action: logout)
			Button("Cancel", role: .cancel) {}
		} message: {
			Text("This removes your logins, all offline content and Driftglass's settings from this \(deviceName).")
		}
	}
	
	/// Asks before removing everything that's available offline, as that can't be undone
	func offlineRemovalConfirmation(isPresented: Binding<Bool>, remove: @escaping () -> Void) -> some View {
		alert("Remove All Offline Content?", isPresented: isPresented) {
			Button("Remove", role: .destructive, action: remove)
			Button("Cancel", role: .cancel) {}
		} message: {
			Text("This deletes all offline tracks, albums, playlists and videos from this \(deviceName) and stops keeping the tracks in your collection offline.")
		}
	}
}

/// Like "iPhone"
private var deviceName: String {
	#if os(macOS)
	"Mac"
	#else
	UIDevice.current.model
	#endif
}
