import SwiftUI

struct StudioGlass: ViewModifier {
    var radius: CGFloat = 20
    var interactive = false

    /// Floating panels in the design are near-solid surfaces with a hairline and a soft shadow, so text keeps
    /// its contrast whatever sits behind them. `interactive` is kept for call-site compatibility.
    func body(content: Content) -> some View {
        content
            .background(StudioStyle.surface.opacity(0.97), in: .rect(cornerRadius: radius))
            .overlay { RoundedRectangle(cornerRadius: radius).strokeBorder(StudioStyle.line) }
            .shadow(color: .black.opacity(0.18), radius: 16, y: 10)
    }
}

struct StudioGlassGroup<Content: View>: View {
    var spacing: CGFloat = 12
    @ViewBuilder let content: Content

    var body: some View {
        GlassEffectContainer(spacing: spacing) { content }
    }
}

/// Flat capsule buttons from the redesign: ink primary, outlined secondary, red for destructive actions.
struct StudioCapsuleButtonStyle: ButtonStyle {
    let kind: StudioButtonKind
    var circle = false
    @Environment(\.isEnabled) private var enabled
    @Environment(\.controlSize) private var controlSize

    func makeBody(configuration: Configuration) -> some View {
        let height: CGFloat = controlSize == .small || controlSize == .mini ? 28 : controlSize == .large ? 40 : 32
        configuration.label
            .font(.system(size: controlSize == .small || controlSize == .mini ? 12.5 : 13, weight: .semibold))
            .labelStyle(StudioButtonLabelStyle(iconOnly: circle))
            .foregroundStyle(foreground)
            .padding(.horizontal, circle ? 0 : height * 0.44)
            .frame(width: circle ? height : nil, height: height)
            .background(background, in: .capsule)
            .overlay { Capsule().strokeBorder(kind == .secondary ? StudioStyle.line : .clear) }
            .contentShape(.capsule)
            .opacity(enabled ? (configuration.isPressed ? 0.75 : 1) : 0.4)
            .scaleEffect(configuration.isPressed ? 0.97 : 1)
            .animation(.easeOut(duration: 0.12), value: configuration.isPressed)
    }

    private var foreground: Color {
        switch kind {
        case .primary: StudioStyle.signalInk
        case .destructive: .white
        case .secondary, .ghost: StudioStyle.ink
        }
    }

    private var background: Color {
        switch kind {
        case .primary: StudioStyle.ink
        case .destructive: StudioStyle.record
        case .secondary, .ghost: .clear
        }
    }
}

private struct StudioButtonLabelStyle: LabelStyle {
    let iconOnly: Bool
    func makeBody(configuration: Configuration) -> some View {
        HStack(spacing: 6) {
            configuration.icon.imageScale(.small)
            if !iconOnly { configuration.title }
        }
    }
}

extension View {
    @ViewBuilder
    func studioButton(_ kind: StudioButtonKind = .secondary) -> some View {
        if kind == .ghost {
            buttonStyle(.plain).foregroundStyle(StudioStyle.ink)
        } else {
            buttonStyle(StudioCapsuleButtonStyle(kind: kind))
        }
    }

    /// Icon-only actions. Use with `.labelStyle(.iconOnly)`.
    @ViewBuilder
    func studioIconButton(_ kind: StudioButtonKind = .secondary) -> some View {
        if kind == .ghost {
            buttonStyle(.plain).foregroundStyle(StudioStyle.ink).frame(width: 30, height: 30).contentShape(Rectangle())
        } else {
            buttonStyle(StudioCapsuleButtonStyle(kind: kind, circle: true))
        }
    }

    /// Menu-style pickers do not inherit the app's button style consistently on macOS.
    func studioMenuControl() -> some View {
        buttonStyle(.bordered)
            .tint(StudioStyle.ink)
            .foregroundStyle(StudioStyle.ink)
    }

    func studioGlass(radius: CGFloat = 20, interactive: Bool = false) -> some View {
        modifier(StudioGlass(radius: radius, interactive: interactive))
    }
}
