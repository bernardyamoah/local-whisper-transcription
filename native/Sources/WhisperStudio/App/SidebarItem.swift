import SwiftUI

struct SidebarItem: View {
    let title: String
    let icon: String
    let selected: Bool
    var badge = false
    var count: Int?
    let action: () -> Void
    @State private var hovering = false

    var body: some View {
        Button(action: action) {
            HStack(spacing: 10) {
                Image(systemName: icon).font(.system(size: 14, weight: .medium)).frame(width: 18)
                Text(title).font(.system(size: 13, weight: selected ? .semibold : .medium)).lineLimit(1)
                Spacer(minLength: 0)
                if badge {
                    Image(systemName: "arrow.down.circle.fill").foregroundStyle(StudioStyle.ink)
                        .accessibilityLabel("Update available")
                } else if let count {
                    Text("\(count)").font(.system(size: 11, design: .monospaced)).foregroundStyle(StudioStyle.ink3)
                }
            }
            .foregroundStyle(selected ? StudioStyle.ink : StudioStyle.ink2)
            .padding(.horizontal, 10).frame(height: 30)
            .background(selected ? StudioStyle.hover : hovering ? StudioStyle.hover.opacity(0.5) : .clear, in: .rect(cornerRadius: 6))
            .contentShape(.rect(cornerRadius: 6))
        }
        .buttonStyle(.plain)
        .onHover { hovering = $0 }
        .accessibilityAddTraits(selected ? .isSelected : [])
    }
}
