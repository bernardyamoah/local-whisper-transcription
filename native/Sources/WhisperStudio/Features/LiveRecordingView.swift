import SwiftUI

struct LiveRecordingView: View {
    @Environment(StudioStore.self) private var store
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    @State private var showMoments = false
    private var lines: [LiveUtterance] { store.recording.liveTranscript ?? [] }

    var body: some View {
        VStack(spacing: 0) {
            topBar
            HStack(spacing: 0) {
                transcript
                if showMoments { SmartMomentsPanel().frame(width: 320).transition(.move(edge: .trailing)) }
            }
            .animation(reduceMotion ? nil : StudioStyle.spring, value: showMoments)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    /// The transcript and its pinned control dock share the width left of the Smart Moments panel.
    private var transcript: some View {
            ScrollViewReader { proxy in
                ScrollView {
                    VStack(alignment: .leading, spacing: 28) {
                        if lines.isEmpty {
                            VStack(spacing: 12) {
                                CompanionSpeechPulse(active: true, speaking: false)
                                Text("Listening…").font(.system(size: 18, weight: .medium)).foregroundStyle(StudioStyle.ink)
                            }.frame(maxWidth: .infinity).padding(.top, 160)
                        }
                        ForEach(Array(lines.enumerated()), id: \.offset) { index, line in
                            LiveLine(line: line, age: lines.count - 1 - index)
                                .id(index)
                                .transition(.opacity.combined(with: .offset(y: reduceMotion ? 0 : 8)))
                        }
                        if let error = store.recording.liveError {
                            Label(error, systemImage: "exclamationmark.circle").font(.callout).foregroundStyle(StudioStyle.ink2)
                        }
                        if let error = store.environment?.jev.error {
                            Label(error, systemImage: "exclamationmark.circle").font(.callout).foregroundStyle(StudioStyle.ink2)
                        }
                        Color.clear.frame(height: 1).id("bottom")
                    }
                    .frame(maxWidth: 720, alignment: .leading)
                    .frame(maxWidth: .infinity)
                    .padding(.horizontal, 48).padding(.top, 48).padding(.bottom, 130)
                    .animation(reduceMotion ? nil : StudioStyle.spring, value: lines.count)
                }
                .onChange(of: lines.last?.text) {
                    withAnimation(reduceMotion ? nil : StudioStyle.spring) { proxy.scrollTo("bottom", anchor: .bottom) }
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .overlay(alignment: .bottom) { LiveControlDock().padding(.bottom, 24).padding(.horizontal, 24) }
    }

    private var topBar: some View {
        HStack(spacing: 12) {
            HStack(spacing: 7) {
                Circle().fill(StudioStyle.record).frame(width: 7, height: 7)
                Text("Recording").font(.system(size: 12, weight: .semibold))
            }
            .foregroundStyle(StudioStyle.record)
            .padding(.horizontal, 10).frame(height: 24)
            .overlay { Capsule().strokeBorder(StudioStyle.record) }
            Text(store.recording.name ?? "Meeting recording").font(.system(size: 13, weight: .semibold)).foregroundStyle(StudioStyle.ink).lineLimit(1)
            Spacer()
            if store.environment?.jev.enabled == true {
                LiveChip(icon: "sparkle", title: "Smart Moments")
            }
            LiveChip(icon: "mic", title: "Microphone")
            LiveChip(icon: "speaker.wave.2", title: "System audio")
            Button("Show recording overlay", systemImage: "pip") { store.companion.show() }
                .labelStyle(.iconOnly).studioIconButton().help("Show recording overlay")
            Button("Smart Moments", systemImage: "sidebar.right") { showMoments.toggle() }
                .labelStyle(.iconOnly).studioIconButton(showMoments ? .primary : .secondary).help("Smart Moments")
        }
        .padding(.horizontal, 20).frame(height: 52)
    }
}

/// Moments found while recording: Smart Moments (JEV) bookmarks, or every bookmark when none are from JEV.
private struct SmartMomentsPanel: View {
    @Environment(StudioStore.self) private var store

    private var moments: [Bookmark] {
        let marks = store.recording.bookmarks ?? []
        let jev = marks.filter { $0.source == "jev" }
        return (jev.isEmpty ? marks : jev).sorted { $0.at < $1.at }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack {
                Text("Smart Moments").font(.system(size: 14, weight: .semibold)).foregroundStyle(StudioStyle.ink)
                Spacer()
                Text("Live").font(.system(size: 12)).foregroundStyle(StudioStyle.ink3)
            }.padding(.bottom, 14)
            if store.environment?.jev.enabled != true {
                Text("Turn on Smart Moments in Settings, Connections.").font(.callout).foregroundStyle(StudioStyle.ink3)
            } else if moments.isEmpty {
                Text("Moments appear here as they're found.").font(.callout).foregroundStyle(StudioStyle.ink3)
            }
            ScrollView {
                VStack(alignment: .leading, spacing: 0) {
                    ForEach(moments) { mark in
                        HStack(alignment: .firstTextBaseline, spacing: 10) {
                            Image(systemName: icon(for: mark.kind)).font(.system(size: 12)).foregroundStyle(StudioStyle.ink2)
                            VStack(alignment: .leading, spacing: 3) {
                                Text(mark.note.isEmpty ? mark.kind : mark.note).font(.system(size: 13)).foregroundStyle(StudioStyle.ink)
                                    .fixedSize(horizontal: false, vertical: true)
                                Text(mark.kind).font(.system(size: 11.5)).foregroundStyle(StudioStyle.ink3)
                            }
                            Spacer(minLength: 8)
                            Text(StudioStyle.time(mark.at)).font(.system(size: 11.5, design: .monospaced)).foregroundStyle(StudioStyle.ink3)
                        }
                        .padding(.vertical, 12)
                        .overlay(alignment: .top) { Rectangle().fill(StudioStyle.line).frame(height: 1) }
                    }
                }
            }.scrollIndicators(.hidden)
        }
        .padding(.horizontal, 20).padding(.top, 18)
        .frame(maxHeight: .infinity, alignment: .top)
        .background(StudioStyle.sidebar)
        .overlay(alignment: .leading) { Rectangle().fill(StudioStyle.line).frame(width: 1) }
    }

    private func icon(for kind: String) -> String {
        switch kind.lowercased() {
        case "decision": "checkmark"
        case "action": "circle.dotted"
        case "question": "questionmark.circle"
        default: "sparkle"
        }
    }
}

private struct LiveChip: View {
    let icon: String
    let title: String
    var body: some View {
        Label(title, systemImage: icon).font(.system(size: 12)).foregroundStyle(StudioStyle.ink2)
            .padding(.horizontal, 10).frame(height: 28)
            .overlay { RoundedRectangle(cornerRadius: 7).strokeBorder(StudioStyle.line) }
    }
}

private struct LiveLine: View {
    let line: LiveUtterance
    /// 0 is the newest line.
    let age: Int
    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack(spacing: 10) {
                Text(line.source.capitalized).font(.system(size: 12.5, weight: .semibold))
                    .foregroundStyle(age == 0 ? StudioStyle.ink : StudioStyle.ink2)
                Text(StudioStyle.time(line.start)).font(.system(size: 11, design: .monospaced)).foregroundStyle(StudioStyle.ink3)
            }
            Text(line.text).font(.system(size: 24)).lineSpacing(4).textSelection(.enabled)
                .foregroundStyle(age == 0 && line.final ? StudioStyle.ink : age == 0 ? StudioStyle.ink2 : age < 3 ? StudioStyle.ink2 : StudioStyle.ink3)
        }
    }
}

private struct LiveControlDock: View {
    @Environment(StudioStore.self) private var store
    var body: some View {
        HStack(spacing: 14) {
            CompanionSpeechPulse(active: true, speaking: !(store.recording.liveTranscript ?? []).isEmpty)
            Text(StudioStyle.time(store.recording.elapsed ?? 0)).font(.system(size: 15, weight: .medium, design: .monospaced))
                .foregroundStyle(StudioStyle.ink).contentTransition(.numericText())
            Rectangle().fill(StudioStyle.line).frame(width: 1, height: 24)
            ForEach(store.selectedTemplate?.bookmarks ?? ["Key point", "Decision", "Action", "Question"], id: \.self) { kind in
                Button(kind, systemImage: "bookmark") { Task { await store.bookmark(kind) } }.studioButton().controlSize(.small).fixedSize()
            }
            Text("\(store.recording.bookmarks?.count ?? 0) saved").font(.caption).foregroundStyle(StudioStyle.ink3).fixedSize()
            Button("Stop & save", systemImage: "stop.fill") { Task { await store.stopRecording() } }
                .studioButton(.destructive).fixedSize().disabled(store.busy).help("Stop recording — Command-Shift-R")
        }
        .padding(.leading, 18).padding(.trailing, 10).frame(height: 60)
        .fixedSize(horizontal: true, vertical: false)
        .studioGlass(radius: 30)
    }
}
