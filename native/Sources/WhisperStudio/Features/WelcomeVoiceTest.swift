import AVFoundation
import SwiftUI

/// Welcome step 5: an optional microphone check using on-device speech recognition.
struct WelcomeVoiceTest: View {
    @State private var speech = WelcomeSpeech()
    @State private var started = Date()

    private var sentences: (previous: String, current: String) {
        let text = speech.text.trimmingCharacters(in: .whitespaces)
        guard let cut = text.dropLast().lastIndex(where: { ".?!".contains($0) }) else { return ("", text) }
        return (String(text[...cut]).trimmingCharacters(in: .whitespaces), String(text[text.index(after: cut)...]).trimmingCharacters(in: .whitespaces))
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack(spacing: 10) {
                CompanionSpeechPulse(active: speech.listening || speech.preparing, speaking: speech.listening && !speech.text.isEmpty)
                Text(speech.preparing ? "Starting…" : speech.listening ? "Listening" : "Not listening")
                    .font(.system(size: 14, weight: .medium)).foregroundStyle(StudioStyle.ink)
                Spacer()
                if speech.listening {
                    TimelineView(.periodic(from: started, by: 1)) { context in
                        Text(StudioStyle.time(context.date.timeIntervalSince(started)))
                            .font(.system(size: 12, design: .monospaced)).foregroundStyle(StudioStyle.ink2)
                    }
                }
            }
            Spacer(minLength: 24)
            VStack(alignment: .leading, spacing: 10) {
                if let failure = speech.failure {
                    Text(failure).font(.system(size: 16)).foregroundStyle(StudioStyle.ink2)
                } else if speech.text.isEmpty {
                    Text(speech.listening ? "Start speaking…" : "Your words appear here.")
                        .font(.system(size: 26, weight: .medium)).tracking(-0.4).foregroundStyle(StudioStyle.ink3)
                } else {
                    if !sentences.previous.isEmpty {
                        Text(sentences.previous).font(.system(size: 26, weight: .medium)).tracking(-0.4).foregroundStyle(StudioStyle.ink2).lineLimit(2)
                    }
                    Text(sentences.current).font(.system(size: 26, weight: .medium)).tracking(-0.4).foregroundStyle(StudioStyle.ink).lineLimit(3)
                }
            }.frame(maxWidth: .infinity, alignment: .leading)
            Spacer(minLength: 24)
            HStack(spacing: 12) {
                Label(AVCaptureDevice.default(for: .audio)?.localizedName ?? "Microphone", systemImage: "mic")
                    .font(.system(size: 13)).foregroundStyle(StudioStyle.ink2).lineLimit(1)
                Spacer()
                if !speech.listening && !speech.preparing {
                    Button("Try again", systemImage: "arrow.clockwise") { begin() }.studioButton().controlSize(.small)
                }
            }
        }
        .padding(32)
        .frame(maxWidth: .infinity, minHeight: 380)
        .background(StudioStyle.surface, in: .rect(cornerRadius: 20))
        .overlay { RoundedRectangle(cornerRadius: 20).strokeBorder(StudioStyle.line) }
        .task { begin() }
        .onDisappear { speech.stop() }
    }

    private func begin() {
        started = Date()
        Task { await speech.start() }
    }
}
