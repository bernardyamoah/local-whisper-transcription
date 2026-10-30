import SwiftUI
import AVKit

enum TranscriptTab: String, CaseIterable { case transcript = "Transcript", notes = "Notes" }

struct TranscriptView: View {
    let jobId: String
    @Environment(StudioStore.self) private var store
    @State private var model = TranscriptModel()
    @State private var export = false
    @State private var rename = false
    @State private var title = ""
    @State private var tab = TranscriptTab.transcript
    @State private var showSpeakers = false
    @State private var showVideo = false

    var body: some View {
        VStack(spacing: 0) {
            if let job = model.job {
                TranscriptToolbar(model: model, completed: job.state == "completed", export: { export = true }, rename: { title = job.title; rename = true })
                if job.state == "completed" {
                    ScrollViewReader { proxy in
                        ScrollView {
                            VStack(alignment: .leading, spacing: 0) {
                                header(job)
                                switch tab {
                                case .transcript: TranscriptContent(model: model, proxy: proxy)
                                case .notes: TranscriptNotes(model: model)
                                }
                            }
                            .padding(.top, 22)
                            .frame(maxWidth: StudioStyle.readingWidth, alignment: .leading)
                            .frame(maxWidth: .infinity)
                            .padding(.horizontal, 48)
                            .padding(.bottom, job.playbackAvailable ? 120 : 40)
                        }
                    }
                    .overlay(alignment: .bottom) {
                        if job.playbackAvailable {
                            PlaybackBar(controller: model.playback, video: job.playbackKind == "video", showVideo: $showVideo)
                                .frame(maxWidth: StudioStyle.readingWidth).padding(.horizontal, 48).padding(.bottom, 20)
                        }
                    }
                } else { TranscriptionProgress(job: job) }
            } else { ProgressView("Opening transcript").frame(maxWidth: .infinity, maxHeight: .infinity) }
            if let error = model.error {
                HStack {
                    Text(error).font(.callout).foregroundStyle(StudioStyle.record)
                    if model.unsaved { Button("Retry saving") { if let api = store.api { Task { await model.retryEdits(api: api) } } }.disabled(model.saving) }
                }.padding()
            }
        }
        .task { if let api = store.api { await model.watch(id: jobId, api: api) } }
        .task { await model.playback.monitor() }
        .onDisappear { model.playback.stop() }
        .sheet(isPresented: $export) { if let job = model.job { ExportSheet(job: job).environment(store) } }
        .alert("Rename recording", isPresented: $rename) {
            TextField("Title", text: $title)
            Button("Save") { if let api = store.api { Task { await model.rename(title, api: api) } } }
            Button("Cancel", role: .cancel) { }
        }
    }

    @ViewBuilder private func header(_ job: JobDetail) -> some View {
        Button { title = job.title; rename = true } label: {
            Text(job.title).font(.system(size: 30, weight: .semibold)).tracking(-0.6).foregroundStyle(StudioStyle.ink)
                .multilineTextAlignment(.leading)
        }.buttonStyle(.plain).help("Rename recording")
        HStack(spacing: 12) {
            Text(meta(job)).font(.callout).foregroundStyle(StudioStyle.ink3)
            let speakers = job.speakers
            if !speakers.isEmpty {
                Button { showSpeakers = true } label: {
                    HStack(spacing: 8) {
                        HStack(spacing: -6) { ForEach(speakers.prefix(4)) { SpeakerAvatar(name: $0.speakerLabel ?? "", size: 22) } }
                        Text(speakers.compactMap(\.speakerLabel).joined(separator: ", ")).font(.callout).foregroundStyle(StudioStyle.ink3).lineLimit(1)
                    }.contentShape(Rectangle())
                }.buttonStyle(.plain).help("Speakers")
                    .popover(isPresented: $showSpeakers, arrowEdge: .bottom) { TranscriptSpeakers(model: model).environment(store) }
            }
        }.padding(.top, 10).padding(.bottom, 24)
        if job.playbackKind == "video" && showVideo {
            VideoPlayer(player: model.playback.player).aspectRatio(16 / 9, contentMode: .fit)
                .clipShape(.rect(cornerRadius: 12)).padding(.bottom, 24)
        }
        HStack(spacing: 24) {
            ForEach(TranscriptTab.allCases, id: \.self) { item in
                Button { tab = item } label: {
                    Text(item.rawValue).font(.system(size: 14, weight: tab == item ? .semibold : .medium))
                        .foregroundStyle(tab == item ? StudioStyle.ink : StudioStyle.ink3)
                        .padding(.bottom, 10)
                        .overlay(alignment: .bottom) { Rectangle().fill(StudioStyle.ink).frame(height: 2).opacity(tab == item ? 1 : 0) }
                }.buttonStyle(.plain).accessibilityAddTraits(tab == item ? .isSelected : [])
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .overlay(alignment: .bottom) { Rectangle().fill(StudioStyle.line).frame(height: 1) }
        .padding(.bottom, 22)
    }

    private func meta(_ job: JobDetail) -> String {
        let seconds = Int(job.duration.rounded())
        let length = seconds < 60 ? "\(seconds) s" : seconds < 3600 ? "\(Int((Double(seconds) / 60).rounded())) min" : "\(seconds / 3600) h \((seconds % 3600) / 60) min"
        let code = job.detectedLanguage ?? job.language
        let language = code == "auto" ? nil : Locale.current.localizedString(forLanguageCode: code) ?? code.uppercased()
        return [length, language, job.provider == "local" ? "On this Mac" : "Deepgram"].compactMap { $0 }.joined(separator: ", ")
    }
}

struct SpeakerAvatar: View {
    let name: String
    var size: CGFloat = 20
    var body: some View {
        Text(name.first.map(String.init) ?? "?").font(.system(size: size * 0.48, weight: .semibold))
            .foregroundStyle(StudioStyle.ink2)
            .frame(width: size, height: size)
            .background(StudioStyle.hover, in: .circle)
            .overlay { Circle().strokeBorder(StudioStyle.paper, lineWidth: 2) }
            .accessibilityHidden(true)
    }
}
