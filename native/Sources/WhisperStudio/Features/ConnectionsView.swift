import SwiftUI

struct ConnectionsView: View {
    @Environment(StudioStore.self) private var store
    var body: some View {
        @Bindable var store = store
        SettingsPage(title: "Connections", subtitle: "Optional services. Keys stay on this Mac.") {
            SettingsGroup(label: "Transcription") {
                IntegrationRow(integration: .deepgram, configured: configured(.deepgram)) {}
            }
            SettingsGroup(label: "Meetings") {
                IntegrationRow(integration: .googleMeet, configured: configured(.googleMeet)) {}
                IntegrationRow(integration: .jev, configured: configured(.jev)) {}
                if configured(.jev) {
                    SettingsRow(title: "Find Smart Moments while recording") {
                        Toggle("Smart Moments", isOn: $store.preferences.smartMoments).toggleStyle(StudioSwitchStyle()).labelsHidden()
                            .onChange(of: store.preferences.smartMoments) { Task { await store.savePreferences(store.preferences) } }
                    }
                }
            }
            if let error = store.environment?.jev.error { Text(error).font(.callout).foregroundStyle(StudioStyle.record) }
            Label("Recordings and transcripts stay on this Mac unless a connection is used for that recording.", systemImage: "lock")
                .font(.system(size: 12.5)).foregroundStyle(StudioStyle.ink3)
        }
    }
    private func configured(_ integration: StudioIntegration) -> Bool {
        switch integration {
        case .deepgram: store.environment?.deepgram.configured == true
        case .googleMeet: store.environment?.googleMeet.configured == true
        case .jev: store.environment?.jev.configured == true
        default: false
        }
    }
}
