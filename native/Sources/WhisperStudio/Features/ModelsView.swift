import SwiftUI

struct ModelsView: View {
    @Environment(StudioStore.self) private var store
    var openConnections: () -> Void = {}
    @State private var delete: ModelInfo?

    private var selectedModel: String? { store.environment?.presets?[store.preferences.preset]?.model }

    var body: some View {
        SettingsPage(title: "Models", subtitle: "Models run on this Mac and work offline. Nothing is downloaded until you choose to.") {
            SettingsGroup(label: "On this Mac") {
                ForEach(store.environment?.models ?? []) { model in row(model) }
            }
            SettingsGroup(label: "Cloud, optional") {
                HStack(spacing: 14) {
                    SettingsIconTile(name: "deepgram")
                    VStack(alignment: .leading, spacing: 3) {
                        HStack(spacing: 10) {
                            Text("Deepgram").font(.system(size: 14.5, weight: .semibold))
                            SettingsStatus(text: deepgram ? "Connected" : "Not connected", ok: deepgram)
                        }
                        Text("Audio is sent to Deepgram only for files where you pick it.").font(.system(size: 13)).foregroundStyle(StudioStyle.ink2)
                    }
                    Spacer(minLength: 12)
                    Button(deepgram ? "Manage" : "Add API key", action: openConnections).studioButton(deepgram ? .secondary : .primary)
                }.padding(.horizontal, 18).padding(.vertical, 16)
            }
        }
        .confirmationDialog("Remove downloaded model?", isPresented: Binding(get: { delete != nil }, set: { if !$0 { delete = nil } }), presenting: delete) { model in
            Button("Remove \(model.name)", role: .destructive) { Task { await store.perform("models/\(model.id)", method: "DELETE", body: ["confirm": true]) } }
        }
    }

    private var deepgram: Bool { store.environment?.deepgram.configured == true }

    private func row(_ model: ModelInfo) -> some View {
        let selected = selectedModel == model.id
        return VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 14) {
                Button { select(model) } label: {
                    Circle().strokeBorder(selected ? StudioStyle.ink : StudioStyle.ink3, lineWidth: selected ? 5 : 1.5).frame(width: 18, height: 18)
                }.buttonStyle(.plain).disabled(!model.installed).help(model.installed ? "Use for new transcripts" : "Download to use this model")
                    .accessibilityLabel("Use \(model.name)").accessibilityAddTraits(selected ? .isSelected : [])
                VStack(alignment: .leading, spacing: 3) {
                    HStack(spacing: 8) {
                        Text(model.name).font(.system(size: 14.5, weight: .semibold))
                        Text("\(model.id), \(model.estimate)").font(.system(size: 12)).foregroundStyle(StudioStyle.ink3)
                        if selected {
                            Text("Default").font(.system(size: 11, weight: .semibold)).foregroundStyle(StudioStyle.ink2)
                                .padding(.horizontal, 7).padding(.vertical, 2).background(StudioStyle.hover, in: .rect(cornerRadius: 5))
                        }
                    }
                    if model.downloading { Text(model.phase).font(.system(size: 12.5)).foregroundStyle(StudioStyle.ink3) }
                    if let error = model.error { Text(error).font(.system(size: 12.5)).foregroundStyle(StudioStyle.record) }
                }
                Spacer(minLength: 12)
                if model.installed {
                    Label("Installed", systemImage: "checkmark.circle").font(.system(size: 12.5, weight: .medium)).foregroundStyle(StudioStyle.ink2)
                    Button("Remove", systemImage: "trash") { delete = model }.labelStyle(.iconOnly).studioIconButton(.ghost)
                        .foregroundStyle(StudioStyle.ink3).help("Remove \(model.name)")
                } else if model.downloading {
                    ProgressView().controlSize(.small)
                } else {
                    Button("Download", systemImage: "arrow.down.to.line") { Task { await store.perform("models/\(model.id)", body: ["confirm": true]) } }
                        .studioButton()
                }
            }
            if model.downloading, let progress = model.progress {
                ProgressView(value: progress, total: 100).progressViewStyle(.linear).tint(StudioStyle.ink)
            }
        }
        .padding(.horizontal, 18).padding(.vertical, 16)
    }

    private func select(_ model: ModelInfo) {
        guard model.installed, let preset = store.environment?.presets?.first(where: { $0.value.model == model.id })?.key else { return }
        var next = store.preferences
        next.preset = preset
        Task { await store.savePreferences(next) }
    }
}
