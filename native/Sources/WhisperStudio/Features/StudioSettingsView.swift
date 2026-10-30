import SwiftUI

struct StudioSettingsView: View {
    @Environment(StudioStore.self) private var store
    @State private var section = SettingsCategory.preferences
    var body: some View {
        HStack(spacing: 0) {
            VStack(alignment: .leading, spacing: 2) {
                Button { store.route = .library } label: {
                    Label("Back to library", systemImage: "arrow.left").font(.system(size: 13, weight: .medium))
                        .foregroundStyle(StudioStyle.ink2).padding(.horizontal, 10).frame(height: 30)
                        .contentShape(Rectangle())
                }.buttonStyle(.plain).padding(.top, 8)
                Text("Settings").font(.system(size: 20, weight: .semibold)).foregroundStyle(StudioStyle.ink)
                    .padding(.horizontal, 10).padding(.top, 18).padding(.bottom, 10)
                ForEach(SettingsCategory.allCases) { item in
                    SidebarItem(title: item.title, icon: item.icon, selected: section == item, badge: item == .updates && store.updates.updateAvailable) {
                        section = item
                    }
                }
                Spacer()
                Text("Whisper Studio \(store.environment?.version ?? store.updates.currentVersion)")
                    .font(.caption).foregroundStyle(StudioStyle.ink3).padding(.horizontal, 10).padding(.bottom, 14)
            }
            .padding(.horizontal, 10)
            .frame(width: 240)
            .frame(maxHeight: .infinity, alignment: .top)
            .background { StudioStyle.sidebar.ignoresSafeArea() }
            .overlay(alignment: .trailing) { Rectangle().fill(StudioStyle.line).frame(width: 1).ignoresSafeArea() }

            Group {
                switch section {
                case .appearance: SettingsAppearanceView()
                case .preferences: PreferencesView()
                case .connections: ConnectionsView()
                case .destinations: DestinationSettingsView()
                case .models: ModelsView { section = .connections }
                case .storage: StorageView()
                case .updates: UpdatesView()
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
            .id(section)
        }
        .background { StudioStyle.paper.ignoresSafeArea() }
    }
}
