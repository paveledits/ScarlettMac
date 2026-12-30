import SwiftUI
import Charts
import UniformTypeIdentifiers

private struct SampleExport: FileDocument {
    static let readableContentTypes = [UTType.commaSeparatedText]
    let data: Data

    init(_ sample: SessionData) { data = Data(sample.sampleCSV.utf8) }

    init(configuration: ReadConfiguration) throws {
        guard let content = configuration.file.regularFileContents else { throw CocoaError(.fileReadCorruptFile) }
        data = content
    }

    func fileWrapper(configuration: WriteConfiguration) throws -> FileWrapper {
        FileWrapper(regularFileWithContents: data)
    }
}

struct Sessions: View {
    @ObservedObject var app: Launcher
    @State private var metric = PlotMetric.timing
    @State private var comparing = false
    @State private var export: SampleExport?
    @State private var exporting = false
    @State private var showDisplay = false

    private var subtitle: String {
        if app.isLive { return app.status }
        if app.playing { return app.queued ? "Waiting for memory" : "Starting a new session" }
        if app.selectedRun == nil { return "Run the game to record a session on this Mac." }
        return "Saved on this Mac. Samples can include menus and loading screens."
    }

    static func title(_ url: URL) -> String {
        let name = url.lastPathComponent
        let date = DateFormatter()
        date.locale = Locale(identifier: "en_US_POSIX")
        date.dateFormat = "yyyyMMdd-HHmmss"
        let stamp = String(name.dropFirst("direct-metal-".count).prefix(15))
        guard let time = date.date(from: stamp) else { return name }
        return time.formatted(date: .abbreviated, time: .standard)
    }

