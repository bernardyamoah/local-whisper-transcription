import SwiftUI

struct PreferencesView: View {
    @Environment(StudioStore.self) private var store
    @State private var draft = Preferences()
    @State private var saving = false
    @State private var failure: String?
    var body: some View {
        SettingsPage(title: "Preferences", subtitle: "Defaults for new recordings.") {
            SettingsGroup(label: "Transcription") {
                SettingsRow(title: "Default provider", description: "On this Mac works offline. Deepgram needs an API key.") {
                    StudioSegmented(title: "Default provider", selection: $draft.transcriptionProvider, options: [("local", "On this Mac"), ("deepgram", "Deepgram")])
                }
                SettingsRow(title: "Quality") {
                    StudioSegmented(title: "Quality", selection: $draft.preset, options: [("fast", "Quick"), ("balanced", "Balanced"), ("accurate", "Precise")])
                }
                SettingsRow(title: "Language") {
                    Picker("Language", selection: $draft.language) {
                        Text("Detect automatically").tag("auto")
                        ForEach(store.environment?.languages ?? [], id: \.self) { code in
                            Text(Locale.current.localizedString(forLanguageCode: code) ?? code).tag(code)
                        }
                    }.labelsHidden().studioMenuControl()
                }
                SettingsRow(title: "Hardware") {
                    Picker("Hardware", selection: $draft.hardware) { Text("Automatic").tag("auto"); Text("Apple Silicon").tag("apple") }
                        .labelsHidden().studioMenuControl()
                }
                SettingsRow(title: "Titles from transcript") { Text("On device").foregroundStyle(StudioStyle.ink3) }
            }
            SettingsGroup(label: "Recordings") {
                SettingsRow(title: "Keep original files", description: "Keeps the original so you can transcribe it again.") {
                    Toggle("Keep original files", isOn: $draft.retainSource).toggleStyle(StudioSwitchStyle()).labelsHidden()
                }
                SettingsRow(title: "Maximum duration", description: "Longer files are turned away on import.") {
                    HStack(spacing: 8) {
                        Text("\(Int(draft.maxDurationHours)) hours").monospacedDigit().foregroundStyle(StudioStyle.ink2)
                        Stepper("Hours", value: $draft.maxDurationHours, in: 1...24).labelsHidden()
                    }
                }
            }
            HStack(spacing: 10) {
                Button("Replay welcome", systemImage: "play.circle") { store.showOnboarding = true }.studioButton()
                Spacer()
                if saving { ProgressView().controlSize(.small) }
                Button("Save changes") { Task { await save() } }.studioButton(.primary)
                    .disabled(saving || draft == store.preferences)
            }
            if let failure { Text(failure).font(.callout).foregroundStyle(StudioStyle.record) }
        }
        .onAppear { draft = store.preferences }
    }

    private func save() async {
        guard let api = store.api else { return }
        saving = true; failure = nil
        defer { saving = false }
        do {
            let encoder = JSONEncoder(); encoder.keyEncodingStrategy = .convertToSnakeCase
            let body = try JSONSerialization.jsonObject(with: encoder.encode(draft)) as? [String: Any] ?? [:]
            let saved: Preferences = try await api.request("settings", method: "PUT", body: body)
            store.preferences = saved; draft = saved; store.notice = "Preferences saved"
        } catch { failure = error.localizedDescription }
    }
}
