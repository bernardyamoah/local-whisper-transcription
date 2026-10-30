import SwiftUI

struct UtteranceRow: View {
    let segment: TranscriptSegment
    let query: String
    let matched: Bool
    let active: Bool
    let completed: Bool
    let moments: [Bookmark]
    let bookmarkKinds: [String]
    let seek: () -> Void
    let save: (String) -> Void
    let bookmark: (String) -> Void
    @State private var editing = false
    @State private var hovering = false
    @State private var draft = ""
    @FocusState private var focused: Bool

    var highlighted: AttributedString {
        var result = AttributedString(segment.text)
        guard !query.isEmpty else { return result }
        var start = result.startIndex
        while start < result.endIndex, let range = result[start...].range(of: query, options: [.caseInsensitive, .diacriticInsensitive]) {
            result[range].backgroundColor = StudioStyle.find
            result[range].foregroundColor = StudioStyle.findInk
            start = range.upperBound
        }
        return result
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack(spacing: 8) {
                if let name = segment.speakerLabel {
                    SpeakerAvatar(name: name)
                    Text(name).font(.callout.weight(.semibold)).foregroundStyle(StudioStyle.ink)
                }
                Button(action: seek) {
                    Text(StudioStyle.time(segment.start)).font(.system(.caption, design: .monospaced))
                }.buttonStyle(.plain).foregroundStyle(active ? StudioStyle.ink : StudioStyle.ink3).help("Play from this timestamp")
                Spacer(minLength: 0)
                if hovering && !editing { actions }
            }.frame(height: 26)
            if editing { editor } else {
                Text(highlighted).font(.system(size: 16)).lineSpacing(6).textSelection(.enabled)
                    .foregroundStyle(completed && !active ? StudioStyle.ink2 : StudioStyle.ink)
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
            ForEach(moments) { mark in
                Label(mark.note.isEmpty ? mark.kind : "\(mark.kind): \(mark.note)", systemImage: mark.source == "jev" ? "sparkle" : "bookmark")
                    .font(.callout).foregroundStyle(StudioStyle.ink3).padding(.top, 2)
            }
        }
        .padding(.vertical, 10).padding(.leading, 14).padding(.trailing, 12)
        .background(hovering || matched ? StudioStyle.surface : .clear, in: .rect(cornerRadius: 10))
        .overlay(alignment: .leading) { Rectangle().fill(StudioStyle.ink).frame(width: 2).opacity(active ? 1 : 0) }
        .contentShape(Rectangle())
        .onHover { hovering = $0 }
        .onDisappear { if editing { commit() } }
    }

    private var actions: some View {
        HStack(spacing: 2) {
            rowButton("Play from here", "play", action: seek)
            if !bookmarkKinds.isEmpty {
                Menu {
                    ForEach(bookmarkKinds, id: \.self) { kind in Button(kind) { bookmark(kind) } }
                } label: { Image(systemName: "bookmark") }
                    .menuStyle(.borderlessButton).menuIndicator(.hidden).frame(width: 26, height: 24).help("Add bookmark")
            }
            rowButton("Edit", "pencil") { draft = segment.text; editing = true; focused = true }
            rowButton("Copy", "doc.on.doc") {
                NSPasteboard.general.clearContents()
                NSPasteboard.general.setString(segment.text, forType: .string)
            }
        }
        .padding(.horizontal, 4).frame(height: 30)
        .background(StudioStyle.paper, in: .rect(cornerRadius: 8))
        .overlay { RoundedRectangle(cornerRadius: 8).strokeBorder(StudioStyle.line) }
    }

    private func rowButton(_ title: String, _ icon: String, action: @escaping () -> Void) -> some View {
        Button(title, systemImage: icon, action: action).labelStyle(.iconOnly).buttonStyle(.plain)
            .foregroundStyle(StudioStyle.ink).frame(width: 26, height: 24).contentShape(Rectangle()).help(title)
    }

    private var editor: some View {
        VStack(alignment: .trailing, spacing: 10) {
            TextField("Utterance", text: $draft, axis: .vertical).font(.system(size: 16)).lineSpacing(6)
                .textFieldStyle(.plain).focused($focused).onSubmit(commit)
            HStack(spacing: 8) {
                Button("Cancel") { editing = false; focused = false }.studioButton(.secondary)
                Button("Save", action: commit).studioButton(.primary).keyboardShortcut(.defaultAction)
            }.controlSize(.small)
        }
        .padding(12)
        .background(StudioStyle.surface, in: .rect(cornerRadius: 10))
        .overlay { RoundedRectangle(cornerRadius: 10).strokeBorder(StudioStyle.ink3) }
    }

    func commit() {
        guard editing else { return }
        editing = false; focused = false
        if draft != segment.text { save(draft) }
    }
}

extension TranscriptSegment {
    var speakerLabel: String? { speakerName ?? speaker.map { "Speaker \($0 + 1)" } }
}
