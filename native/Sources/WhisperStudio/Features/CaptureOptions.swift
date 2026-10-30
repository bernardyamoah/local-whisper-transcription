import SwiftUI

struct CaptureOptions: View {
    @Environment(StudioStore.self) private var store
    var showName = true

    var body: some View {
        @Bindable var store = store
        VStack(alignment: .leading, spacing: 18) {
            if showName {
                field("Meeting name") {
                    TextField("Meeting name", text: $store.recordingName).textFieldStyle(.plain)
                        .padding(.horizontal, 12).frame(height: 36)
                        .background(StudioStyle.surface, in: .rect(cornerRadius: 9))
                        .overlay { RoundedRectangle(cornerRadius: 9).strokeBorder(StudioStyle.line) }
                }
            }
            field("Transcription") {
                StudioSegmented(title: "Transcription", selection: $store.preferences.transcriptionProvider, options: [("local", "On this Mac"), ("deepgram", "Deepgram")], fill: true)
            }
            field("Quality") {
                StudioSegmented(title: "Quality", selection: $store.preferences.preset, options: [("fast", "Quick"), ("balanced", "Balanced"), ("accurate", "Precise")], fill: true).disabled(store.preferences.transcriptionProvider != "local")
            }
            HStack(alignment: .top, spacing: 14) {
                field("Language") {
                    Picker("Language", selection: $store.preferences.language) {
                        Text("Detect automatically").tag("auto")
                        ForEach(store.environment?.languages ?? [], id: \.self) { code in Text(Locale.current.localizedString(forLanguageCode: code) ?? code).tag(code) }
                    }.labelsHidden().studioMenuControl().frame(maxWidth: .infinity, alignment: .leading)
                }
                field("Template") {
                    Picker("Template", selection: $store.template) {
                        ForEach(store.environment?.meetingTemplates ?? []) { item in Text(item.name).tag(item.id) }
                    }.labelsHidden().studioMenuControl().frame(maxWidth: .infinity, alignment: .leading)
                }
            }
        }
    }

    private func field<Content: View>(_ label: String, @ViewBuilder content: () -> Content) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(label).font(.system(size: 12.5, weight: .medium)).foregroundStyle(StudioStyle.ink2)
            content()
        }.frame(maxWidth: .infinity, alignment: .leading)
    }
}
