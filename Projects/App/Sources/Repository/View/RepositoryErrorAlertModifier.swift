import AppKit
import SwiftUI

struct RepositoryErrorAlertModifier: ViewModifier {
	@Environment(\.openSettings) private var openSettings
	@Environment(\.pluminonSettingsTab) private var settingsTab
	@Binding var message: String?
	var title: LocalizedStringKey = "Git Error"

	func body(content: Content) -> some View {
		content
			.alert(title, isPresented: presentation, presenting: message) { message in
				Button("OK", role: .cancel) {}
					.keyboardShortcut(.defaultAction)
				Button("Copy Details") {
					NSPasteboard.general.clearContents()
					NSPasteboard.general.setString(message, forType: .string)
				}
				if message.localizedCaseInsensitiveContains("settings") {
					Button("Open Settings…") {
						if message.contains("Settings → Accounts") {
							settingsTab?.wrappedValue = .accounts
						} else if message.contains("Settings → General") {
							settingsTab?.wrappedValue = .general
						}
						openSettings()
					}
				}
			} message: { message in
				Text(message)
			}
	}

	private var presentation: Binding<Bool> {
		Binding(
			get: { message != nil },
			set: { isPresented in
				if !isPresented { message = nil }
			}
		)
	}
}
