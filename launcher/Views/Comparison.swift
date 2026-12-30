import SwiftUI

struct SessionComparison: View {
    let current: URL
    let sample: SessionData
    let history: [URL]
    @Environment(\.dismiss) private var dismiss
    @State private var selection: URL?
    @State private var comparison: SessionData?
    @State private var reader = SessionReader()

    private var reference: URL? { selection ?? history.first }

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack(alignment: .firstTextBaseline) {
                Text("Compare sessions").font(.title.bold())
                Spacer()
                Button("Done") { dismiss() }.keyboardShortcut(.cancelAction).playerAction(primary: true)
            }
            HStack {
                Kicker(title: "Recorded on this Mac").frame(width: 170, alignment: .leading)
                Text(Sessions.title(current)).fontWeight(.semibold).foregroundStyle(Paint.coral)
                    .frame(maxWidth: .infinity)
                Picker("Compare with", selection: $selection) {
                    ForEach(history, id: \.self) { url in
                        Text(Sessions.title(url)).tag(Optional(url))
                    }
                }.labelsHidden().tint(Paint.coral).frame(maxWidth: .infinity)
            }
            if let other = comparison, !other.frames.isEmpty {
                Panel {
                    metrics("Window average", sample.meanFPS, other.meanFPS, "FPS")
                    Rule()
                    metrics("P95 interval", sample.p95Interval, other.p95Interval, "ms")
                    Rule()
                    metrics("Peak memory", sample.peakMemory, other.peakMemory, "GiB")
                    Rule()
                    row("Sample span", span(sample), span(other))
                    Rule()
                    row("Output", settings(sample), settings(other))
                    Rule()
                    row("Render preset", sample.scale?.capitalized ?? "N/A", other.scale?.capitalized ?? "N/A")
                    Rule()
                    row("GPU errors", errors(sample), errors(other))
                }
            } else {
                VStack(spacing: 10) {
                    if comparison == nil {
                        ProgressView()
                    } else {
                        Image(systemName: "chart.line.downtrend.xyaxis").font(.largeTitle).foregroundStyle(Paint.muted)
                        Text("No renderer samples").font(.headline)
                        Text("Choose a session with recorded frames.").foregroundStyle(Paint.muted)
                    }
                }.frame(maxWidth: .infinity, minHeight: 224)
            }
            Text("Each column uses its last 60 renderer summaries and 300 memory samples at most. P95 measures interval averages. Loading, menus and different scenes can change these values.")
                .font(.callout).lineSpacing(2).fixedSize(horizontal: false, vertical: true).foregroundStyle(Paint.muted)
        }
        .padding(24).frame(width: 750)
        .onAppear { selection = history.first }
        .task(id: reference) {
            guard let url = reference else { return }
            comparison = nil
            let data = await reader.read(url)
            if !Task.isCancelled { comparison = data }
        }
    }

    private func span(_ sample: SessionData) -> String {
        guard let span = sample.span else { return "N/A" }
        return String(format: "%.0f s · %d samples", span, sample.frames.count)
    }

    private func settings(_ sample: SessionData) -> String {
        let items = [sample.output?.replacingOccurrences(of: "x", with: " × "), sample.upscaler?.capitalized,
                     sample.clock.map { "\($0) Hz" }].compactMap { $0 }
        return items.isEmpty ? "N/A" : items.joined(separator: " · ")
    }

    private func errors(_ sample: SessionData) -> String {
        sample.frames.last.map { String($0.errors) } ?? "N/A"
    }

    private func row(_ title: String, _ a: String, _ b: String) -> some View {
        HStack {
            Text(title).foregroundStyle(Paint.muted).frame(width: 152, alignment: .leading)
            Text(a).frame(maxWidth: .infinity)
            Text(b).frame(maxWidth: .infinity)
        }.monospacedDigit().frame(minHeight: 36)
    }

    private func metrics(_ title: String, _ a: Double?, _ b: Double?, _ unit: String) -> some View {
        HStack {
            Text(title).fontWeight(.medium).frame(width: 152, alignment: .leading)
            bar(a, limit: max(a ?? 0, b ?? 0), unit: unit, color: Paint.coral)
            bar(b, limit: max(a ?? 0, b ?? 0), unit: unit, color: Paint.lilac)
        }.frame(minHeight: 56)
    }

    private func bar(_ value: Double?, limit: Double, unit: String, color: Color) -> some View {
        VStack(spacing: 7) {
            Text(value.map { String(format: "%.2f %@", $0, unit) } ?? "N/A")
                .monospacedDigit().font(.system(size: 17, weight: .semibold)).foregroundStyle(color)
            GeometryReader { geo in
                Capsule().fill(Paint.line)
                if let value, limit > 0 {
                    Capsule().fill(color).frame(width: geo.size.width * value / limit)
                }
            }.frame(height: 4).padding(.horizontal, 22)
        }.frame(maxWidth: .infinity)
    }
}
