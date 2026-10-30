import SwiftUI

/// A content card in the export sheet: what to export.
struct ExportChoice: View {
    let title: String
    let subtitle: String
    let symbol: String
    let selected: Bool
    let action: () -> Void
    var body: some View {
        Button(action: action) {
            VStack(alignment: .leading, spacing: 10) {
                Image(systemName: symbol).font(.system(size: 15, weight: .medium))
                    .foregroundStyle(selected ? StudioStyle.ink : StudioStyle.ink2)
                VStack(alignment: .leading, spacing: 3) {
                    Text(title).font(.system(size: 14, weight: .semibold)).foregroundStyle(StudioStyle.ink)
                    Text(subtitle).font(.caption).foregroundStyle(StudioStyle.ink3).lineLimit(2).fixedSize(horizontal: false, vertical: true)
                }
            }
            .padding(14).frame(maxWidth: .infinity, minHeight: 92, alignment: .topLeading)
            .background(selected ? StudioStyle.surface : .clear, in: .rect(cornerRadius: 12))
            .overlay { RoundedRectangle(cornerRadius: 12).strokeBorder(selected ? StudioStyle.ink : StudioStyle.line, lineWidth: selected ? 1.5 : 1) }
            .contentShape(.rect(cornerRadius: 12))
        }.buttonStyle(.plain).accessibilityAddTraits(selected ? .isSelected : [])
    }
}

/// A row in the export sheet's destination list: where it goes.
struct ExportDestinationRow: View {
    let title: String
    let subtitle: String
    let platform: String
    let selected: Bool
    var available = true
    let action: () -> Void
    var body: some View {
        Button(action: action) {
            HStack(spacing: 12) {
                PlatformIcon(name: platform, size: 18).frame(width: 22)
                VStack(alignment: .leading, spacing: 2) {
                    Text(title).font(.system(size: 13.5, weight: .semibold)).foregroundStyle(StudioStyle.ink)
                    Text(subtitle).font(.caption).foregroundStyle(StudioStyle.ink3).lineLimit(1)
                }
                Spacer(minLength: 8)
                Circle().strokeBorder(selected ? StudioStyle.ink : StudioStyle.ink3, lineWidth: selected ? 5 : 1.5).frame(width: 16, height: 16)
            }
            .padding(.horizontal, 16).padding(.vertical, 11)
            .opacity(available || selected ? 1 : 0.55)
            .contentShape(Rectangle())
        }.buttonStyle(.plain).accessibilityAddTraits(selected ? .isSelected : [])
    }
}
