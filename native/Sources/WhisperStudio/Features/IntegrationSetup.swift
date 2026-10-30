import SwiftUI
import AppKit

enum StudioIntegration: String, Identifiable, CaseIterable {
    case deepgram, jev, obsidian, notion, webhook
    case googleMeet = "google-meet"
    var id: String { rawValue }
    var title: String {
        switch self { case .deepgram: "Deepgram"; case .googleMeet: "Google Meet"; case .jev: "Smart Moments"; case .obsidian: "Obsidian"; case .notion: "Notion"; case .webhook: "Webhook" }
    }
    var subtitle: String {
        switch self {
        case .deepgram: "Cloud transcription for files where you choose it."
        case .googleMeet: "Automatic names for meeting speakers."
        case .jev: "Decisions, actions, and key moments."
        case .obsidian: "Markdown in your vault."
        case .notion: "Send to your connected page."
        case .webhook: "Send to your workflow over HTTPS."
        }
    }
    var provider: Bool { self == .deepgram || self == .googleMeet || self == .jev }
    var apiKeyProvider: Bool { self == .deepgram || self == .jev }
}

private struct GoogleAuthorization: Decodable { let authorizationUrl: URL }

/// One connection or destination: icon, name, status and description, with its setup form inline below.
struct IntegrationRow: View {
    let integration: StudioIntegration
    let configured: Bool
    var detail: String?
    var destinations: ExportDestinations?
    var disabled = false
    let onSaved: () -> Void
    @State private var expanded = false

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack(spacing: 14) {
                SettingsIconTile(name: integration.rawValue)
                VStack(alignment: .leading, spacing: 3) {
                    HStack(spacing: 10) {
                        Text(integration.title).font(.system(size: 14.5, weight: .semibold)).foregroundStyle(StudioStyle.ink)
                        SettingsStatus(text: status, ok: configured)
                    }
                    Text(integration.subtitle).font(.system(size: 13)).foregroundStyle(StudioStyle.ink2)
                    if let detail, configured { Text(detail).font(.system(size: 12)).foregroundStyle(StudioStyle.ink3).lineLimit(1) }
                }
                Spacer(minLength: 12)
                if !expanded {
                    Button(configured ? "Edit setup" : integration == .googleMeet ? "Continue with Google" : "Set up") { expanded = true }
                        .studioButton(configured ? .secondary : .primary).disabled(disabled)
                }
            }
            .padding(.horizontal, 18).padding(.vertical, 16)
            if expanded {
                IntegrationSetup(integration: integration, configured: configured, destinations: destinations, onSaved: onSaved) {
                    expanded = false
                }
                .padding(.horizontal, 18).padding(.bottom, 18)
            }
        }
    }

    private var status: String {
        if integration.provider { return configured ? "Connected" : "Not connected" }
        return configured ? "Configured" : "Not set up"
    }
}

struct IntegrationSetup: View {
    @Environment(StudioStore.self) private var store
    let integration: StudioIntegration
    let configured: Bool
    var destinations: ExportDestinations?
    let onSaved: () -> Void
    let close: () -> Void
    @State private var key = ""
    @State private var location = ""
    @State private var folder = "Whisper Studio"
    @State private var working = false
    @State private var failure: String?
    @State private var confirmDisconnect = false

    private var googleClientID: String {
        (Bundle.main.object(forInfoDictionaryKey: "GoogleMeetClientID") as? String)?
            .trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
    }
    private var googleClientSecret: String {
        (Bundle.main.object(forInfoDictionaryKey: "GoogleMeetClientSecret") as? String)?
            .trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
    }

