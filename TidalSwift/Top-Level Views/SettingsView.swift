//
//  SettingsView.swift
//  TidalSwift
//
//  Copyright © 2027 Melvin Gundlach. All rights reserved.
//

import SwiftUI
import TidalSwiftLib

/// All settings on one page, for the platforms without a settings window
struct SettingsView: View {
	var body: some View {
		Form {
			PlaybackSettings()
			OfflineSettings()
			AccountSettings()
			GeneralSettings()
		}
		.formStyle(.grouped)
		.pageTitle("Settings")
	}
}

#if os(macOS)
/// The content of the settings window, with a tab for each group
struct SettingsTabs: View {
	@Environment(TidalSwiftAppModel.self) private var appModel
	
	var body: some View {
		TabView {
			tab("General", systemImage: "gearshape") {
				GeneralSettings()
			}
			tab("Playback", systemImage: "hifispeaker") {
				PlaybackSettings()
			}
			tab("Offline", systemImage: "arrow.down.circle") {
				OfflineSettings()
			}
			tab("Account", systemImage: "person.crop.circle") {
				AccountSettings()
			}
		}
		.frame(width: 500)
		.background(WindowReader { window in
			if let window {
				appModel.settingsWindow = window
			}
		})
	}
	
	private func tab(_ title: LocalizedStringKey, systemImage: String, @ViewBuilder content: () -> some View) -> some View {
		Form {
			content()
		}
		.formStyle(.grouped)
		// The window gets the height of the tab
		.scrollDisabled(true)
		.fixedSize(horizontal: false, vertical: true)
		.tabItem {
			Label(title, systemImage: systemImage)
		}
	}
}
#else
/// Opens the settings
struct SettingsButton: View {
	@Environment(ViewState.self) private var viewState
	
	var body: some View {
		Button("Settings", systemImage: "gearshape") {
			guard viewState.stack.last?.viewType != .settings else { return }
			viewState.push(view: TidalSwiftView(viewType: .settings))
		}
	}
}
#endif

/// The choices of an audio quality picker.
/// Only the Hi-Res login gets Max and the Low qualities, so without it they stay visible, but disabled.
struct AudioQualityOptions: View {
	let loginKinds: Set<LoginKind>
	
	var body: some View {
		let hasHiResLogin = loginKinds.contains(.pkce)
		Text("Low (96 kbps)").tag(AudioQuality.low)
			.selectionDisabled(!hasHiResLogin)
		Text("Low (320 kbps)").tag(AudioQuality.medium)
			.selectionDisabled(!hasHiResLogin)
		Text("High (Lossless)").tag(AudioQuality.high)
		Text("Max (Hi-Res Lossless)").tag(AudioQuality.max)
			.selectionDisabled(!hasHiResLogin)
	}
}

// MARK: - Groups

private struct PlaybackSettings: View {
	@Environment(TidalSwiftAppModel.self) private var appModel
	
	var body: some View {
		Section {
			Picker("Audio Quality", selection: Binding(
				get: { appModel.player.nextAudioQuality },
				set: { appModel.setAudioQuality($0) }
			)) {
				AudioQualityOptions(loginKinds: appModel.loginInfo.loginKinds)
			}
			Toggle("Prefer Dolby Atmos", isOn: Binding(
				get: { appModel.player.preferDolbyAtmos },
				set: { _ in appModel.togglePreferDolbyAtmos() }
			))
		} header: {
			SettingsHeader("Playback")
		} footer: {
			SettingsFooter(["Changes apply from the next track on.", missingLogin].compactMap { $0 }.joined(separator: " "))
		}
	}
	
	/// What the other login is needed for, if there's only one
	private var missingLogin: String? {
		switch appModel.loginInfo.loginKinds {
		case [.device]: "Low and Max need the Hi-Res login, which you can add under Account."
		case [.pkce]: "Dolby Atmos needs the Dolby Atmos login, which you can add under Account."
		default: nil
		}
	}
}

private struct OfflineSettings: View {
	@Environment(TidalSwiftAppModel.self) private var appModel
	@Environment(Offline.self) private var offline
	
	@AppStorage("SaveFavoritesOffline") private var saveFavoritesOffline = false
	@State private var confirmsRemoval = false
	
