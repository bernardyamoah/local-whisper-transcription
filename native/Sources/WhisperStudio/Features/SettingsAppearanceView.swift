import SwiftUI

/// Appearance page: three preview tiles for Light, Dark and System.
struct SettingsAppearanceView: View {
    @Environment(StudioStore.self) private var store
    private let options: [(id: String, title: String, detail: String)] = [
        ("light", "Light", "Light"), ("dark", "Dark", "Dark"), ("system", "System", "Changes with your Mac"),
    ]

    var body: some View {
        SettingsPage(title: "Appearance") {
            HStack(alignment: .top, spacing: 16) {
                ForEach(options, id: \.id) { option in
                    let selected = store.preferences.appearance == option.id
                    Button { setTheme(option.id) } label: {
                        VStack(alignment: .leading, spacing: 12) {
                            preview(option.id)
                                .frame(maxWidth: .infinity).frame(height: 150)
                                .clipShape(.rect(cornerRadius: 12))
                                .overlay { RoundedRectangle(cornerRadius: 12).strokeBorder(selected ? StudioStyle.ink : StudioStyle.line, lineWidth: selected ? 2 : 1) }
                            HStack(spacing: 10) {
                                Circle().strokeBorder(selected ? StudioStyle.ink : StudioStyle.ink3, lineWidth: selected ? 5 : 1.5).frame(width: 16, height: 16)
                                VStack(alignment: .leading, spacing: 2) {
                                    Text(option.title).font(.system(size: 14, weight: .semibold)).foregroundStyle(StudioStyle.ink)
                                    Text(option.detail).font(.system(size: 12)).foregroundStyle(StudioStyle.ink3)
                                }
                            }
                        }.contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel(option.title)
                    .accessibilityAddTraits(selected ? .isSelected : [])
                }
            }
        }
    }

    @ViewBuilder private func preview(_ id: String) -> some View {
        switch id {
        case "light": PreviewImage(name: "appearance-light")
        case "dark": PreviewImage(name: "appearance-dark")
        default:
            HStack(spacing: 0) {
                PreviewImage(name: "appearance-light", alignment: .leading)
                PreviewImage(name: "appearance-dark", alignment: .trailing)
            }
        }
    }

    /// Same as the Theme row used to do: applies at once and saves.
    private func setTheme(_ value: String) {
        var next = store.preferences
        next.appearance = value
        Task { await store.savePreferences(next) }
    }
}

private struct PreviewImage: View {
    let name: String
    var alignment: Alignment = .topLeading
    private var image: NSImage? {
        if let url = Bundle.main.url(forResource: name, withExtension: "png", subdirectory: "BrandIcons") {
            return NSImage(contentsOf: url)
        }
        #if DEBUG
        let url = URL(filePath: #filePath).deletingLastPathComponent().deletingLastPathComponent()
            .appending(path: "Resources/BrandIcons/\(name).png")
        return NSImage(contentsOf: url)
        #else
        return nil
        #endif
    }
    var body: some View {
        GeometryReader { geometry in
            if let image {
                Image(nsImage: image).resizable().scaledToFill()
                    .frame(width: geometry.size.width, height: geometry.size.height, alignment: alignment).clipped()
            } else {
                StudioStyle.surface
            }
        }.accessibilityHidden(true)
    }
}
