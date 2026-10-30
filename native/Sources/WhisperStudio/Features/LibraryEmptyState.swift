import SwiftUI

struct LibraryEmptyState: View {
    @Environment(StudioStore.self) private var store
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var targeted = false

    var body: some View {
        VStack(spacing: 24) {
            Image(systemName: targeted ? "arrow.down.to.line" : "waveform")
                .font(.system(size: 22, weight: .medium))
                .foregroundStyle(targeted ? StudioStyle.signalInk : StudioStyle.ink)
                .frame(width: 56, height: 56)
                .background(targeted ? StudioStyle.ink : StudioStyle.hover, in: .circle)
            VStack(spacing: 10) {
                Text(targeted ? "Drop to import" : "No recordings yet")
                    .font(.system(size: 26, weight: .semibold)).foregroundStyle(StudioStyle.ink)
                Text("Drop an audio or video file here.")
                    .font(.callout).foregroundStyle(StudioStyle.ink2)
            }
            HStack(spacing: 10) {
                Button("Import recording", systemImage: "square.and.arrow.down") {
                    store.showImporter = true
                }.studioButton()
                Button("Record meeting", systemImage: "mic") {
                    if store.recording.active { store.route = .capture }
                    else { Task { await store.startRecording() } }
                }.studioButton(.primary)
            }
            .controlSize(.large)
            .disabled(store.busy)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .contentShape(Rectangle())
        .overlay {
            RoundedRectangle(cornerRadius: 24)
                .strokeBorder(targeted ? StudioStyle.ink : StudioStyle.line, lineWidth: targeted ? 2 : 1)
                .padding(24)
                .allowsHitTesting(false)
        }
        .animation(reduceMotion ? nil : StudioStyle.spring, value: targeted)
        .dropDestination(for: URL.self) { urls, _ in
            guard !store.busy, !store.recording.active,
                  let url = urls.first, url.isFileURL else { return false }
            Task { await store.importFile(url) }
            return true
        } isTargeted: { targeted = $0 }
    }
}
