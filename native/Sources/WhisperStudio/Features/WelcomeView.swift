import SwiftUI
import UniformTypeIdentifiers

struct WelcomeView: View {
    @Environment(StudioStore.self) private var store
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var step = 0
    @State private var saving = false
    @State private var dropping = false

    private let count = 6
    private var local: Bool { store.preferences.transcriptionProvider == "local" }

    var body: some View {
        VStack(spacing: 0) {
            HStack(spacing: 6) {
                ForEach(0..<count, id: \.self) { index in
                    Capsule().fill(index == step ? StudioStyle.ink : index < step ? StudioStyle.ink3 : StudioStyle.line)
                        .frame(width: index == step ? 28 : 8, height: 4)
                }
            }
            .frame(maxWidth: .infinity).frame(height: 52)
            .accessibilityElement(children: .ignore)
            .accessibilityLabel("Step \(step + 1) of \(count)")
            .overlay(alignment: .trailing) {
                if step < count - 1 {
                    Button("Skip") { move(to: count - 1) }.buttonStyle(.plain).font(.system(size: 13)).foregroundStyle(StudioStyle.ink3)
                        .padding(.trailing, 20)
                }
            }

            Group {
                switch step {
                case 0: splashStep
                case 1: tourStep
                case 2: whereStep
                case 3: modelStep
                case 4: voiceStep
                default: readyStep
                }
            }
            .frame(maxWidth: 980)
            .padding(.horizontal, 64)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .id(step)
            .transition(.opacity)

            if step > 0 { footer }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background { StudioStyle.paper.ignoresSafeArea() }
    }

    private var splashStep: some View {
        VStack(spacing: 28) {
            Text("Welcome to Whisper Studio").font(.system(size: 34, weight: .semibold)).tracking(-0.6).foregroundStyle(StudioStyle.ink)
                .multilineTextAlignment(.center)
            Button { move(to: 1) } label: { Label("Let's begin", systemImage: "arrow.right").labelStyle(TrailingIconLabel()) }
                .studioButton(.primary).controlSize(.large).keyboardShortcut(.defaultAction)
        }
    }

    private var tourStep: some View {
        VStack(alignment: .leading, spacing: 36) {
            heading("What it does", "Record, read, and find your words.")
            WelcomeTour()
        }.frame(maxWidth: .infinity, alignment: .leading)
    }

    private var voiceStep: some View {
        HStack(alignment: .center, spacing: 72) {
            heading("Try your voice", "Say a few words to check your microphone. You can skip this.")
                .frame(width: 340, alignment: .leading)
            WelcomeVoiceTest().frame(maxWidth: .infinity)
        }
    }

    private var whereStep: some View {
        VStack(alignment: .leading, spacing: 36) {
            heading("Where should transcription run?", "You can change this later in Settings.")
            HStack(spacing: 20) {
                WelcomeChoice(title: "On this Mac", subtitle: "Local model, works offline",
                              detail: "Whisper runs on your Mac's own chip. Nothing is uploaded.", icon: "laptopcomputer",
                              selected: local) { store.preferences.transcriptionProvider = "local" }
                WelcomeChoice(title: "Deepgram", subtitle: "Cloud, API key required",
                              detail: "Faster on long files. Audio is sent to Deepgram for the files you choose.", icon: "cloud",
                              selected: !local) { store.preferences.transcriptionProvider = "deepgram" }
            }
        }.frame(maxWidth: .infinity, alignment: .leading)
    }

    private var modelStep: some View {
        HStack(alignment: .center, spacing: 72) {
            VStack(alignment: .leading, spacing: 0) {
                heading(local ? "Download a model" : "Connect Deepgram", local ? "Needed to transcribe offline." : "Your Deepgram API key.")
            }.frame(width: 340, alignment: .leading)
            WelcomeProviderSetup().frame(maxWidth: .infinity)
        }
    }

    private var readyStep: some View {
        VStack(spacing: 32) {
            heading("You're all set", "Import a file or start a recording.", centered: true)
            VStack(spacing: 14) {
                Image(systemName: "arrow.down.to.line").font(.system(size: 20, weight: .medium)).foregroundStyle(StudioStyle.ink)
                    .frame(width: 44, height: 44).background(StudioStyle.hover, in: .circle)
                Text("Drop an audio or video file here.").font(.system(size: 15)).foregroundStyle(StudioStyle.ink2)
            }
            .frame(maxWidth: 720).frame(height: 200)
            .background(dropping ? StudioStyle.hover : StudioStyle.surface, in: .rect(cornerRadius: 20))
            .overlay { RoundedRectangle(cornerRadius: 20).strokeBorder(dropping ? StudioStyle.ink3 : StudioStyle.line) }
            .dropDestination(for: URL.self) { urls, _ in
                guard let url = urls.first else { return false }
                Task {
                    await finish(importRecording: false)
                    await store.importFile(url)
                }
                return true
            } isTargeted: { dropping = $0 }
        }
    }

    private func heading(_ title: String, _ subtitle: String, centered: Bool = false) -> some View {
        VStack(alignment: centered ? .center : .leading, spacing: 10) {
            Text(title).font(.system(size: 34, weight: .semibold)).tracking(-0.6).foregroundStyle(StudioStyle.ink)
                .multilineTextAlignment(centered ? .center : .leading)
            Text(subtitle).font(.system(size: 16)).foregroundStyle(StudioStyle.ink2)
        }
    }

    private var footer: some View {
        HStack(spacing: 10) {
            if local {
                Label("Audio stays on this Mac", systemImage: "lock").font(.system(size: 13)).foregroundStyle(StudioStyle.ink3)
            }
            Spacer()
            if saving { ProgressView().controlSize(.small) }
            if step > 0 { Button("Back") { move(to: step - 1) }.studioButton().disabled(saving) }
            if step == count - 1 {
                Button("Explore first") { Task { await finish(importRecording: false) } }.studioButton().disabled(saving)
                Button("Import recording", systemImage: "square.and.arrow.down") { Task { await finish(importRecording: true) } }
                    .studioButton(.primary).keyboardShortcut(.defaultAction).disabled(saving)
            } else {
                Button(step == 3 && !providerReady ? "Skip for now" : "Continue", systemImage: "arrow.right") { move(to: step + 1) }
                    .studioButton(.primary).keyboardShortcut(.defaultAction)
            }
        }
        .controlSize(.large)
        .padding(.horizontal, 64).frame(height: 84)
    }

    private var providerReady: Bool {
        local ? store.environment?.models.contains(where: \.installed) == true : store.environment?.deepgram.configured == true
    }

    private func move(to next: Int) {
        guard (0..<count).contains(next), !saving else { return }
        withAnimation(reduceMotion ? nil : .easeOut(duration: 0.2)) { step = next }
    }

    private func finish(importRecording: Bool) async {
        guard !saving else { return }
        saving = true
        defer { saving = false }
        await store.completeWelcome(importRecording: importRecording)
    }
}

/// Puts the icon after the title, as in "Let's begin →".
private struct TrailingIconLabel: LabelStyle {
    func makeBody(configuration: Configuration) -> some View {
        HStack(spacing: 6) { configuration.title; configuration.icon.imageScale(.small) }
    }
}