    private var valid: Bool {
        if integration == .googleMeet { return !googleClientID.isEmpty && !googleClientSecret.isEmpty }
        if integration.provider { return !key.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty }
        if integration == .notion { return !location.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty && (configured || !key.isEmpty) }
        return !location.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            Text(intro).font(.system(size: 13)).foregroundStyle(StudioStyle.ink2).fixedSize(horizontal: false, vertical: true)
            fields
            if let failure {
                Label(failure, systemImage: "exclamationmark.circle").font(.callout).foregroundStyle(StudioStyle.record)
                    .fixedSize(horizontal: false, vertical: true).accessibilityAddTraits(.updatesFrequently)
            }
            HStack(spacing: 8) {
                if configured && integration.provider {
                    Button("Disconnect", role: .destructive) { confirmDisconnect = true }.studioButton(.destructive).disabled(working)
                }
                Spacer()
                if working { ProgressView().controlSize(.small) }
                Button("Cancel", action: close).studioButton().disabled(working)
                Button(actionTitle) { Task { await save() } }.studioButton(.primary)
                    .keyboardShortcut(.defaultAction).disabled(working || !valid)
            }
        }
        .padding(16)
        .background(StudioStyle.paper, in: .rect(cornerRadius: 10))
        .overlay { RoundedRectangle(cornerRadius: 10).strokeBorder(StudioStyle.line) }
        .onAppear {
            switch integration {
            case .obsidian: location = destinations?.obsidianVault ?? ""; folder = destinations?.obsidianFolder ?? "Whisper Studio"
            case .notion: location = destinations?.notionParentId ?? ""
            case .webhook: location = destinations?.webhookUrl ?? ""
            default: break
            }
        }
        .confirmationDialog("Disconnect \(integration.title)?", isPresented: $confirmDisconnect) {
            Button("Disconnect", role: .destructive) { Task { await disconnect() } }
        }
    }

    private var actionTitle: String {
        if integration == .googleMeet { return "Continue with Google" }
        return integration.provider ? "Connect" : "Save"
    }

    private var intro: String {
        switch integration {
        case .deepgram: "Connect with your Deepgram API key."
        case .googleMeet: "Sign in with the Google account you use for Meet. Whisper Studio can name speakers after each call."
        case .jev: "Connect your TypeSafe API key for Smart Moments."
        case .obsidian: "Choose a vault and a folder for your Markdown exports."
        case .notion: "Add an integration token and a page shared with that integration."
        case .webhook: "Choose an HTTPS endpoint. Exports are sent only when you choose Send."
        }
    }

    @ViewBuilder private var fields: some View {
        VStack(alignment: .leading, spacing: 12) {
            if integration.apiKeyProvider {
                field(integration == .jev ? "TypeSafe API key" : "API key") {
                    SecureField(configured ? "Enter a replacement key" : "Paste API key", text: $key)
                }
            } else if integration == .googleMeet {
                if googleClientID.isEmpty {
                    Text("Google Meet is not available in this build.").font(.callout).foregroundStyle(StudioStyle.ink3)
                } else if working {
                    Label("Finish signing in in your browser", systemImage: "safari").font(.callout.weight(.medium)).foregroundStyle(StudioStyle.ink2)
                }
            } else if integration == .obsidian {
                field("Vault") {
                    Button {
                        let panel = NSOpenPanel(); panel.canChooseDirectories = true; panel.canChooseFiles = false
                        panel.allowsMultipleSelection = false; panel.prompt = "Choose vault"
                        if panel.runModal() == .OK, let url = panel.url { location = url.path }
                    } label: {
                        HStack {
                            Image(systemName: "folder")
                            Text(location.isEmpty ? "Choose vault…" : URL(filePath: location).lastPathComponent).lineLimit(1)
                            Spacer()
                        }.frame(maxWidth: .infinity)
                    }.studioButton().help(location)
                }
                field("Folder in vault") { TextField("Whisper Studio", text: $folder) }
            } else {
                field(integration == .notion ? "Parent page ID" : "Endpoint URL") {
                    TextField(integration == .notion ? "Page ID" : "https://", text: $location)
                }
                field(integration == .notion ? "Integration token" : "Bearer token, optional") {
                    SecureField(configured ? "Leave blank to keep the saved token" : "Paste token", text: $key)
                }
            }
        }.textFieldStyle(.roundedBorder)
    }

    private func field<Content: View>(_ title: String, @ViewBuilder content: () -> Content) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(title).font(.system(size: 12.5, weight: .medium)).foregroundStyle(StudioStyle.ink2)
            content()
        }
    }

    private func save() async {
        guard let api = store.api else { failure = "The local service is unavailable. Try again."; return }
        failure = nil
        let value = location.trimmingCharacters(in: .whitespacesAndNewlines)
        if integration == .webhook {
            guard let url = URL(string: value), url.scheme == "https", url.host != nil else { failure = "Enter a valid HTTPS endpoint."; return }
        }
        if integration == .obsidian {
            var directory: ObjCBool = false
            guard FileManager.default.fileExists(atPath: value, isDirectory: &directory), directory.boolValue else { failure = "Choose an existing vault folder."; return }
            guard !folder.hasPrefix("/"), !folder.split(separator: "/").contains("..") else { failure = "Choose a folder inside your vault."; return }
        }
        working = true
        defer { working = false }
        do {
            if integration == .googleMeet {
                let authorization: GoogleAuthorization = try await api.request(
                    "providers/google-meet/start",
                    method: "POST",
                    body: [
                        "client_id": googleClientID,
                        "client_secret": googleClientSecret,
                    ]
                )
                NSWorkspace.shared.open(authorization.authorizationUrl)
                for _ in 0..<60 {
                    try await Task.sleep(for: .seconds(2))
                    try await store.refreshEnvironment()
                    if store.environment?.googleMeet.configured == true {
                        key = ""; finished(); return
                    }
                }
                throw StudioFailure(message: "Google connection timed out. Return here and try again.")
            } else if integration.provider {
                try await api.mutate("providers/\(integration.rawValue)", body: ["api_key": key.trimmingCharacters(in: .whitespacesAndNewlines)])
                try await store.refreshEnvironment()
            } else {
                var body: [String: Any] = [:]
                switch integration {
                case .obsidian: body = ["obsidian_vault": value, "obsidian_folder": folder]
                case .notion: body = ["notion_parent_id": value]; if !key.isEmpty { body["notion_token"] = key }
                case .webhook: body = ["webhook_url": value]; if !key.isEmpty { body["webhook_secret"] = key }
                default: break
                }
                try await api.mutate("export-destinations", method: "PUT", body: body)
            }
            key = ""; finished()
        } catch { failure = error.localizedDescription }
    }

    private func finished() {
        store.notice = integration.provider ? "\(integration.title) connected" : "Destination saved"
        onSaved(); close()
    }

    private func disconnect() async {
        guard let api = store.api else { return }
        working = true
        defer { working = false }
        do {
            try await api.mutate("providers/\(integration.rawValue)", method: "DELETE", body: ["confirm": true])
            try await store.refreshEnvironment(); onSaved(); close()
        } catch { failure = error.localizedDescription }
    }
}
