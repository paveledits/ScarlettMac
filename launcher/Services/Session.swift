import Foundation

struct FrameSample: Equatable, Sendable {
    let date: Date
    let frame: Int
    let fps: Double
    let duration: Double
    let gpu: Double
    let errors: Int

    init?(_ line: Substring) {
        guard line.contains("metal frame summary "), let stamp = line.split(separator: " ", maxSplits: 1).first,
              let date = try? Date(String(stamp), strategy: .iso8601.year().month().day().time(includingFractionalSeconds: true).timeZone(separator: .omitted)) else { return nil }
        var values: [Substring: Substring] = [:]
        for field in line.split(separator: " ") {
            let item = field.split(separator: "=", maxSplits: 1)
            if item.count == 2 { values[item[0]] = item[1] }
        }
        guard let frame = Int(values["frame"] ?? ""), let fps = Double(values["fps"] ?? ""),
              let duration = Double(values["frame_ms"] ?? ""), let gpu = Double(values["gpu_ms"] ?? ""),
              frame >= 0, [fps, duration, gpu].allSatisfy({ $0.isFinite && $0 >= 0 }) else { return nil }
        self.date = date
        self.frame = frame
        self.fps = fps
        self.duration = duration
        self.gpu = gpu
        errors = Int(values["gpu_errors"] ?? "") ?? 0
    }
}

struct MemorySample: Equatable, Sendable {
    let elapsed: Double
    let free: Int
    let pressure: Int
    let footprint: Double

    init?(_ line: Substring) {
        let fields = line.split(separator: "\t")
        guard fields.count >= 5, let elapsed = Double(fields[0]), elapsed.isFinite, elapsed >= 0,
              let free = Int(fields[1]), let pressure = Int(fields[2]), let memory = Double(fields[4]),
              memory.isFinite, memory >= 0 else { return nil }
        self.elapsed = elapsed
        self.free = free
        self.pressure = pressure
        footprint = memory
    }
}

struct SessionData: Equatable, Sendable {
    var frames: [FrameSample] = []
    var memory: [MemorySample] = []
    var output: String?
    var overlay: String?
    var clock: Int?
    var upscaler: String?
    var scale: String?

    var reusableResolution: String? {
        guard let output, let clock, [30, 40, 60].contains(clock), upscaler != nil, scale != nil else { return nil }
        return ["1280x720": "720p", "1664x936": "936p", "1920x1080": "1080p"][output]
    }

    func applyDisplay(to options: inout PlayOptions) {
        guard let resolution = reusableResolution, let clock, let scale, let upscaler else { return }
        options.resolution = resolution
        options.clock = String(clock)
        options.scale = scale
        options.upscaler = upscaler
    }

    var isPreparation = false

    var meanFPS: Double? {
        guard let first = frames.first, let last = frames.last,
              first.date < last.date, first.frame <= last.frame else { return nil }
        return Double(last.frame - first.frame) / last.date.timeIntervalSince(first.date)
    }

    var span: TimeInterval? {
        guard let start = frames.first?.date, let end = frames.last?.date, start < end else { return nil }
        return end.timeIntervalSince(start)
    }

    var p95Interval: Double? {
        let sorted = frames.map(\.duration).sorted()
        guard !sorted.isEmpty else { return nil }
        return sorted[Int(ceil(Double(sorted.count) * 0.95)) - 1]
    }

    var peakMemory: Double? { memory.map(\.footprint).max() }

    var sampleCSV: String {
        var rows = ["series,seconds_from_series_end,frame,fps,frame_ms,gpu_ms,gpu_errors,footprint_gib,system_free_pct,pressure"]
        func seconds(_ value: Double) -> String {
            String(format: "%.6f", locale: Locale(identifier: "en_US_POSIX"), value)
        }
        if let end = frames.last?.date {
            for s in frames {
                rows.append("renderer,\(seconds(s.date.timeIntervalSince(end))),\(s.frame),\(s.fps),\(s.duration),\(s.gpu),\(s.errors),,,")
            }
        }
        if let end = memory.last?.elapsed {
            for s in memory {
                rows.append("memory,\(seconds(s.elapsed - end)),,,,,,\(s.footprint),\(s.free),\(s.pressure)")
            }
        }
        return rows.joined(separator: "\r\n") + "\r\n"
    }

