import SwiftUI

/// Step 2 of the welcome: download a model, or connect Deepgram when the cloud was chosen.
struct WelcomeProviderSetup: View {
    @Environment(StudioStore.self) private var store
    @State private var key = ""
    @State private var working = false
    @State private var failure: String?

    private var selectedModel: String? { store.environment?.presets?[store.preferences.preset]?.model }

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            if store.preferences.transcriptionProvider == "local" {
                VStack(spacing: 0) {
                    let models = store.environment?.models ?? []
                    ForEach(Array(models.enumerated()), id: \.element.id) { index, model in
                        modelRow(model)
                        if index < models.count - 1 { Rectangle().fill(StudioStyle.line).frame(height: 1) }
                    }
                }
                .background(StudioStyle.surface, in: .rect(cornerRadius: 16))
                .overlay { RoundedRectangle(cornerRadius: 16).strokeBorder(StudioStyle.line) }
                .clipShape(.rect(cornerRadius: 16))
            } else if store.environment?.deepgram.configured == true {
                Label("Deepgram connected", systemImage: "checkmark.circle").font(.system(size: 15, weight: .medium)).foregroundStyle(StudioStyle.ink)
            } else {
                VStack(alignment: .leading, spacing: 8) {
                    Text("API key").font(.system(size: 12.5, weight: .medium)).foregroundStyle(StudioStyle.ink2)
                    HStack(spacing: 10) {
                        SecureField("Paste your Deepgram API key", text: $key).textFieldStyle(.roundedBorder).controlSize(.large)
                            .onSubmit { if !key.isEmpty && !working { Task { await connect() } } }
                        Button(working ? "Connecting…" : "Connect") { Task { await connect() } }.studioButton(.primary)
                            .disabled(key.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty || working)
                    }
                }
            }
            if let failure { Text(failure).font(.callout).foregroundStyle(StudioStyle.record) }
        }
    }

    private func modelRow(_ model: ModelInfo) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 14) {
                VStack(alignment: .leading, spacing: 4) {
                    HStack(spacing: 10) {
                        Text(model.name).font(.system(size: 16, weight: .semibold))
                        Text("\(model.id), \(model.estimate)").font(.system(size: 12.5)).foregroundStyle(StudioStyle.ink3)
                    }
                    if model.downloading { Text(model.phase).font(.system(size: 13)).foregroundStyle(StudioStyle.ink2) }
                    if let error = model.error { Text(error).font(.system(size: 13)).foregroundStyle(StudioStyle.record) }
                }
                Spacer(minLength: 12)
                if model.installed {
                    if selectedModel == model.id {
                        Label("Selected", systemImage: "checkmark.circle").font(.system(size: 13, weight: .medium)).foregroundStyle(StudioStyle.ink)
                    } else {
                        Button("Use model") { select(model.id) }.studioButton()
                    }
                } else if model.downloading {
                    ProgressView().controlSize(.small)
                } else {
                    Button("Download", systemImage: "arrow.down.to.line") { Task { await download(model.id) } }.studioButton().disabled(working)
                }
            }
            if model.downloading, let progress = model.progress {
                ProgressView(value: progress, total: 100).progressViewStyle(.linear).tint(StudioStyle.ink)
            }
        }
        .padding(.horizontal, 22).padding(.vertical, 18)
        .background(model.downloading ? StudioStyle.hover : .clear)
    }

    private func download(_ id: String) async {
        guard let api = store.api else { return }
        working = true; failure = nil
        defer { working = false }
        do {
            try await api.mutate("models/\(id)", body: ["confirm": true])
            select(id)
            try await store.refreshEnvironment()
        } catch { failure = error.localizedDescription }
    }

    private func select(_ model: String) {
        if let preset = store.environment?.presets?.first(where: { $0.value.model == model })?.key {
            store.preferences.preset = preset
        }
    }

    private func connect() async {
        guard let api = store.api else { return }
        working = true; failure = nil
        defer { working = false }
        do {
            try await api.mutate("providers/deepgram", body: ["api_key": key.trimmingCharacters(in: .whitespacesAndNewlines)])
            key = ""
            try await store.refreshEnvironment()
        } catch { failure = error.localizedDescription }
    }
}
