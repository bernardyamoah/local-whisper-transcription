import AppKit
import SwiftUI

enum StudioStyle {
    /// System tint for toggles, sliders and progress. Mid-grey in dark mode keeps a white switch knob visible.
    static let accent = adaptive(light: 0x1C1C1E, dark: 0x98989D)
    static let sage = Color(red: 0.48, green: 0.58, blue: 0.65)
    static let spacing = 20.0
    static let radius = 12.0

    // Neutral tokens from docs/design/whisper-studio-redesign.pen. Red is reserved for recording.
    static let paper = adaptive(light: 0xFFFFFF, dark: 0x141416)
    static let sidebar = adaptive(light: 0xF2F2F4, dark: 0x18181B)
    static let surface = adaptive(light: 0xF7F7F8, dark: 0x1B1B1E)
    static let hover = adaptive(light: 0xEBEBED, dark: 0x242428)
    static let line = adaptive(light: 0xE3E3E6, dark: 0x2A2A2E)
    static let ink = adaptive(light: 0x1C1C1E, dark: 0xECECEE)
    static let ink2 = adaptive(light: 0x636366, dark: 0xA1A1A6)
    static let ink3 = adaptive(light: 0x8E8E93, dark: 0x6C6C72)
    static let signalInk = adaptive(light: 0xFFFFFF, dark: 0x141416)
    static let record = adaptive(light: 0xE5372B, dark: 0xFF5245)
    static let recordSoft = adaptive(light: 0xFCE9E7, dark: 0x3A1C1A)
    static let find = Color(hex: 0xFFD60A)
    static let findInk = Color(hex: 0x1C1C1E)
    static let readingWidth = 680.0

    private static func adaptive(light: UInt32, dark: UInt32) -> Color {
        Color(nsColor: NSColor(name: nil) { appearance in
            NSColor(hex: appearance.bestMatch(from: [.darkAqua, .aqua]) == .darkAqua ? dark : light)
        })
    }
    static let spring = Animation.spring(response: 0.35, dampingFraction: 1)
    static func time(_ value: Double) -> String {
        let seconds = max(0, Int(value.isFinite ? value : 0))
        let pad = { (n: Int) in n < 10 ? "0\(n)" : "\(n)" }
        if seconds >= 3600 { return "\(seconds / 3600):\(pad(seconds % 3600 / 60)):\(pad(seconds % 60))" }
        return "\(pad(seconds / 60)):\(pad(seconds % 60))"
    }
}

extension NSColor {
    convenience init(hex: UInt32) {
        self.init(srgbRed: CGFloat((hex >> 16) & 0xFF) / 255, green: CGFloat((hex >> 8) & 0xFF) / 255, blue: CGFloat(hex & 0xFF) / 255, alpha: 1)
    }
}

extension Color {
    init(hex: UInt32) { self.init(nsColor: NSColor(hex: hex)) }
}
