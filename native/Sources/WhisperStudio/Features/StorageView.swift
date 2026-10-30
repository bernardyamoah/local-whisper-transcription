import SwiftUI

struct StorageView: View {
    @Environment(StudioStore.self) private var store
    @State private var media: [ImportedMedia] = []
    @State private var deletion: ImportedMedia?
    var body: some View {
        SettingsPage(title: "Storage", subtitle: "Everything lives in one folder on this Mac. Deleting an original keeps its transcript.") {
            if let env = store.environment {
                HStack(alignment: .firstTextBaseline, spacing: 8) {
                    Text(Int64(env.usedBytes).formatted(.byteCount(style: .file))).font(.system(size: 34, weight: .semibold)).tracking(-0.8)
                    Text("used on this Mac").font(.callout).foregroundStyle(StudioStyle.ink3)
                    Spacer()
                    Text("\(Int64(env.freeBytes).formatted(.byteCount(style: .file))) available").font(.callout).foregroundStyle(StudioStyle.ink3)
                }
                SettingsGroup(label: "Location") {
                    SettingsRow(title: "Data folder", description: env.dataLocation) {
                        Button("Show in Finder", systemImage: "folder") { NSWorkspace.shared.open(URL(filePath: env.dataLocation)) }.studioButton()
                    }
                    SettingsRow(title: "Logs", description: "Content-free logs, kept for troubleshooting.") {
                        Button("Open logs") { NSWorkspace.shared.open(URL(filePath: env.dataLocation).appending(path: "logs")) }.studioButton()
                    }
                    SettingsRow(title: "Compute") { Text(env.compute).foregroundStyle(StudioStyle.ink2) }
                }
                if !media.isEmpty {
                    SettingsGroup(label: "Retained recordings") {
                        ForEach(media) { item in
                            HStack(spacing: 14) {
                                Text(item.name).font(.system(size: 14, weight: .medium)).lineLimit(1)
                                Spacer(minLength: 12)
                                Text(StudioStyle.time(item.duration)).font(.system(size: 12, design: .monospaced)).foregroundStyle(StudioStyle.ink3)
                                Text(Int64(item.size).formatted(.byteCount(style: .file))).font(.system(size: 12.5)).foregroundStyle(StudioStyle.ink2)
                                    .frame(width: 70, alignment: .trailing)
                                Button("Transcribe") { store.imported = item; store.route = .capture }.studioButton().controlSize(.small)
                                Button("Delete original", systemImage: "trash") { deletion = item }.studioButton().controlSize(.small)
                            }
                            .padding(.horizontal, 18).padding(.vertical, 12)
                        }
                    }
                }
            } else { ProgressView().controlSize(.small) }
        }
        .task { await refresh() }
        .confirmationDialog("Delete the original recording?", isPresented: Binding(get: { deletion != nil }, set: { if !$0 { deletion = nil } }), presenting: deletion) { item in
            Button("Delete", role: .destructive) { Task { await store.perform("media/\(item.id)", method: "DELETE", body: ["confirm": true]); await refresh() } }
        } message: { _ in Text("The transcript stays.") }
    }
    private func refresh() async {
        guard let api = store.api else { return }
        do { media = try await api.request("media") } catch { store.error = error.localizedDescription }
    }
}