    var report: String {
        var lines = ["ScarlettMac | Session summary"]
        if isPreparation { lines.append("Shader preparation") }
        if let output { lines.append("Output \(output)") }
        if let clock { lines.append("Frame clock \(clock) Hz") }
        if let scale { lines.append("Render preset \(scale.capitalized)") }
        if let upscaler { lines.append("MetalFX \(upscaler)") }
        if let overlay { lines.append("Overlay \(overlay)") }
        if let last = frames.last {
            lines.append("Last \(frames.count) renderer samples ending at frame \(last.frame)")
            if let mean = meanFPS { lines.append(String(format: "Window average %.2f FPS", mean)) }
            lines.append(String(format: "Last sample %.2f FPS, %.2f ms per frame, %.2f ms GPU", last.fps, last.duration, last.gpu))
            if let span { lines.append(String(format: "Sample span %.1f seconds", span)) }
            if let p95 = p95Interval { lines.append(String(format: "P95 of interval averages %.2f ms", p95)) }
            lines.append("GPU errors reported \(last.errors)")
        } else { lines.append("No frame summaries captured") }
        if let peak = peakMemory { lines.append(String(format: "Peak sampled footprint %.2f GiB", peak)) }
        if let last = memory.last {
            lines.append(String(format: "Elapsed %.1f seconds, last footprint %.2f GiB, %d%% free memory", last.elapsed, last.footprint, last.free))
        }
        return lines.joined(separator: "\n")
    }
}

private struct LogTail {
    var offset: UInt64 = 0
    var remainder = Data()

    mutating func read(_ url: URL, limit: UInt64) -> [Substring] {
        guard let file = try? FileHandle(forReadingFrom: url) else { return [] }
        defer { try? file.close() }
        guard let size = try? file.seekToEnd() else { return [] }
        if size < offset { offset = 0; remainder.removeAll() }
        guard size > offset else { return [] }
        let truncated = size - offset > limit
        if truncated { offset = size - limit; remainder.removeAll() }
        do {
            try file.seek(toOffset: offset)
            guard let data = try file.read(upToCount: Int(size - offset)) else { return [] }
            offset += UInt64(data.count)
            remainder.append(data)
            guard let end = remainder.lastIndex(of: 10) else {
                if remainder.count > 65536 { remainder.removeAll() }
                return []
            }
            let text = String(decoding: remainder[...end], as: UTF8.self)
            remainder.removeSubrange(...end)
            return Array(text.split(whereSeparator: \.isNewline).dropFirst(truncated ? 1 : 0))
        } catch { return [] }
    }
}

