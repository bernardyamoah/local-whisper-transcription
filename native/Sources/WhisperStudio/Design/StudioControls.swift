import SwiftUI

/// Segmented control from the design: a hover-filled track whose selected segment is a raised paper tile.
struct StudioSegmented<Value: Hashable>: View {
    let title: String
    @Binding var selection: Value
    let options: [(Value, String)]
    var fill = false
    @Environment(\.isEnabled) private var enabled

    var body: some View {
        HStack(spacing: 0) {
            ForEach(options, id: \.0) { value, label in
                let selected = value == selection
                Button { selection = value } label: {
                    Text(label).font(.system(size: 12.5, weight: selected ? .semibold : .medium))
                        .foregroundStyle(selected ? StudioStyle.ink : StudioStyle.ink2)
                        .padding(.horizontal, 12)
                        .frame(maxWidth: fill ? .infinity : nil, maxHeight: .infinity)
                        .background(selected ? StudioStyle.paper : .clear, in: .rect(cornerRadius: 6))
                        .overlay { RoundedRectangle(cornerRadius: 6).strokeBorder(selected ? StudioStyle.line : .clear) }
                        .contentShape(.rect(cornerRadius: 6))
                }.buttonStyle(.plain).accessibilityAddTraits(selected ? .isSelected : [])
            }
        }
        .padding(2).frame(height: 30)
        .background(StudioStyle.hover, in: .rect(cornerRadius: 8))
        .opacity(enabled ? 1 : 0.5)
        .accessibilityElement(children: .contain).accessibilityLabel(title)
    }
}

/// The design's switch: an ink track with a paper knob when on, a hairline hover track when off.
struct StudioSwitchStyle: ToggleStyle {
    @Environment(\.isEnabled) private var enabled

    func makeBody(configuration: Configuration) -> some View {
        // Every switch sits in a row that already shows its title, so the label is used for accessibility only.
        Button { configuration.isOn.toggle() } label: {
            HStack(spacing: 10) {
                ZStack(alignment: configuration.isOn ? .trailing : .leading) {
                    Capsule().fill(configuration.isOn ? StudioStyle.ink : StudioStyle.hover)
                        .overlay { Capsule().strokeBorder(configuration.isOn ? .clear : StudioStyle.line) }
                    Circle().fill(configuration.isOn ? StudioStyle.signalInk : StudioStyle.ink2).frame(width: 16, height: 16).padding(3)
                }
                .frame(width: 38, height: 22)
                .animation(.easeOut(duration: 0.15), value: configuration.isOn)
            }.contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .opacity(enabled ? 1 : 0.5)
        .accessibilityLabel { _ in configuration.label }
        .accessibilityValue(configuration.isOn ? "On" : "Off")
    }
}
