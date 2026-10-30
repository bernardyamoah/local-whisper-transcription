import SwiftUI

struct DestinationSettingsView: View {
    @Environment(StudioStore.self) private var store
    @State private var destinations: ExportDestinations?
    @State private var failure: String?
    var body: some View {
        SettingsPage(title: "Destinations", subtitle: "Where exported notes can go. Nothing is sent until you choose Send.") {
            SettingsGroup {
                ForEach([StudioIntegration.obsidian, .notion, .webhook]) { integration in
                    IntegrationRow(integration: integration, configured: configured(integration), detail: detail(integration),
                                   destinations: destinations, disabled: destinations == nil) {
                        Task { await load() }
                    }
                }
            }
            if let failure {
                HStack(spacing: 10) {
                    Text(failure).font(.callout).foregroundStyle(StudioStyle.record)
                    Button("Retry") { Task { await load() } }.studioButton()
                }
            } else if destinations == nil { ProgressView().controlSize(.small) }
        }
        .task { await load() }
    }
    private func configured(_ integration: StudioIntegration) -> Bool {
        guard let destinations else { return false }
        switch integration {
        case .obsidian: return !destinations.obsidianVault.isEmpty
        case .notion: return destinations.notionConnected && !destinations.notionParentId.isEmpty
        case .webhook: return destinations.webhookConnected
        default: return false
        }
    }
    private func detail(_ integration: StudioIntegration) -> String? {
        guard let destinations else { return nil }
        switch integration {
        case .obsidian: return "\(URL(filePath: destinations.obsidianVault).lastPathComponent), folder \(destinations.obsidianFolder)"
        case .webhook: return URL(string: destinations.webhookUrl)?.host
        default: return nil
        }
    }
    private func load() async {
        guard let api = store.api else { failure = "The local service is unavailable."; return }
        do { destinations = try await api.request("export-destinations"); failure = nil }
        catch { failure = error.localizedDescription }
    }
}