	var body: some View {
		Section {
			Picker("Audio Quality", selection: Binding(
				get: { appModel.offlineAudioQuality },
				set: { appModel.setOfflineAudioQuality($0) }
			)) {
				AudioQualityOptions(loginKinds: appModel.loginInfo.loginKinds)
			}
			Toggle("Prefer Dolby Atmos", isOn: Binding(
				get: { appModel.offlinePreferDolbyAtmos },
				set: { _ in appModel.toggleOfflinePreferDolbyAtmos() }
			))
		} header: {
			SettingsHeader("Offline")
		} footer: {
			SettingsFooter("Also used for downloads. Changes replace the offline music you already have.")
		}
		Section {
			Toggle("Keep Collection Tracks Offline", isOn: Binding(
				get: { saveFavoritesOffline },
				set: { isOn in
					saveFavoritesOffline = isOn
					offline.asyncSyncFavoriteTracks()
				}
			))
		} footer: {
			SettingsFooter("Downloads every track in your collection, also the ones you add later.")
		}
		Section {
			SettingsButtons {
				Button("Remove All Offline Content…", role: .destructive) {
					confirmsRemoval = true
				}
				.disabled(!offline.hasContent)
				.offlineRemovalConfirmation(isPresented: $confirmsRemoval) {
					appModel.removeAllOfflineContent()
				}
			}
		}
	}
}

private struct AccountSettings: View {
	@Environment(TidalSwiftAppModel.self) private var appModel
	
	@State private var confirmsLogout = false
	
	private var loginKinds: Set<LoginKind> {
		appModel.loginInfo.loginKinds
	}
	
	var body: some View {
		Section {
			if loginKinds.isEmpty {
				Text("Not Logged In")
					.foregroundStyle(.secondaryText)
			} else {
				LabeledContent("Logins", value: LoginKind.allCases.filter(loginKinds.contains).map(\.name).formatted(.list(type: .and)))
				SettingsButtons {
					// Only one login exists, so the other one can be added
					if loginKinds.count == 1, let kind = loginKinds.first {
						Button("Add \(kind.other.name) Login…") {
							appModel.addLogin(kind.other)
							showMainWindow()
						}
					}
					Button("Account Info…") {
						appModel.accountInfo()
					}
					Button("Log Out…", role: .destructive) {
						confirmsLogout = true
					}
					.logoutConfirmation(isPresented: $confirmsLogout) {
						appModel.logout()
						showMainWindow()
					}
				}
			}
		} header: {
			SettingsHeader("Account")
		}
		Section {
			Toggle("Report Plays to Tidal", isOn: Binding(
				get: { appModel.playReporter.isEnabled },
				set: { appModel.playReporter.isEnabled = $0 }
			))
		} footer: {
			SettingsFooter("What you play shows up in Recently played on all your devices and counts for your recommendations.")
		}
	}
	
	/// The login opens there, so the settings window shouldn't cover it
	private func showMainWindow() {
		#if os(macOS)
		appModel.viewState.window?.makeKeyAndOrderFront(nil)
		#endif
	}
}

private struct GeneralSettings: View {
	@Environment(TidalSwiftAppModel.self) private var appModel
	
	#if os(macOS)
	@AppStorage(TidalSwiftAppModel.checksForUpdatesAutomaticallyKey) private var checksForUpdatesAutomatically = true
	#endif
	
	var body: some View {
		#if os(macOS)
		Section {
			Toggle("Check for Updates Automatically", isOn: $checksForUpdatesAutomatically)
			SettingsButtons {
				Button("Check for Updates") {
					appModel.checkForUpdates()
				}
			}
		}
		#endif
		Section {
			LabeledContent("Version", value: version)
			SettingsButtons {
				Button("Changelog") {
					appModel.showChangelog()
				}
			}
		} header: {
			SettingsHeader("About")
		}
	}
	
	private var version: String {
		let info = Bundle.main.infoDictionary
		return "\(info?["CFBundleShortVersionString"] as? String ?? "–") (\(info?["CFBundleVersion"] as? String ?? "–"))"
	}
}

// MARK: - Parts

/// Left out in the settings window, where the tab has the same name
private struct SettingsHeader: View {
	let title: LocalizedStringKey
	
	init(_ title: LocalizedStringKey) {
		self.title = title
	}
	
	var body: some View {
		#if !os(macOS)
		Text(title)
		#endif
	}
}

/// Buttons next to each other in the settings window, and as rows of their own on a page
private struct SettingsButtons<Content: View>: View {
	@ViewBuilder let content: Content
	
	var body: some View {
		#if os(macOS)
		HStack {
			Spacer()
			content
		}
		#else
		content
		#endif
	}
}

private struct SettingsFooter: View {
	let text: String
	
	init(_ text: String) {
		self.text = text
	}
	
	var body: some View {
		Text(text)
			// Not .secondaryText, as .primary is a light gray in a footer
			.foregroundStyle(Color.primary.opacity(0.7))
			#if os(macOS)
			.font(.callout)
			.frame(maxWidth: .infinity, alignment: .leading)
			#endif
	}
}