    private var hasFrames: Bool { !app.session.frames.isEmpty }
    private var liveMetric: PlotMetric { !hasFrames ? .memory : metric }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 19) {
                ScreenHeader(title: app.isLive ? "Live session" : "Sessions", subtitle: subtitle) {
                    if !app.history.isEmpty, let first = app.history.first, app.selectedRun != nil {
                        Picker("Session", selection: Binding(get: { app.selectedRun ?? first }, set: {
                            app.selectedRun = $0
                            app.session = SessionData()
                        })) {
                            ForEach(app.history, id: \.self) { url in
                                Text(Self.title(url)).tag(url)
                            }
                        }.labelsHidden().tint(Paint.coral).frame(width: 223).disabled(app.playing)
                    }
                }
                if app.selectedRun == nil || app.session.isPreparation {
                    VStack(spacing: 17) {
                        Image(systemName: app.session.isPreparation ? "square.stack.3d.up" : "waveform.path.ecg")
                            .font(.system(size: 43, weight: .light)).foregroundStyle(Paint.coral)
                        Text(app.session.isPreparation ? "Shader preparation" : app.playing ? app.status : "No recorded sessions")
                            .font(.system(size: 22, weight: .semibold))
                        Text(app.playing ? app.detail : app.session.isPreparation ? "This run prepared shaders and has no gameplay frames." : "After launch you can inspect frame timing, FPS and the game’s memory use here.")
                            .foregroundStyle(Paint.muted).multilineTextAlignment(.center).frame(maxWidth: 430)
                        if app.session.isPreparation {
                            Button("Open log folder") { app.openLogs() }.playerAction()
                        }
                    }.frame(maxWidth: .infinity, minHeight: 310)
                } else {
                    stats
                    Panel {
                        HStack {
                            Kicker(title: liveMetric.title)
                            Spacer()
                            Picker("Chart", selection: Binding(get: { liveMetric }, set: { metric = $0 })) {
                                ForEach(PlotMetric.allCases, id: \.self) { option in
                                    Text(option.rawValue).tag(option)
                                }
                            }.labelsHidden().pickerStyle(.segmented).frame(width: 260).disabled(!hasFrames)
                        }.padding(.top, 10)
                        SessionChart(data: app.session, metric: liveMetric, live: app.isLive).id(liveMetric)
                            .padding(.top, 8).padding(.bottom, 10)
                    }
                    HStack(spacing: 11) {
                        Button { app.openLogs() } label: { Label("Open logs", systemImage: "folder") }
                            .playerAction()
                        Menu {
                            Button("Copy summary", systemImage: "doc.on.doc") { app.copySummary() }
                            Button("Save chart data…", systemImage: "tablecells") {
                                export = SampleExport(app.session)
                                exporting = true
                            }.disabled(!hasFrames && app.session.memory.isEmpty)
                        } label: { Label("Export", systemImage: "square.and.arrow.up") }
                        .menuStyle(.button).playerAction().fixedSize()
                        .help("Share a summary or CSV without local paths or raw logs")
                        if !app.playing && hasFrames && app.history.count > 1 {
                            Button { comparing = true } label: { Label("Compare", systemImage: "chart.bar.xaxis") }
                                .playerAction()
                        }
                        Spacer()
                        if let errors = app.session.frames.last?.errors, errors > 0 {
                            Text("\(errors) GPU errors").foregroundStyle(Paint.flame)
                        }
                        if !app.playing, hasFrames, let res = app.session.reusableResolution,
                           let mode = app.session.scale, let fx = app.session.upscaler, let clock = app.session.clock {
                            Button { showDisplay = true } label: {
                                Label("\(res) · \(mode.capitalized) · \(clock) Hz", systemImage: "display")
                            }.buttonStyle(.plain).foregroundStyle(Paint.coral)
                                .help("Review and reuse this display configuration")
                                .popover(isPresented: $showDisplay, arrowEdge: .bottom) {
                                    VStack(alignment: .leading, spacing: 12) {
                                        Text("Reuse display settings").font(.headline)
                                        Text("\(res) · \(mode.capitalized) · \(fx.capitalized) · \(clock) Hz")
                                        Text("Applies output size, render preset, MetalFX and frame clock. Other settings stay as they are.")
                                            .foregroundStyle(Paint.muted).fixedSize(horizontal: false, vertical: true)
                                        Button("Apply for next launch") {
                                            app.session.applyDisplay(to: &app.options)
                                            showDisplay = false
                                            app.notify("Display settings applied")
                                        }.playerAction(primary: true)
                                    }.padding(17).frame(width: 290)
                                }
                        } else {
                            if let size = app.session.output {
                                Text(size.replacingOccurrences(of: "x", with: " × ")).foregroundStyle(Paint.muted)
                            }
                            if let clock = app.session.clock { Text("\(clock) Hz").foregroundStyle(Paint.muted) }
                        }
                    }.font(.system(size: 12, weight: .medium))
                }
            }.pagePadding()
        }
        .fileExporter(isPresented: $exporting, document: export, contentType: .commaSeparatedText,
                      defaultFilename: "ScarlettMac Samples") { result in
            switch result {
            case .success: app.notify("Chart data saved")
            case .failure(let error): app.notify(error.localizedDescription)
            }
        }
        .sheet(isPresented: $comparing) {
            if let selected = app.selectedRun {
                SessionComparison(current: selected, sample: app.session, history: app.history.filter { $0 != selected })
            }
        }
        .task {
            if !app.playing { await app.loadSessions() }
        }
        .task(id: app.selectedRun) {
            guard app.selectedRun != nil else { return }
            repeat {
                await app.updateMetrics()
                guard app.isLive else { break }
                do { try await Task.sleep(for: .seconds(2)) } catch { break }
            } while !Task.isCancelled
        }
    }

    private var stats: some View {
        let last = app.session.frames.last
        return HStack(spacing: 13) {
            stat("FPS", last?.fps, "", Paint.flame)
            stat("Frame time", last?.duration, "ms", Paint.coral)
            stat("GPU time", last?.gpu, "ms", Paint.lilac)
            stat("Memory", app.session.memory.last?.footprint, "GiB", Paint.mint)
            stat("Window avg.", app.session.meanFPS, "FPS", .primary)
                .help("Frames divided by elapsed time across the last \(app.session.frames.count) renderer samples.")
        }
    }

    private func stat(_ heading: String, _ value: Double?, _ unit: String, _ color: Color) -> some View {
        VStack(alignment: .leading, spacing: 7) {
            Kicker(title: heading)
            HStack(alignment: .firstTextBaseline, spacing: 5) {
                Text(value.map { String(format: "%.1f", $0) } ?? "N/A")
                    .font(.system(size: 25, weight: .semibold, design: .rounded)).monospacedDigit()
                if value != nil { Text(unit).font(.system(size: 12, weight: .medium)) }
            }.foregroundStyle(color).lineLimit(1).minimumScaleFactor(0.7)
        }
        .padding(.vertical, 12).padding(.horizontal, 16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(.thinMaterial, in: RoundedRectangle(cornerRadius: 14))
    }
}

private enum PlotMetric: String, CaseIterable {
    case timing = "Timing", rate = "FPS", memory = "Memory"
    var title: String {
        switch self {
        case .timing: "Frame and GPU time"
        case .rate: "Frame rate"
        case .memory: "Game footprint"
        }
    }
    var color: Color { self == .timing ? Paint.coral : self == .memory ? Paint.mint : Paint.flame }
    var unit: String { self == .timing ? "ms" : self == .memory ? "GiB" : "FPS" }
}

private struct PlotSample: Identifiable {
    let id: Double
    let value: Double
    let gpu: Double?
}

private struct SessionChart: View {
    let data: SessionData
    let metric: PlotMetric
    let live: Bool
    @State private var cursor: Double?
    @State private var fullRange = false

    private var points: [PlotSample] {
        if metric == .memory {
            guard let last = data.memory.last else { return [] }
            return data.memory.map { PlotSample(id: $0.elapsed - last.elapsed, value: $0.footprint, gpu: nil) }
        }
        guard let last = data.frames.last else { return [] }
        return data.frames.map {
            PlotSample(id: $0.date.timeIntervalSince(last.date),
                       value: metric == .timing ? $0.duration : $0.fps, gpu: metric == .timing ? $0.gpu : nil)
        }
    }

