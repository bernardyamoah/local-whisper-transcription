import SwiftUI

struct WelcomeChoice: View {
    let title: String
    let subtitle: String
    let detail: String
    let icon: String
    let selected: Bool
    let action: () -> Void
    var body: some View {
        Button(action: action) {
            VStack(alignment: .leading, spacing: 0) {
                HStack {
                    Image(systemName: icon).font(.system(size: 18, weight: .medium)).foregroundStyle(StudioStyle.ink)
                        .frame(width: 44, height: 44).background(StudioStyle.hover, in: .rect(cornerRadius: 12))
                    Spacer()
                    Circle().strokeBorder(selected ? StudioStyle.ink : StudioStyle.ink3, lineWidth: selected ? 6 : 1.5).frame(width: 20, height: 20)
                }
                Spacer(minLength: 28)
                Text(title).font(.system(size: 18, weight: .semibold)).foregroundStyle(StudioStyle.ink)
                Text(subtitle).font(.system(size: 13.5, weight: .medium)).foregroundStyle(StudioStyle.ink2).padding(.top, 6)
                Text(detail).font(.system(size: 13.5)).foregroundStyle(StudioStyle.ink3).padding(.top, 6)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .padding(26).frame(maxWidth: .infinity, minHeight: 220, alignment: .topLeading)
            .background(selected ? StudioStyle.surface : .clear, in: .rect(cornerRadius: 18))
            .overlay { RoundedRectangle(cornerRadius: 18).strokeBorder(selected ? StudioStyle.ink3 : StudioStyle.line, lineWidth: selected ? 1.5 : 1) }
            .contentShape(.rect(cornerRadius: 18))
        }.buttonStyle(.plain).accessibilityAddTraits(selected ? .isSelected : [])
    }
}
