import SwiftUI

struct TranscriptSpeakers: View {
    @Bindable var model: TranscriptModel
    @Environment(StudioStore.self) private var store
    @State private var editingId: Int?
    @State private var name = ""
    @State private var identifying = false
    @State private var identityMessage: String?
    @FocusState private var focused: Bool

    var body: some View {
        VStack(alignment: .leading, spacing: 2) {
            let speakers = model.job?.speakers ?? []
            if speakers.isEmpty {
                Text("No speakers identified").font(.callout).foregroundStyle(StudioStyle.ink3).padding(10)
            }
            ForEach(speakers) { segment in
                HStack(spacing: 10) {
                    SpeakerAvatar(name: segment.speakerLabel ?? "", size: 24)
                    if editingId == segment.speaker {
                        TextField("Name", text: $name).textFieldStyle(.roundedBorder).focused($focused).onSubmit { save(segment) }
                        Button("Save") { save(segment) }.controlSize(.small)
                    } else {
                        VStack(alignment: .leading, spacing: 1) {
                            Text(segment.speakerLabel ?? "").font(.callout.weight(.semibold))
                            if segment.speakerName != nil, let id = segment.speaker {
                                Text("Speaker \(id + 1)").font(.caption).foregroundStyle(StudioStyle.ink3)
                            }
                        }
                        Spacer(minLength: 4)
                        Button("Rename speaker", systemImage: "pencil") {
                            editingId = segment.speaker; name = segment.speakerName ?? ""; focused = true
                        }.labelStyle(.iconOnly).buttonStyle(.plain).foregroundStyle(StudioStyle.ink3).help("Rename speaker")
                    }
                }.padding(.horizontal, 8).padding(.vertical, 6)
            }
            if store.environment?.googleMeet.configured == true {
                Divider().padding(.vertical, 4)
                Button { Task { await identify() } } label: {
                    Label(identifying ? "Matching Google Meet…" : "Match speakers with Google Meet", systemImage: "person.2")
                        .frame(maxWidth: .infinity, alignment: .leading).contentShape(Rectangle())
                }.buttonStyle(.plain).padding(8).disabled(identifying)
                if let identityMessage { Text(identityMessage).font(.caption).foregroundStyle(StudioStyle.ink3).padding(.horizontal, 8) }
            }
        }
        .padding(8).frame(width: 300)
    }

    private func save(_ segment: TranscriptSegment) {
        guard let id = segment.speaker, let api = store.api else { return }
        editingId = nil
        Task { await model.renameSpeaker(id, name: name, api: api) }
    }

    private func identify() async {
        guard let api = store.api else { return }
        identifying = true
        defer { identifying = false }
        do { identityMessage = try await model.identifySpeakers(api: api).message } catch { identityMessage = error.localizedDescription }
    }
}

extension JobDetail {
    /// One segment per distinct speaker, in order of first appearance.
    var speakers: [TranscriptSegment] {
        var seen = Set<Int>()
        return segments.filter { segment in
            guard let id = segment.speaker else { return false }
            return seen.insert(id).inserted
        }
    }
}