    var body: some View {
        let series = points
        let selected = cursor.flatMap { x in series.min { abs($0.id - x) < abs($1.id - x) } }
        let target = metric == .timing ? 1000 / 30.0 : 30.0
        let range = TimingRange(series.map { max($0.value, $0.gpu ?? 0) })
        let limited = !fullRange && metric == .timing && range.clipped > 0
        let high = limited ? range.typical : max(metric == .memory ? 1 : target, range.peak)
        VStack(spacing: 7) {
            if series.count < 2 {
                Text(live ? "Waiting for two samples" : series.isEmpty ? "No samples recorded for this chart" : "One sample recorded. Two are needed for a chart.")
                    .foregroundStyle(Paint.muted).frame(maxWidth: .infinity, minHeight: 170)
            } else {
                Chart {
                    ForEach(series) { point in
                        LineMark(x: .value("Time", point.id), y: .value(metric.unit, min(point.value, high)), series: .value("Metric", metric.rawValue))
                            .foregroundStyle(metric.color).lineStyle(StrokeStyle(lineWidth: 2, lineJoin: .round))
                        if limited && max(point.value, point.gpu ?? 0) > high {
                            PointMark(x: .value("Time", point.id), y: .value("Peak", high))
                                .symbol(.triangle).symbolSize(42).foregroundStyle(Paint.flame)
                        }
                        if let gpu = point.gpu {
                            LineMark(x: .value("Time", point.id), y: .value("GPU ms", min(gpu, high)), series: .value("Metric", "GPU"))
                                .foregroundStyle(Paint.lilac).lineStyle(StrokeStyle(lineWidth: 1.8, lineJoin: .round))
                        }
                    }
                    if metric != .memory {
                        RuleMark(y: .value("30 FPS", target)).foregroundStyle(.primary.opacity(0.33))
                            .lineStyle(StrokeStyle(lineWidth: 1, dash: [4, 5]))
                    }
                    if let point = selected {
                        RuleMark(x: .value("Selection", point.id)).foregroundStyle(.primary.opacity(0.5))
                        PointMark(x: .value("Time", point.id), y: .value(metric.unit, min(point.value, high))).foregroundStyle(metric.color)
                    }
                }
                .chartXScale(domain: min(-1.0, series.first?.id ?? -1.0)...0.0)
                .chartYScale(domain: 0...high * 1.12)
                .chartXAxis {
                    AxisMarks(values: .automatic(desiredCount: 6)) { value in
                        AxisGridLine().foregroundStyle(Paint.line)
                        if let seconds = value.as(Double.self) {
                            AxisValueLabel(anchor: seconds == 0 ? .topTrailing : value.index == 0 ? .topLeading : .top) {
                                Text(seconds == 0 ? "Latest" : "\(Int(seconds)) s")
                            }
                        }
                    }
                }
                .chartYAxis {
                    AxisMarks(position: .leading, values: .automatic(desiredCount: 4)) { _ in
                        AxisGridLine().foregroundStyle(Paint.line)
                        AxisValueLabel(anchor: .trailing)
                    }
                }
                .chartOverlay { proxy in
                    GeometryReader { geo in
                        Rectangle().fill(.clear).contentShape(Rectangle()).onContinuousHover { phase in
                            if case .active(let point) = phase, let frame = proxy.plotFrame,
                               geo[frame].contains(point) {
                                cursor = proxy.value(atX: point.x - geo[frame].minX)
                            } else { cursor = nil }
                        }
                    }
                }
                .frame(height: 173).padding(.vertical, 3)
            }
            HStack(spacing: 14) {
                legend(metric == .timing ? "Frame (ms)" : metric.unit, color: metric.color)
                if metric == .timing { legend("GPU (ms)", color: Paint.lilac) }
                if metric != .memory { Text("Dashed line at 30 FPS").foregroundStyle(Paint.muted) }
                Spacer()
                if metric == .timing && range.clipped > 0 {
                    Button { fullRange.toggle() } label: {
                        Text(limited ? "Peak \(range.peakLabel)  ·  Show full scale" : "Show typical range")
                    }
                    .buttonStyle(.plain).foregroundStyle(Paint.flame)
                    .help("Triangles mark intervals above \(Int(range.typical)) ms. Hover to see the actual value.")
                }
                if let p = selected {
                    Text(String(format: "%.1f s   %.1f %@", p.id, p.value, metric.unit) + (p.gpu.map { String(format: "   %.1f ms GPU", $0) } ?? ""))
                        .monospacedDigit()
                } else if range.clipped == 0 || metric != .timing {
                    Text("\(series.count) \(metric == .memory ? "memory samples" : "renderer intervals")")
                        .foregroundStyle(Paint.muted)
                }
            }.font(.system(size: 12, weight: .medium))
        }
    }

    private func legend(_ label: String, color: Color) -> some View {
        HStack(spacing: 6) {
            Circle().fill(color).frame(width: 7, height: 7)
            Text(label).foregroundStyle(color)
        }
    }
}
