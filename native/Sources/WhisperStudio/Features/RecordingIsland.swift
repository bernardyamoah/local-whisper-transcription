import SwiftUI

struct RecordingIsland: View {
    @Environment(StudioStore.self) private var store
    var body: some View {
        HStack(spacing: 14) {
            Button { store.route = .capture } label: {
                HStack(spacing: 10) {
                    Image(systemName: "waveform").foregroundStyle(StudioStyle.ink)
                    Text("Recording").font(.system(size: 13.5, weight: .medium)).foregroundStyle(StudioStyle.ink)
                    Text(StudioStyle.time(store.recording.elapsed ?? 0)).font(.system(size: 12.5, design: .monospaced)).foregroundStyle(StudioStyle.ink2)
                }.contentShape(Rectangle())
            }.buttonStyle(.plain).help("Back to the live transcript")
            Button("Stop recording", systemImage: "stop.fill") { Task { await store.stopRecording() } }
                .labelStyle(.iconOnly).buttonStyle(.plain).font(.system(size: 11, weight: .semibold))
                .foregroundStyle(StudioStyle.record).frame(width: 30, height: 30)
                .background(StudioStyle.record.opacity(0.14), in: .circle).disabled(store.busy)
                .help("Stop recording — Command-Shift-R")
        }
        .padding(.leading, 18).padding(.trailing, 9).frame(height: 48)
        .studioGlass(radius: 24)
    }
}
