import SwiftUI

struct PlaybackBar: View {
    @Bindable var controller: PlaybackController
    let video: Bool
    @Binding var showVideo: Bool
    @State private var scrub = 0.0
    @State private var scrubbing = false
    var body: some View {
        VStack(spacing: 6) {
            if let error = controller.error { Text(error).font(.caption).foregroundStyle(StudioStyle.record) }
            HStack(spacing: 12) {
                Button(controller.playing ? "Pause" : "Play", systemImage: controller.playing ? "pause.fill" : "play.fill", action: controller.toggle)
                    .labelStyle(.iconOnly).buttonStyle(.plain).font(.system(size: 14, weight: .semibold))
                    .foregroundStyle(StudioStyle.paper).frame(width: 36, height: 36).background(StudioStyle.ink, in: .circle)
                Button("Back 10 seconds", systemImage: "gobackward.10") { controller.seek(controller.time - 10) }.labelStyle(.iconOnly).buttonStyle(.plain)
                Button("Forward 10 seconds", systemImage: "goforward.10") { controller.seek(controller.time + 10) }.labelStyle(.iconOnly).buttonStyle(.plain)
                Text(StudioStyle.time(scrubbing ? scrub : controller.time)).font(.system(.caption, design: .monospaced)).frame(width: 44)
                Slider(value: $scrub, in: 0...max(controller.duration, 1)) { editing in
                    scrubbing = editing
                    if !editing { controller.seek(scrub) }
                }.controlSize(.small).tint(StudioStyle.ink).accessibilityLabel("Playback position")
                    .onChange(of: controller.time) { if !scrubbing { scrub = controller.time } }
                Text(StudioStyle.time(controller.duration)).font(.system(.caption, design: .monospaced)).foregroundStyle(StudioStyle.ink3)
                Picker("Playback speed", selection: $controller.speed) {
                    ForEach([Float(0.75), 1, 1.25, 1.5, 2], id: \.self) { value in Text("\(value.formatted())×").tag(value) }
                }.labelsHidden().pickerStyle(.menu).fixedSize().onChange(of: controller.speed) { controller.setSpeed() }
                if video {
                    Button(showVideo ? "Hide video" : "Show video", systemImage: "video") { showVideo.toggle() }
                        .labelStyle(.iconOnly).buttonStyle(.plain).foregroundStyle(showVideo ? StudioStyle.ink : StudioStyle.ink2)
                }
            }
            .foregroundStyle(StudioStyle.ink2)
            .padding(.leading, 10).padding(.trailing, 16).frame(height: 56)
            .studioGlass(radius: 28)
        }
    }
}
