import SwiftUI
import UniformTypeIdentifiers

struct ExportSheet: View {
    let job: JobDetail
    @Environment(StudioStore.self) private var store
    @Environment(\.dismiss) private var dismiss
    @State private var format = "md"
    @State private var content = "transcript"
    @State private var timestamps = false
    @State private var busy = false
    @State private var error: String?
    @State private var destination = "file"
    @State private var confirmDelivery = false
    @State private var destinations: ExportDestinations?

    private var contentTitle: String { content == "transcript" ? "Transcript" : content == "minutes" ? "Meeting minutes" : "Action items" }
    private func isAvailable(_ value: String) -> Bool {
        switch value {
        case "obsidian": !(destinations?.obsidianVault.isEmpty ?? true)
        case "notion": destinations?.notionConnected == true && !(destinations?.notionParentId.isEmpty ?? true)
        case "webhook": !(destinations?.webhookUrl.isEmpty ?? true)
        default: true
        }
    }
    private var available: Bool { isAvailable(destination) }

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            VStack(alignment: .leading, spacing: 4) {
                Text("Export").font(.system(size: 20, weight: .semibold)).foregroundStyle(StudioStyle.ink)
                Text(job.title).font(.callout).foregroundStyle(StudioStyle.ink2).lineLimit(1)
            }.padding(.horizontal, 28).padding(.top, 24).padding(.bottom, 16)
            ScrollView {
                VStack(alignment: .leading, spacing: 22) {
                    VStack(alignment: .leading, spacing: 10) {
                        Text("What would you like to export?").font(.system(size: 12.5, weight: .medium)).foregroundStyle(StudioStyle.ink2)
                        HStack(spacing: 10) {
                            ExportChoice(title: "Transcript", subtitle: "Every word, ready to keep.", symbol: "doc.plaintext", selected: content == "transcript") { content = "transcript" }
                            ExportChoice(title: "Meeting minutes", subtitle: "Summary, decisions, and notes.", symbol: "doc.text", selected: content == "minutes") { content = "minutes"; normalizeFormat() }
                            ExportChoice(title: "Action items", subtitle: "Just the next steps.", symbol: "checklist", selected: content == "actions") { content = "actions"; normalizeFormat() }
                        }
                    }
                    VStack(alignment: .leading, spacing: 10) {
                        Text("Where should it go?").font(.system(size: 12.5, weight: .medium)).foregroundStyle(StudioStyle.ink2)
                        VStack(spacing: 0) {
                            ExportDestinationRow(title: "Save file", subtitle: "Choose a folder on your Mac.", platform: "file", selected: destination == "file") { destination = "file" }
                            Divider().overlay(StudioStyle.line)
                            ExportDestinationRow(title: "Obsidian", subtitle: isAvailable("obsidian") ? "Markdown in your vault." : "Set up Obsidian in Settings, Destinations.", platform: "obsidian", selected: destination == "obsidian", available: isAvailable("obsidian")) { destination = "obsidian" }
                            Divider().overlay(StudioStyle.line)
                            ExportDestinationRow(title: "Notion", subtitle: isAvailable("notion") ? "Send to your connected page." : "Set up Notion in Settings, Destinations.", platform: "notion", selected: destination == "notion", available: isAvailable("notion")) { destination = "notion" }
                            Divider().overlay(StudioStyle.line)
                            ExportDestinationRow(title: "Webhook", subtitle: isAvailable("webhook") ? "Send to your workflow." : "Set up Webhook in Settings, Destinations.", platform: "webhook", selected: destination == "webhook", available: isAvailable("webhook")) { destination = "webhook" }
                        }
                        .background(StudioStyle.surface, in: .rect(cornerRadius: 12))
                        .overlay { RoundedRectangle(cornerRadius: 12).strokeBorder(StudioStyle.line) }
                    }
                    if destination == "file" {
                        HStack(spacing: 10) {
                            Text("File format").font(.callout).foregroundStyle(StudioStyle.ink2)
                            Picker("File format", selection: $format) {
                                ForEach(["md", "txt", "pdf", "docx", "csv", "json", "bundle"] + (content == "transcript" ? ["srt", "vtt"] : []), id: \.self) { value in
                                    Text(value == "bundle" ? "Transcript + media (ZIP)" : value == "md" ? "Markdown" : value.uppercased()).tag(value)
                                }
                            }.labelsHidden().studioMenuControl().fixedSize()
                            Spacer()
                            if !["srt", "vtt"].contains(format) {
                                Toggle("Include timestamps", isOn: $timestamps).toggleStyle(.checkbox)
                            }
                        }
                    }
                    if let error { Text(error).font(.callout).foregroundStyle(StudioStyle.record) }
                }.padding(.horizontal, 28).padding(.bottom, 22)
            }.frame(height: 430)
            HStack(spacing: 10) {
                Spacer()
                if busy { ProgressView().controlSize(.small) }
                Button("Cancel", role: .cancel) { dismiss() }.studioButton().keyboardShortcut(.cancelAction).disabled(busy)
                Button(destination == "file" ? "Save file…" : "Send to \(destination.capitalized)", systemImage: destination == "file" ? "square.and.arrow.down" : "paperplane") {
                    if destination == "file" { Task { await save() } }
                    else { confirmDelivery = true }
                }.studioButton(.primary).keyboardShortcut(.defaultAction)
                    .disabled(busy || !available)
            }
            .padding(.horizontal, 28).padding(.vertical, 16)
            .background(StudioStyle.sidebar)
            .overlay(alignment: .top) { Rectangle().fill(StudioStyle.line).frame(height: 1) }
        }
        .frame(width: 640)
        .background { StudioStyle.paper.ignoresSafeArea() }
        .interactiveDismissDisabled(busy)
        .task {
            guard let api = store.api else { return }
            do { destinations = try await api.request("export-destinations") }
            catch { self.error = error.localizedDescription }
        }
        .confirmationDialog("Send \(contentTitle.lowercased()) to \(destination.capitalized)?", isPresented: $confirmDelivery) {
            Button("Send") { Task { await deliver() } }
        }
    }
    private func normalizeFormat() { if ["srt", "vtt"].contains(format) { format = "md" } }
    func save() async {
        guard let api = store.api else { return }
        let panel = NSSavePanel()
        let suffix = format == "bundle" ? "zip" : format
        panel.nameFieldStringValue = job.title.replacing("/", with: "-") + "." + suffix
        panel.allowedContentTypes = [UTType(filenameExtension: suffix) ?? .data]
        guard await panel.begin() == .OK, let destination = panel.url else { return }
        busy = true
        defer { busy = false }
        do {
            try await api.download("jobs/\(job.id)/export/\(format)?view=\(content)&timestamps=\(timestamps)", to: destination)
            store.notice = "Export saved"
            NSWorkspace.shared.activateFileViewerSelecting([destination])
            dismiss()
        } catch { self.error = error.localizedDescription }
    }
    func deliver() async {
        guard let api else { return }
        busy = true
        defer { busy = false }
        do {
            try await api.mutate("jobs/\(job.id)/deliver/\(destination)", body: ["view": content])
            store.notice = "Sent to \(destination.capitalized)"; dismiss()
        } catch { self.error = error.localizedDescription }
    }
    private var api: StudioAPI? { store.api }
}
