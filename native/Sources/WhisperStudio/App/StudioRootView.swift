import SwiftUI
import UniformTypeIdentifiers

struct StudioRootView: View {
    @Environment(StudioStore.self) private var store
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    var body: some View {
        @Bindable var store = store
        Group {
            if store.loading {
                VStack(spacing: 14) {
                    ProgressView().controlSize(.small)
                    Text("Opening your workspace").font(.callout).foregroundStyle(StudioStyle.ink2)
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .background { WorkspaceBackground() }
            } else if store.api == nil {
                VStack(spacing: 20) {
                    Image(systemName: "powerplug").font(.system(size: 20, weight: .medium)).foregroundStyle(StudioStyle.ink)
                        .frame(width: 52, height: 52).background(StudioStyle.hover, in: .circle)
                    VStack(spacing: 8) {
                        Text("Unable to open the workspace").font(.system(size: 22, weight: .semibold))
                        Text(store.error ?? "The local engine is unavailable.").font(.callout).foregroundStyle(StudioStyle.ink2)
                            .multilineTextAlignment(.center).frame(maxWidth: 420)
                    }
                    Button("Try Again", systemImage: "arrow.clockwise") { Task { await store.start() } }.studioButton(.primary)
                    Label("Your recordings and transcripts are safe on this Mac.", systemImage: "lock")
                        .font(.caption).foregroundStyle(StudioStyle.ink3).padding(.top, 8)
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .background { WorkspaceBackground() }
            } else if store.showOnboarding {
                WelcomeView()
            } else if store.route == .settings {
                StudioSettingsView()
            } else {
                NavigationSplitView {
                    StudioSidebar()
                } detail: {
                    Group {
                        switch store.route {
                        case .capture, nil: CaptureView()
                        case .library: LibraryView()
                        case .settings: StudioSettingsView()
                        case .job(let id): TranscriptView(jobId: id).id(id)
                        }
                    }
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                    .background { WorkspaceBackground() }

                    .safeAreaInset(edge: .bottom) {
                        if store.recording.active && store.route != .capture { RecordingIsland().padding() }
                    }
                }
                .navigationSplitViewStyle(.balanced)
                .navigationTitle("Whisper Studio")
                .toolbar(removing: .title)
                .background { WorkspaceBackground() }
            }
        }
        .animation(reduceMotion ? nil : StudioStyle.spring, value: store.showOnboarding)
        .fileImporter(isPresented: $store.showImporter, allowedContentTypes: [.audio, .movie, .mpeg4Movie, .data]) { result in
            switch result {
            case .success(let url): Task { await store.importFile(url) }
            case .failure(let error): store.error = error.localizedDescription
            }
        }
        .overlay(alignment: .top) {
            if let error = store.error, store.api != nil {
                HStack(spacing: 12) {
                    Label(error, systemImage: "exclamationmark.circle").font(.callout)
                    Button("Dismiss", systemImage: "xmark") { store.error = nil }.labelStyle(.iconOnly).buttonStyle(.plain)
                }.padding().studioGlass(radius: 14).padding().frame(maxWidth: 640)
            }
        }
        .overlay(alignment: .bottom) {
            if let notice = store.notice {
                Text(notice).font(.callout).padding(.horizontal, 16).padding(.vertical, 10).studioGlass(radius: 20).padding()
                    .task(id: notice) {
                        do { try await Task.sleep(for: .seconds(4)); store.notice = nil } catch { }
                    }
            }
        }
    }
}
