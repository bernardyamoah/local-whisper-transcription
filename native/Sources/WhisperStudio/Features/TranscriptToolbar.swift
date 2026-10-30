import SwiftUI

struct TranscriptToolbar: View {
    @FocusState private var searchFocused: Bool
    @State private var searching = false
    @Bindable var model: TranscriptModel
    let completed: Bool
    let export: () -> Void
    let rename: () -> Void
    @Environment(StudioStore.self) private var store

    var body: some View {
        HStack(spacing: 8) {
            Button("Back to library", systemImage: "chevron.left") { store.route = .library }.labelStyle(.iconOnly).studioIconButton(.ghost)
            Spacer()
            if completed {
                if model.saving { ProgressView().controlSize(.mini).help("Saving edits") }
                if searching || !model.query.isEmpty { findField } else {
                    Button("Find in transcript", systemImage: "magnifyingglass") { openFind() }.labelStyle(.iconOnly).studioIconButton(.ghost)
                }
                Button("Export", systemImage: "square.and.arrow.up", action: export).studioButton(.secondary)
                Menu {
                    Button("Rename recording…", action: rename)
                    Button("Copy transcript", action: model.copy)
                    Button("Undo edit") { if let api = store.api { model.undo(api: api) } }.disabled(model.history.isEmpty || model.saving)
                    Divider()
                    Toggle("Follow playback", isOn: $model.followPlayback)
                } label: { Image(systemName: "ellipsis") }
                    .menuStyle(.borderlessButton).menuIndicator(.hidden).fixedSize().help("More")
            }
        }
        .padding(.horizontal, 16).frame(height: 52)
        .focusedSceneValue(\.workspaceFind, completed ? WorkspaceFindActions(find: openFind, next: model.matches.isEmpty ? nil : { model.step(1) }, previous: model.matches.isEmpty ? nil : { model.step(-1) }) : nil)
    }

    private var findField: some View {
        HStack(spacing: 8) {
            Image(systemName: "magnifyingglass").foregroundStyle(StudioStyle.ink3).accessibilityHidden(true)
            TextField("Find in transcript", text: $model.query).textFieldStyle(.plain).focused($searchFocused).onSubmit { model.step(1) }
                .onChange(of: model.query) { model.matchIndex = 0; model.search() }
            if !model.query.isEmpty {
                Text(model.matches.isEmpty ? "No matches" : "\(model.matchIndex + 1) of \(model.matches.count)").font(.caption).foregroundStyle(StudioStyle.ink3).fixedSize()
                Button("Previous match", systemImage: "chevron.up") { model.step(-1) }.disabled(model.matches.isEmpty)
                Button("Next match", systemImage: "chevron.down") { model.step(1) }.disabled(model.matches.isEmpty)
            }
            Button("Close find", systemImage: "xmark") { model.query = ""; searching = false }
        }
        .labelStyle(.iconOnly).buttonStyle(.plain)
        .padding(.horizontal, 10).frame(width: 300, height: 30)
        .background(StudioStyle.surface, in: .rect(cornerRadius: 8))
        .overlay { RoundedRectangle(cornerRadius: 8).strokeBorder(searchFocused ? StudioStyle.ink3 : StudioStyle.line) }
        .onExitCommand { model.query = ""; searching = false }
    }

    private func openFind() {
        searching = true
        searchFocused = true
    }
}
