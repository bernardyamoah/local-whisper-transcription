import SwiftUI

struct LibraryRow: View {
    let job: JobSummary
    var selected = false
    @State private var hover = false

    private var icon: String {
        let ext = (job.filename as NSString).pathExtension.lowercased()
        return ["mp4", "mov", "m4v", "webm", "mkv"].contains(ext) ? "film" : "waveform"
    }

    var body: some View {
        HStack(spacing: 14) {
            Image(systemName: icon).font(.system(size: 14, weight: .medium))
                .foregroundStyle(job.active ? StudioStyle.ink : StudioStyle.ink2)
                .frame(width: 32, height: 32)
                .background(StudioStyle.hover, in: .rect(cornerRadius: 8))
            VStack(alignment: .leading, spacing: 4) {
                Text(job.title).font(.system(size: 13.5, weight: .semibold)).foregroundStyle(StudioStyle.ink).lineLimit(1)
                if job.active {
                    HStack(spacing: 8) {
                        ProgressView(value: job.progress, total: 100).frame(width: 140).controlSize(.mini)
                        Text("\(job.state.capitalized), \(Int(job.progress))%").font(.caption).foregroundStyle(StudioStyle.ink2)
                    }
                } else if job.state != "completed" {
                    Text(job.state.capitalized).font(.caption).foregroundStyle(job.state == "failed" ? StudioStyle.record : StudioStyle.ink3)
                } else {
                    Text(job.filename).font(.caption).foregroundStyle(StudioStyle.ink3).lineLimit(1)
                }
            }
            Spacer(minLength: 12)
            Text(job.active ? "—" : StudioStyle.time(job.duration)).font(.system(.caption, design: .monospaced)).foregroundStyle(StudioStyle.ink2)
                .frame(width: 72, alignment: .trailing)
            Text(Date(timeIntervalSince1970: job.created).formatted(.relative(presentation: .named)))
                .font(.caption).foregroundStyle(StudioStyle.ink3).lineLimit(1).frame(width: 110, alignment: .trailing)
        }
        .padding(.horizontal, 12).frame(minHeight: 56).contentShape(.rect)
        .background(selected ? StudioStyle.hover : hover ? StudioStyle.surface : .clear, in: .rect(cornerRadius: 8))
        .onHover { hover = $0 }
    }
}
