import SwiftUI

struct UpdatesView: View {
    @Environment(StudioStore.self) private var store
    @AppStorage("automaticallyDownloadUpdates") private var automaticallyDownload = false

    var body: some View {
        SettingsPage(title: "Updates") {
            VStack(alignment: .leading, spacing: 14) {
                HStack(alignment: .center, spacing: 14) {
                    VStack(alignment: .leading, spacing: 4) {
                        Text(statusTitle).font(.system(size: 20, weight: .semibold)).tracking(-0.3)
                        Text(statusDetail).font(.callout).foregroundStyle(failed ? StudioStyle.record : StudioStyle.ink2)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                    Spacer(minLength: 12)
                    action
                }
                if case .downloading = store.updates.phase {
                    ProgressView().progressViewStyle(.linear).tint(StudioStyle.ink)
                }
            }
            .padding(22)
            .background(StudioStyle.surface, in: .rect(cornerRadius: 14))
            .overlay { RoundedRectangle(cornerRadius: 14).strokeBorder(StudioStyle.line) }

            SettingsGroup {
                SettingsRow(title: "Automatically download updates", description: "Downloaded updates wait in Downloads until you open the installer.") {
                    Toggle("Automatically download updates", isOn: $automaticallyDownload).toggleStyle(StudioSwitchStyle()).labelsHidden()
                }
                SettingsRow(title: "Installed version") {
                    HStack(spacing: 12) {
                        Text(store.updates.currentVersion).foregroundStyle(StudioStyle.ink2)
                        Button("Check Now") { Task { await store.updates.check(manual: true) } }.studioButton()
                            .disabled(store.updates.phase == .checking)
                    }
                }
                if let release = store.updates.latest {
                    SettingsRow(title: "Latest version") { Text(release.version).foregroundStyle(StudioStyle.ink2) }
                    SettingsRow(title: "Download size") {
                        Text(release.sizeBytes.formatted(.byteCount(style: .file))).foregroundStyle(StudioStyle.ink2)
                    }
                }
            }
        }
        .onChange(of: automaticallyDownload) { _, enabled in
            if enabled, store.updates.updateAvailable { Task { await store.updates.download() } }
        }
    }

    private var failed: Bool { if case .failed = store.updates.phase { true } else { false } }

    @ViewBuilder private var action: some View {
        switch store.updates.phase {
        case .checking, .downloading:
            ProgressView().controlSize(.small)
        case .available:
            Button("Download", systemImage: "arrow.down.to.line") { Task { await store.updates.download() } }.studioButton(.primary)
        case .ready:
            Button("Open Installer", systemImage: "shippingbox") { store.updates.openInstaller() }.studioButton(.primary)
        default:
            EmptyView()
        }
    }

    private var statusTitle: String {
        switch store.updates.phase {
        case .idle: "Updates"
        case .checking: "Checking for updates…"
        case .current: "Whisper Studio is up to date"
        case .available: "An update is available"
        case .downloading: "Downloading update…"
        case .ready: "Update ready to install"
        case .failed: "Couldn’t check for updates"
        }
    }

    private var statusDetail: String {
        switch store.updates.phase {
        case .available: "Version \(store.updates.latest?.version ?? "") is ready to download."
        case .downloading: "You can keep using Whisper Studio while it downloads."
        case .ready(let url): "Saved to \(url.lastPathComponent)."
        case .failed(let message): message
        default: "Current version \(store.updates.currentVersion)"
        }
    }
}
