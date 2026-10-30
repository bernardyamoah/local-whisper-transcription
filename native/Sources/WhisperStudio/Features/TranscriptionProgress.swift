import SwiftUI

struct TranscriptionProgress: View {
    let job: JobDetail
    @Environment(StudioStore.self) private var store
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    private let stages = ["queued", "preparing", "transcribing", "saving"]
    private var current: Int { stages.firstIndex(of: job.state) ?? stages.count - 2 }
    private var failed: Bool { !job.active }

    var body: some View {
        VStack(spacing: 22) {
            Spacer()
            if job.active {
                Text(job.title).font(.callout).foregroundStyle(StudioStyle.ink2).lineLimit(1)
                Text(job.progress / 100, format: .percent.precision(.fractionLength(0)))
                    .font(.system(size: 64, weight: .light)).tracking(-2).monospacedDigit().foregroundStyle(StudioStyle.ink)
                    .contentTransition(.numericText()).animation(reduceMotion ? nil : .smooth, value: job.progress)
                ProgressView(value: job.progress, total: 100).progressViewStyle(.linear).tint(StudioStyle.ink).frame(width: 340)
                    .animation(reduceMotion ? nil : .smooth(duration: 0.4), value: job.progress)
                stageRow
                if let start = job.started {
                    HStack(spacing: 4) {
                        Text(Date(timeIntervalSince1970: start), style: .timer).monospacedDigit()
                        Text("elapsed, \(job.provider == "local" ? "on this Mac" : "with Deepgram")")
                    }.font(.caption).foregroundStyle(StudioStyle.ink3)
                }
                Button("Cancel") { Task { await store.perform("jobs/\(job.id)/cancel") } }.studioButton()
            } else {
                Image(systemName: "exclamationmark.circle").font(.system(size: 22, weight: .medium)).foregroundStyle(StudioStyle.record)
                    .frame(width: 52, height: 52).background(StudioStyle.record.opacity(0.14), in: .circle)
                Text(job.state.capitalized).font(.system(size: 22, weight: .semibold)).foregroundStyle(StudioStyle.ink)
                if let error = job.error {
                    Text(error).font(.callout).foregroundStyle(StudioStyle.ink2).multilineTextAlignment(.center).frame(maxWidth: 450)
                }
                Button("Retry", systemImage: "arrow.clockwise") { Task { await store.perform("jobs/\(job.id)/retry") } }.studioButton(.primary)
            }
            Spacer()
        }.frame(maxWidth: .infinity)
    }

    private var stageRow: some View {
        HStack(spacing: 8) {
            ForEach(Array(stages.enumerated()), id: \.offset) { index, stage in
                let done = job.active ? index < current : false
                let on = index == current
                HStack(spacing: 6) {
                    if done { Image(systemName: "checkmark").font(.system(size: 10, weight: .bold)).foregroundStyle(StudioStyle.ink2) }
                    else if on && failed { Image(systemName: "exclamationmark.circle").font(.system(size: 11)).foregroundStyle(StudioStyle.record) }
                    else { Circle().fill(on ? StudioStyle.ink : StudioStyle.line).frame(width: 6, height: 6) }
                    Text(stage.capitalized).font(.system(size: 12.5, weight: on ? .semibold : .regular))
                        .foregroundStyle(on ? StudioStyle.ink : StudioStyle.ink3)
                }
                if index < stages.count - 1 { Rectangle().fill(StudioStyle.line).frame(width: 20, height: 1) }
            }
        }.accessibilityElement(children: .combine)
    }
}