actor SessionReader {
    private var folder: URL?
    private var log = LogTail()
    private var host = LogTail()
    private var data = SessionData()

    func cacheSummary(in path: URL) -> String {
        let files = FileManager.default
        guard files.fileExists(atPath: path.path) else { return "Cache folder unavailable" }
        let folder = path.appendingPathComponent("metal")
        guard files.fileExists(atPath: folder.path) else { return "No archives yet" }
        let keys: Set<URLResourceKey> = [.isDirectoryKey, .isRegularFileKey, .isSymbolicLinkKey, .fileSizeKey]
        var total: Int64 = 0
        var count = 0
        do {
            for group in try files.contentsOfDirectory(at: folder, includingPropertiesForKeys: Array(keys))
                where group.lastPathComponent.hasPrefix("metal-cache-") {
                let info = try group.resourceValues(forKeys: keys)
                guard info.isDirectory == true, info.isSymbolicLink != true else { continue }
                for file in try files.contentsOfDirectory(at: group, includingPropertiesForKeys: Array(keys))
                    where file.pathExtension == "metallib" {
                    let stats = try file.resourceValues(forKeys: keys)
                    guard stats.isRegularFile == true, stats.isSymbolicLink != true, let size = stats.fileSize, size > 0 else { continue }
                    count += 1
                    total += Int64(size)
                }
            }
        } catch { return "Cache unavailable" }
        guard count > 0 else { return "No archives yet" }
        let size = ByteCountFormatter.string(fromByteCount: total, countStyle: .file)
        return "\(count) \(count == 1 ? "archive" : "archives") · \(size)"
    }

    func sessions(in parent: URL) -> [URL] {
        let items = (try? FileManager.default.contentsOfDirectory(at: parent, includingPropertiesForKeys: nil)) ?? []
        return items.filter { $0.lastPathComponent.hasPrefix("direct-metal-") }
            .sorted { $0.lastPathComponent > $1.lastPathComponent }
            .prefix(60).filter { url in
                guard let attributes = try? url.resourceValues(forKeys: [.isDirectoryKey, .isSymbolicLinkKey]),
                      attributes.isDirectory == true, attributes.isSymbolicLink != true else { return false }
                return FileManager.default.fileExists(atPath: url.appendingPathComponent("game.log").path)
            }
    }

    func read(_ dir: URL) -> SessionData {
        if folder != dir {
            log = LogTail()
            host = LogTail()
            data = SessionData()
            folder = dir
        }
        if data.output == nil {
            if let text = try? String(contentsOf: dir.appendingPathComponent("settings.txt"), encoding: .utf8) {
                for line in text.split(whereSeparator: \.isNewline) {
                    let pair = line.split(separator: "=", maxSplits: 1)
                    guard pair.count == 2 else { continue }
                    let value = String(pair[1])
                    switch pair[0] {
                    case "WINMAC_OUTPUT" where value.range(of: "^[0-9]{2,5}x[0-9]{2,5}$", options: .regularExpression) != nil:
                        data.output = value
                    case "WINMAC_FIDELITYFX_METALFX" where ["spatial", "temporal"].contains(value): data.upscaler = value
                    case "WINMAC_UPSCALER_MODE" where ["balanced", "quality"].contains(value): data.scale = value
                    case "SCARLETT_HUD" where ["graph", "compact", "off", "original"].contains(value): data.overlay = value
                    case "WINMAC_FRAME_HZ": data.clock = Int(value)
                    case "WINMAC_PREBUILD": data.isPreparation = value == "1"
                    default: break
                    }
                }
            }
        }
        let newFrames = log.read(dir.appendingPathComponent("game.log"), limit: 3 * 1048576)
        for line in newFrames {
            if let frame = FrameSample(line) {
                if let prev = data.frames.last, frame.date <= prev.date || frame.frame < prev.frame { data.frames.removeAll() }
                data.frames.append(frame)
            }
        }
        data.frames = Array(data.frames.suffix(60))
        let newMemory = host.read(dir.appendingPathComponent("memory.tsv"), limit: 65536)
        data.memory += newMemory.compactMap(MemorySample.init)
        data.memory = Array(data.memory.suffix(300))
        return data
    }
}

struct TimingRange: Equatable {
    let peak: Double
    let typical: Double
    let clipped: Int

    var peakLabel: String {
        peak >= 1000 ? String(format: "%.2f s", peak / 1000) : String(format: "%.0f ms", peak)
    }

    init(_ values: [Double]) {
        let ordered = values.filter { $0.isFinite && $0 >= 0 }.sorted()
        let maxValue = ordered.last ?? 0
        peak = maxValue
        let p90 = ordered.isEmpty ? 0 : ordered[max(0, Int(ceil(Double(ordered.count) * 0.9)) - 1)]
        let ceiling = max(50, (p90 * 1.35 / 10).rounded(.up) * 10)
        typical = ordered.count >= 10 && maxValue > ceiling * 1.8 ? ceiling : max(40, maxValue)
        let limit = typical
        clipped = ordered.filter { $0 > limit }.count
    }
}

struct CapacitySnapshot: Decodable, Equatable {
    let free: Int
    let pressure: Int
    let disk: Double
    let minFree: Int
    let minDisk: Double

    var diskShortfall: Double { ceil(max(0, minDisk - disk) * 10 - 1e-8) / 10 }

    var pressureName: String {
        switch pressure {
        case 1: "Normal"
        case 2: "Warning"
        case 4: "Critical"
        default: "Unknown"
        }
    }

    static func decode(_ text: String) -> Self? {
        guard let value = try? JSONDecoder().decode(Self.self, from: Data(text.utf8)),
              (0...100).contains(value.free), (1...100).contains(value.minFree),
              value.disk >= 0, value.minDisk > 0 else { return nil }
        return value
    }
}
