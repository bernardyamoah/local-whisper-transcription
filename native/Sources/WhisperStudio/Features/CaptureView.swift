import SwiftUI

struct CaptureView: View {
    @Environment(StudioStore.self) private var store
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var targeted = false

    var body: some View {
        if store.recording.active {
            // The live view owns its own scrolling and pins the control dock, so it must not sit in a ScrollView.
            LiveRecordingView()
        } else {
            setup
        }
    }

    private var setup: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 0) {
                Group {
                    Text("New transcription").font(.system(size: 26, weight: .semibold)).tracking(-0.4).foregroundStyle(StudioStyle.ink)
                    Group {
                        if let media = store.imported { fileRow(media) }
                        else {
                            HStack(spacing: 16) {
                                LibraryStartCard(title: "Record", subtitle: "Microphone and call audio", icon: "mic.fill", prominent: true) {
                                    Task { await store.startRecording() }
                                }
                                LibraryStartCard(title: targeted ? "Drop to import" : "Import", subtitle: "Drop a file or choose one", icon: "arrow.down.to.line", prominent: false) {
                                    store.showImporter = true
                                }
                            }.disabled(store.busy)
                        }
                    }.padding(.top, 24)
                    CaptureOptions(showName: store.imported == nil)
                        .padding(22)
                        .background(StudioStyle.surface, in: .rect(cornerRadius: 16))
                        .overlay { RoundedRectangle(cornerRadius: 16).strokeBorder(StudioStyle.line) }
                        .padding(.top, 20)
                    HStack(spacing: 10) {
                        Label(store.preferences.transcriptionProvider == "local" ? "Stays on this Mac" : "Sent to Deepgram", systemImage: store.preferences.transcriptionProvider == "local" ? "lock" : "cloud")
                            .font(.caption).foregroundStyle(StudioStyle.ink3)
                        Spacer()
                        if store.busy { ProgressView().controlSize(.small) }
                        if store.imported != nil {
                            Button("Transcribe") { Task { await store.transcribe() } }.studioButton(.primary).keyboardShortcut(.defaultAction)
                        } else {
                            Button("Choose file", systemImage: "square.and.arrow.down") { store.showImporter = true }.studioButton()
                            Button("Start recording", systemImage: "mic.fill") { Task { await store.startRecording() } }.studioButton(.primary)
                        }
                    }.disabled(store.busy).padding(.top, 18)
                }
            }
            .padding(.horizontal, 48).padding(.top, 52).padding(.bottom, 36)
            .frame(maxWidth: 720, alignment: .leading)
            .frame(maxWidth: .infinity)
        }
        .overlay {
            RoundedRectangle(cornerRadius: 20).strokeBorder(StudioStyle.ink, lineWidth: targeted ? 2 : 0)
                .padding(16).allowsHitTesting(false)
        }
        .dropDestination(for: URL.self) { urls, _ in
            guard let file = urls.first, file.isFileURL, !store.recording.active, !store.busy else { return false }
            Task { await store.importFile(file) }; return true
        } isTargeted: { targeted = $0 }
        .animation(reduceMotion ? nil : StudioStyle.spring, value: targeted)
        .animation(reduceMotion ? nil : StudioStyle.spring, value: store.recording.active)
    }

    private func fileRow(_ media: ImportedMedia) -> some View {
        HStack(spacing: 12) {
            Image(systemName: "waveform").font(.system(size: 15, weight: .medium)).foregroundStyle(StudioStyle.ink)
                .frame(width: 36, height: 36).background(StudioStyle.hover, in: .rect(cornerRadius: 9))
            VStack(alignment: .leading, spacing: 2) {
                Text(media.name).font(.system(size: 13.5, weight: .semibold)).foregroundStyle(StudioStyle.ink).lineLimit(1)
                Text(store.busy ? "Bringing it in…" : "\(StudioStyle.time(media.duration)), \(ByteCountFormatter.string(fromByteCount: Int64(media.size), countStyle: .file))")
                    .font(.caption).foregroundStyle(StudioStyle.ink3)
            }
            Spacer()
            Button("Choose another") { store.showImporter = true }.studioButton().disabled(store.busy)
        }
        .padding(14)
        .background(StudioStyle.surface, in: .rect(cornerRadius: 12))
        .overlay { RoundedRectangle(cornerRadius: 12).strokeBorder(StudioStyle.line) }
    }
}
