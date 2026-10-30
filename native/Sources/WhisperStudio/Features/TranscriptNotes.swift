import SwiftUI

struct TranscriptNotes: View {
    @Bindable var model: TranscriptModel
    @Environment(StudioStore.self) private var store

    private var bookmarkGroups: [(kind: String, marks: [Bookmark])] {
        var order: [String] = []
        var groups: [String: [Bookmark]] = [:]
        for mark in (model.job?.bookmarks ?? []).sorted(by: { $0.at < $1.at }) {
            if groups[mark.kind] == nil { order.append(mark.kind) }
            groups[mark.kind, default: []].append(mark)
        }
        return order.map { ($0, groups[$0] ?? []) }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 28) {
            if let notes = model.job?.notes, !notes.summary.isEmpty {
                section("Summary") {
                    Text(notes.summary).font(.system(size: 16)).lineSpacing(6).foregroundStyle(StudioStyle.ink).textSelection(.enabled)
                }
                if !notes.chapters.isEmpty {
                    section("Chapters") {
                        ForEach(notes.chapters, id: \.start) { chapter in row(chapter.title, at: chapter.start) }
                    }
                }
            }
            ForEach(bookmarkGroups, id: \.kind) { group in
                section(group.kind) {
                    ForEach(group.marks) { mark in
                        row(mark.note.isEmpty ? mark.kind : mark.note, at: mark.at, icon: mark.source == "jev" ? "sparkle" : nil)
                            .contextMenu {
                                Button("Remove bookmark", role: .destructive) { remove(mark) }
                            }
                    }
                }
            }
            if model.job?.notes?.summary.isEmpty != false && bookmarkGroups.isEmpty {
                Text("No notes yet").font(.callout).foregroundStyle(StudioStyle.ink3)
            }
            insights
        }
    }

    private var insights: some View {
        let busy = model.requestingAnalysis || model.job?.analysis?.busy == true
        let configured = store.environment?.jev.configured == true
        return VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 8) {
                Button("Generate highlights & summary", systemImage: "text.badge.star") {
                    if let api = store.api { Task { await model.analyze(summary: true, api: api) } }
                }.studioButton(.secondary)
                Button("Rescan Smart Moments", systemImage: "arrow.clockwise") {
                    if let api = store.api { Task { await model.analyze(summary: false, api: api) } }
                }.studioButton(.ghost)
                if let kinds = model.job?.template.bookmarks, !kinds.isEmpty {
                    Menu("Add bookmark", systemImage: "bookmark") {
                        ForEach(kinds, id: \.self) { kind in Button(kind) { if let api = store.api { Task { await model.addBookmark(kind, api: api) } } } }
                    }.menuStyle(.borderlessButton).fixedSize()
                }
            }.controlSize(.small).disabled(busy || !configured)
            if busy { ProgressView("Analyzing transcript…").controlSize(.small) }
            if let failure = model.job?.analysis?.error { Text(failure).font(.callout).foregroundStyle(StudioStyle.record) }
            if !configured { Text("Connect Smart Moments in Settings to get started.").font(.callout).foregroundStyle(StudioStyle.ink3) }
        }
    }

    private func section<Content: View>(_ title: String, @ViewBuilder content: () -> Content) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(title).font(.callout.weight(.semibold)).foregroundStyle(StudioStyle.ink2)
            content()
        }
    }

    private func row(_ text: String, at time: Double, icon: String? = nil) -> some View {
        Button { model.playback.seek(time) } label: {
            HStack(alignment: .firstTextBaseline, spacing: 10) {
                if let icon { Image(systemName: icon).font(.caption).foregroundStyle(StudioStyle.ink3) }
                Text(text).font(.system(size: 14.5)).foregroundStyle(StudioStyle.ink).multilineTextAlignment(.leading)
                Spacer(minLength: 12)
                Text(StudioStyle.time(time)).font(.system(.caption, design: .monospaced)).foregroundStyle(StudioStyle.ink3)
            }
            .padding(.vertical, 9)
            .overlay(alignment: .top) { Rectangle().fill(StudioStyle.line).frame(height: 1) }
            .contentShape(Rectangle())
        }.buttonStyle(.plain).help("Play from \(StudioStyle.time(time))")
    }

    private func remove(_ mark: Bookmark) {
        guard let api = store.api, let id = model.job?.id else { return }
        Task {
            do { try await api.mutate("jobs/\(id)/bookmarks/\(mark.id)", method: "DELETE"); model.job = try await api.request("jobs/\(id)") }
            catch { model.error = error.localizedDescription }
        }
    }
}
