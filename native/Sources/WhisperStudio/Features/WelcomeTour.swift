import SwiftUI

/// Welcome step 2: three real screens of the app with one line each.
struct WelcomeTour: View {
    private let panels = [
        ("Listen", "Click any line to play it.", "tour-transcript"),
        ("Record", "See the transcript as you record.", "tour-live"),
        ("Find", "Search every recording.", "tour-library"),
    ]

    var body: some View {
        HStack(alignment: .top, spacing: 20) {
            ForEach(panels, id: \.0) { title, line, image in
                VStack(alignment: .leading, spacing: 14) {
                    Group {
                        if let picture = Self.image(image) {
                            Image(nsImage: picture).resizable().aspectRatio(contentMode: .fill)
                        } else {
                            StudioStyle.surface
                        }
                    }
                    .frame(height: 300).frame(maxWidth: .infinity)
                    .clipShape(UnevenRoundedRectangle(topLeadingRadius: 16, topTrailingRadius: 16))
                    .overlay { UnevenRoundedRectangle(topLeadingRadius: 16, topTrailingRadius: 16).strokeBorder(StudioStyle.line) }
                    .accessibilityHidden(true)
                    VStack(alignment: .leading, spacing: 4) {
                        Text(title).font(.system(size: 18, weight: .semibold)).foregroundStyle(StudioStyle.ink)
                        Text(line).font(.system(size: 14)).foregroundStyle(StudioStyle.ink2)
                    }
                }.frame(maxWidth: .infinity)
            }
        }
    }

    private static func image(_ name: String) -> NSImage? {
        if let url = Bundle.main.url(forResource: name, withExtension: "png", subdirectory: "Welcome") { return NSImage(contentsOf: url) }
        #if DEBUG
        let url = URL(filePath: #filePath).deletingLastPathComponent().deletingLastPathComponent()
            .appending(path: "Resources/Welcome/\(name).png")
        return NSImage(contentsOf: url)
        #else
        return nil
        #endif
    }
}
