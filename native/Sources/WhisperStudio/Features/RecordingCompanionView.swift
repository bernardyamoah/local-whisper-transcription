import SwiftUI

/// The floating recording island. Matches "Mac / Recording island · States" in the design file:
/// a solid panel (not glass) so the text keeps its contrast over any app.
struct RecordingCompanionView: View {
    @Environment(StudioStore.self) private var store
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    let open: () -> Void
    let resize: (CGFloat) -> Void
    @State private var speechArriving = false

    private var utterances: [LiveUtterance] { Array((store.recording.liveTranscript ?? []).suffix(2)) }
    private var failure: String? { store.error ?? store.recording.liveError }
    private var expanded: Bool { !utterances.isEmpty || failure != nil || !store.recording.active }
    private var height: CGFloat { expanded ? 210 : 72 }
    private var latestText: String { utterances.last?.text ?? "" }
    private var title: String {
        if store.busy { return "Finishing…" }
        if store.recording.active { return "Listening" }
        return failure != nil ? "Recording failed" : "Recording captured"
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 18) {
            HStack(spacing: 10) {
                if failure != nil && !store.recording.active {
                    Image(systemName: "exclamationmark.circle").font(.system(size: 18)).foregroundStyle(StudioStyle.record).frame(width: 24, height: 26)
                } else {
                    CompanionSpeechPulse(active: store.recording.active, speaking: speechArriving)
                }
                Text(title).font(.system(size: 14, weight: .medium)).foregroundStyle(StudioStyle.ink)
                Spacer(minLength: 4)
                if store.recording.active {
                    Text(StudioStyle.time(store.recording.elapsed ?? 0))
                        .font(.system(size: 12, design: .monospaced)).foregroundStyle(StudioStyle.ink2)
                }
                Button("Open Whisper Studio", systemImage: "arrow.up.right") { open() }
                    .labelStyle(.iconOnly).buttonStyle(.plain).font(.system(size: 11, weight: .semibold))
                    .foregroundStyle(StudioStyle.ink)
                    .frame(width: 28, height: 28).background(StudioStyle.hover, in: .circle).contentShape(.circle)
                    .help("Open Whisper Studio")
                if store.recording.active {
                    Button("Stop recording", systemImage: "stop.fill") { Task { await store.stopRecording() } }
                        .labelStyle(.iconOnly).buttonStyle(.plain).foregroundStyle(StudioStyle.record)
                        .font(.system(size: 11, weight: .semibold))
                        .frame(width: 30, height: 30).background(StudioStyle.recordSoft, in: .circle).contentShape(.circle)
                        .opacity(store.busy ? 0.4 : 1)
                        .disabled(store.busy).help("Stop recording — Command–Shift–R")
                }
            }
            if expanded {
                if let failure {
                    Text(failure)
                        .font(.system(size: 13.5)).foregroundStyle(StudioStyle.ink2).lineLimit(4)
                        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
                } else if !store.recording.active {
                    VStack(alignment: .leading, spacing: 14) {
                        if let name = store.recording.name, !name.isEmpty {
                            Text(name).font(.system(size: 18, weight: .semibold)).tracking(-0.2).foregroundStyle(StudioStyle.ink).lineLimit(2)
                        }
                        Button("Open transcript", systemImage: "arrow.up.right") { open() }.studioButton(.primary)
                    }.frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
                } else {
                    CompanionTranscript(utterances: utterances)
                }
            }
        }
        .padding(20).frame(width: 390, height: height, alignment: .topLeading)
        .background(StudioStyle.surface, in: .rect(cornerRadius: 26))
        .overlay { RoundedRectangle(cornerRadius: 26).strokeBorder(StudioStyle.line) }
        .clipShape(.rect(cornerRadius: 26))
        .preferredColorScheme(store.scheme)
        .animation(reduceMotion ? nil : .smooth(duration: 0.25), value: expanded)
        .onAppear { resize(height) }
        .onChange(of: height) { resize(height) }
        .task(id: latestText) {
            guard !latestText.isEmpty else { speechArriving = false; return }
            speechArriving = true
            do { try await Task.sleep(for: .milliseconds(900)); speechArriving = false } catch { }
        }
    }
}
