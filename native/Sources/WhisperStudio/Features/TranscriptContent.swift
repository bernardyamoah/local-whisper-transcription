import SwiftUI

struct TranscriptContent: View {
    @Bindable var model: TranscriptModel
    let proxy: ScrollViewProxy
    @Environment(StudioStore.self) private var store
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    var body: some View {
        LazyVStack(alignment: .leading, spacing: 12) {
            ForEach(model.job?.segments ?? []) { segment in
                UtteranceRow(segment: segment, query: model.query, matched: model.matchId == segment.id,
                    active: model.activeId == segment.id, completed: segment.end < model.playback.time,
                    moments: (model.job?.bookmarks ?? []).filter { $0.at >= segment.start && $0.at < segment.end },
                    bookmarkKinds: model.job?.template.bookmarks ?? [],
                    seek: { model.playback.seek(segment.start) },
                    save: { text in if let api = store.api { model.edit(segment: segment, text: text, api: api) } },
                    bookmark: { kind in if let api = store.api { Task { await model.addBookmark(kind, at: segment.start, api: api) } } })
                    .id(segment.id)
            }
        }
        .padding(.horizontal, -14)
        .onChange(of: model.matchId) {
            if let id = model.matchId { withAnimation(reduceMotion ? nil : StudioStyle.spring) { proxy.scrollTo(id, anchor: .center) } }
        }
        .onChange(of: model.query) {
            if let id = model.matchId { withAnimation(reduceMotion ? nil : StudioStyle.spring) { proxy.scrollTo(id, anchor: .center) } }
        }
        .onChange(of: model.activeId) {
            if model.followPlayback && model.playback.playing, model.query.isEmpty, let id = model.activeId {
                withAnimation(reduceMotion ? nil : StudioStyle.spring) { proxy.scrollTo(id, anchor: .center) }
            }
        }
    }
}
