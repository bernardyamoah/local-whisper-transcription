import SwiftUI

struct StudioSidebar: View {
    @Environment(StudioStore.self) private var store

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack(spacing: 6) {
                Button { store.route = .capture } label: {
                    Label("Record", systemImage: "mic.fill").frame(maxWidth: .infinity, alignment: .leading)
                }.studioButton(.primary).disabled(store.busy).help("New recording — Command-N")
                Button("Import", systemImage: "square.and.arrow.down") { store.showImporter = true }
                    .labelStyle(.iconOnly).studioIconButton().disabled(store.busy || store.recording.active)
                    .help("Import recording — Command-O")
            }.padding(.top, 8).padding(.bottom, 12)

            SidebarItem(title: "Library", icon: "books.vertical", selected: store.route == .library, count: store.totalJobs > 0 ? store.totalJobs : nil) {
                store.route = .library
            }

            if !store.jobs.isEmpty {
                Text("Recent").font(.system(size: 11, weight: .medium)).foregroundStyle(StudioStyle.ink3)
                    .padding(.horizontal, 10).padding(.top, 18).padding(.bottom, 4)
                ForEach(store.jobs.prefix(6)) { job in RecentItem(job: job, selected: store.route == .job(job.id)) { store.route = .job(job.id) } }
            }
            Spacer(minLength: 12)
            HStack(spacing: 7) {
                Image(systemName: store.preferences.transcriptionProvider == "local" ? "lock.shield" : "cloud")
                Text(store.preferences.transcriptionProvider == "local" ? "On this Mac" : "Deepgram")
            }.font(.caption).foregroundStyle(StudioStyle.ink2)
                .padding(.horizontal, 10).padding(.bottom, 8)
            SidebarItem(title: "Settings", icon: "gearshape", selected: store.route == .settings, badge: store.updates.updateAvailable) {
                store.route = .settings
            }.padding(.bottom, 12)
        }
        .padding(.horizontal, 10)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .background { StudioStyle.sidebar.ignoresSafeArea() }
        .navigationSplitViewColumnWidth(min: 210, ideal: 240, max: 300)
    }
}

private struct RecentItem: View {
    let job: JobSummary
    let selected: Bool
    let action: () -> Void
    @State private var hovering = false

    var body: some View {
        Button(action: action) {
            VStack(alignment: .leading, spacing: 2) {
                Text(job.title).font(.system(size: 13, weight: selected ? .semibold : .medium)).foregroundStyle(StudioStyle.ink).lineLimit(1)
                Group {
                    if job.active { Text("Transcribing, \(Int(job.progress))%") }
                    else { Text("\(Date(timeIntervalSince1970: job.created).formatted(.relative(presentation: .named))), \(StudioStyle.time(job.duration))") }
                }.font(.system(size: 11)).foregroundStyle(StudioStyle.ink3).lineLimit(1)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.horizontal, 10).padding(.vertical, 6)
            .background(selected ? StudioStyle.paper : hovering ? StudioStyle.hover.opacity(0.5) : .clear, in: .rect(cornerRadius: 6))
            .overlay { RoundedRectangle(cornerRadius: 6).strokeBorder(selected ? StudioStyle.line : .clear) }
            .contentShape(.rect(cornerRadius: 6))
        }.buttonStyle(.plain).onHover { hovering = $0 }
    }
}
