import SwiftUI

/// A settings page: centred column, title, one short subtitle.
struct SettingsPage<Content: View>: View {
    let title: String
    var subtitle: String?
    @ViewBuilder let content: Content
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 32) {
                VStack(alignment: .leading, spacing: 8) {
                    Text(title).font(.system(size: 26, weight: .semibold)).tracking(-0.4).foregroundStyle(StudioStyle.ink)
                    if let subtitle { Text(subtitle).font(.system(size: 14)).foregroundStyle(StudioStyle.ink2) }
                }
                content
            }
            .frame(maxWidth: 760, alignment: .leading)
            .frame(maxWidth: .infinity)
            .padding(.horizontal, 48).padding(.top, 56).padding(.bottom, 48)
        }
    }
}

/// A labelled rounded list whose children are separated by hairlines.
struct SettingsGroup<Content: View>: View {
    var label: String?
    @ViewBuilder let content: Content
    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            if let label { Text(label).font(.system(size: 12, weight: .medium)).foregroundStyle(StudioStyle.ink3) }
            VStack(spacing: 0) {
                Group(subviews: content) { subviews in
                    ForEach(subviews.indices, id: \.self) { index in
                        subviews[index]
                        if index < subviews.count - 1 { Rectangle().fill(StudioStyle.line).frame(height: 1) }
                    }
                }
            }
            .background(StudioStyle.surface, in: .rect(cornerRadius: 12))
            .overlay { RoundedRectangle(cornerRadius: 12).strokeBorder(StudioStyle.line) }
            .clipShape(.rect(cornerRadius: 12))
        }
    }
}

struct SettingsRow<Content: View>: View {
    let title: String
    var description: String?
    @ViewBuilder let content: Content
    var body: some View {
        HStack(spacing: 16) {
            VStack(alignment: .leading, spacing: 3) {
                Text(title).font(.system(size: 14, weight: .medium)).foregroundStyle(StudioStyle.ink)
                if let description {
                    Text(description).font(.system(size: 12.5)).foregroundStyle(StudioStyle.ink3).fixedSize(horizontal: false, vertical: true)
                }
            }
            Spacer(minLength: 20)
            content.fixedSize()
        }
        .padding(.horizontal, 18).padding(.vertical, 13)
        .frame(minHeight: 52)
    }
}

/// Small status label, e.g. Connected or Not set up.
struct SettingsStatus: View {
    let text: String
    let ok: Bool
    var body: some View {
        Label(text, systemImage: ok ? "checkmark.circle" : "circle.dashed")
            .font(.system(size: 12.5, weight: .medium))
            .foregroundStyle(ok ? StudioStyle.ink : StudioStyle.ink3)
    }
}

/// Icon tile used for connections, destinations and the cloud provider.
struct SettingsIconTile: View {
    let name: String
    var body: some View {
        PlatformIcon(name: name, size: 17)
            .foregroundStyle(StudioStyle.ink)
            .frame(width: 36, height: 36)
            .background(StudioStyle.hover, in: .rect(cornerRadius: 9))
    }
}
