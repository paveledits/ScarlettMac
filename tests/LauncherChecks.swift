import Foundation
import Darwin

@main
struct LauncherChecks {
    static func testBackups(in home: URL) async throws {
        let fm = FileManager.default
        let live = home.appendingPathComponent("Library/Application Support/ScarlettMac/Saves/10000002000000300000000a")
        let nested = live.appendingPathComponent("nested")
        let data = nested.appendingPathComponent("slot")
        try fm.createDirectory(at: nested, withIntermediateDirectories: true)
        let store = try SaveArchive(live: live, home: home)
        do { _ = try SaveArchive(live: nested, home: home); preconditionFailure() } catch SaveIssue.unsafe {}
        do { try await store.save(); preconditionFailure() } catch SaveIssue.empty {}
        try Data([1, 2, 3]).write(to: data)
        let lock = home.appendingPathComponent("Library/Caches/ScarlettMac/direct-metal.lock")
        let fd = open(lock.path, O_RDWR)
        precondition(fd >= 0 && flock(fd, LOCK_EX | LOCK_NB) == 0)
        do { try await store.save(); preconditionFailure() } catch SaveIssue.busy {}
        close(fd)
        let link = live.appendingPathComponent("invalid")
        try fm.createSymbolicLink(at: link, withDestinationURL: data)
        do { try await store.save(); preconditionFailure() } catch SaveIssue.unsafe {}
        try fm.removeItem(at: link)
        let a = try await store.save()
        let list = try await store.list()
        precondition(list == [a] && !a.beforeRestore && a.bytes == 3)
        do { try await store.save(restoring: a); preconditionFailure() } catch SaveIssue.identical {}
        try Data([4, 5]).write(to: data)
        let b = try await store.save(restoring: a)
        let restored = try Data(contentsOf: data)
        precondition(restored == Data([1, 2, 3]) && b.beforeRestore && b.bytes == 2)
        let oldData = try await store.reveal(b).appendingPathComponent("nested/slot")
        let old = try Data(contentsOf: oldData)
        precondition(old == Data([4, 5]))
        try Data([8, 9]).write(to: oldData)
        do { try await store.save(restoring: b); preconditionFailure() } catch SaveIssue.changed {}
        let after = try Data(contentsOf: data)
        let history = try await store.list()
        precondition(restored == after && history.count == 2)
        try fm.removeItem(at: oldData)
        try fm.createSymbolicLink(at: oldData, withDestinationURL: data)
        do { try await store.save(restoring: b); preconditionFailure() } catch SaveIssue.unsafe {}
        try fm.removeItem(at: live)
        let recovered = try await store.save(restoring: a)
        let recovery = try Data(contentsOf: data)
        precondition(recovered == a && recovery == Data([1, 2, 3]))
        try fm.removeItem(at: nested)
        try await store.save(restoring: a)
        let fromEmpty = try Data(contentsOf: data)
        precondition(fromEmpty == recovery)
        print("Save backup, recovery, rollback, lock, integrity and link checks passed.")
    }

    static func main() async throws {
        let suite = "ScarlettMac.tests.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suite)!
        defer { defaults.removePersistentDomain(forName: suite) }
        precondition(PlayOptions(defaults) == PlayOptions())
        defaults.set("quality", forKey: "renderScale")
        defaults.set("keyboard", forKey: "controller")
        defaults.set(true, forKey: "autoReturn")
        let capacityJSON = #"{"free":58,"pressure":1,"disk":15.8,"minFree":58,"minDisk":13.4}"#
        let capacity = CapacitySnapshot.decode(capacityJSON)
        precondition(capacity?.pressureName == "Normal" && capacity?.disk == 15.8)
        precondition(CapacitySnapshot.decode(capacityJSON.replacingOccurrences(of: "58", with: "101")) == nil)
        precondition(CapacitySnapshot.decode("not a snapshot") == nil)
        precondition(capacity?.diskShortfall == 0)
        precondition(CapacitySnapshot.decode(capacityJSON.replacingOccurrences(of: "15.8", with: "12.2"))?.diskShortfall == 1.2)
        precondition(CapacitySnapshot.decode(capacityJSON.replacingOccurrences(of: "15.8", with: "13.39"))?.diskShortfall == 0.1)
        var options = PlayOptions(defaults)
        precondition(options.resolution == "936p" && options.controller == "keyboard")
        options.clock = "40"
        options.upscaler = "spatial"
        options.sharpness = 75
        options.nativeSampling = true
        options.lighterTextures = true
        options.compatible = true
        options.lighting = "compute"
        options.discord = true
        options.save(to: defaults)
        precondition(options == PlayOptions(defaults))
        precondition(options.interactiveArguments == ["--intro", "--discord"])
        precondition(!options.arguments.contains("--discord") && !options.arguments.contains("--intro"))
        let args = options.arguments.joined(separator: " ")
        for expectation in ["--frame-hz 40", "--upscaler spatial", "--sharpness 0.75", "--lighter-textures",
                            "--native-sampling", "--lighting compute", "--compat-queue", "--controller keyboard"] {
            precondition(args.contains(expectation))
        }
        let profile = GraphicsProfile(options)
        let encoded = try JSONEncoder().encode(["Night": profile])
        let profiles = GraphicsProfile.decode(encoded)
        var clean = PlayOptions()
        profiles["Night"]?.apply(to: &clean)
        precondition(GraphicsProfile(clean) == profile)
        precondition(!clean.discord && !clean.intro && clean.controller == "auto" && !clean.compatible)
        let malformed = String(decoding: encoded, as: UTF8.self).replacingOccurrences(of: "936p", with: "invalid")
        precondition(GraphicsProfile.decode(Data(malformed.utf8)).isEmpty)
        options.discordID = "do not store"
        options.save(to: defaults)
        precondition(!PlayOptions(defaults).discord && PlayOptions(defaults).discordID.isEmpty)
        options.resetGraphics()
        precondition(options.sharpness == nil && !options.arguments.contains("--lighter-textures"))
        precondition(options.controller == "keyboard" && options.compatible && options.intro)
        let dir = FileManager.default.temporaryDirectory.appendingPathComponent("direct-metal-\(UUID().uuidString)")
        try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: false)
        defer { try? FileManager.default.removeItem(at: dir) }
        try await testBackups(in: dir.resolvingSymlinksInPath())
        let game = dir.appendingPathComponent("game.log")
        let settings = dir.appendingPathComponent("settings.txt")
        let record = " INFO metal frame summary frame=100 fps=20.0 frame_ms=50.0 gpu_ms=22.5 gpu_errors=0"
        let sample = "2026-12-21T09:00:00.718236Z" + record
        try Data((sample + "\r\n2026-12-21T09:00:05.718").utf8).write(to: game)
        try Data("WINMAC_OUTPUT=1280x720\nWINMAC_UPSCALER_MODE=quality\nWINMAC_FRAME_HZ=40\nWINMAC_FIDELITYFX_METALFX=spatial\nWINMAC_METAL_CACHE=/Users/private\nSCARLETT_HUD=graph\n".utf8).write(to: settings)
        try Data("seconds\tfree_pct\tpressure\trss_gib\tfootprint_gib\n1.0\t75\t1\t0.5\t1.4\n".utf8)
            .write(to: dir.appendingPathComponent("memory.tsv"))
        let reader = SessionReader()
        let first = await reader.read(dir)
        precondition(first.frames.count == 1 && first.meanFPS == nil && first.memory.last?.footprint == 1.4)
        let file = try FileHandle(forWritingTo: game)
        try file.seekToEnd()
        let second = "236Z" + record.replacingOccurrences(of: "frame=100", with: "frame=250")
        try file.write(contentsOf: Data((second + "\n").utf8))
        try file.close()
        let result = await reader.read(dir)
        precondition(result.frames.count == 2 && result.meanFPS == 30)
        precondition(result.span == 5 && result.peakMemory == 1.4 && result.p95Interval == 50)
        let archive = dir.appendingPathComponent("metal/metal-cache-sample")
        try FileManager.default.createDirectory(at: archive, withIntermediateDirectories: true)
        try Data([1]).write(to: archive.appendingPathComponent("pipelines.metallib"))
        try Data([1]).write(to: archive.appendingPathComponent("pipelines.metallib.tmp"))
        try FileManager.default.createSymbolicLink(at: archive.appendingPathComponent("external.metallib"), withDestinationURL: settings)
        let summary = await reader.cacheSummary(in: dir)
        precondition(summary.hasPrefix("1 archive · "))
        precondition(!result.report.contains("/Users") && result.report.contains("1280x720"))
        let csv = result.sampleCSV.components(separatedBy: "\r\n").filter { !$0.isEmpty }
        precondition(csv.count == 4 && csv.allSatisfy { $0.components(separatedBy: ",").count == 10 })
        precondition(csv[1] == "renderer,-5.000000,100,20.0,50.0,22.5,0,,,")
        precondition(csv[3] == "memory,0.000000,,,,,,1.4,75,1")
        precondition(!result.sampleCSV.contains("/Users") && !result.sampleCSV.contains("2026"))
        precondition(result.reusableResolution == "720p")
        var newDisplay = PlayOptions()
        newDisplay.sharpness = 75
        newDisplay.controller = "ps5"
        result.applyDisplay(to: &newDisplay)
        precondition(newDisplay.scale == "quality" && newDisplay.upscaler == "spatial" && newDisplay.clock == "40")
        precondition(newDisplay.sharpness == 75 && newDisplay.controller == "ps5")
        var unknown = result
        unknown.output = "2560x1440"
        precondition(unknown.reusableResolution == nil)
        let same = await reader.read(dir)
        precondition(same == result)
        let cap = TimingRange(Array(repeating: 22.0, count: 59) + [2000])
        precondition(cap.typical == 50 && cap.peak == 2000 && cap.clipped == 1)
        precondition(cap.peakLabel == "2.00 s")
        precondition(TimingRange([22, 400]).clipped == 0)
        precondition(FrameSample(Substring(sample.replacingOccurrences(of: "fps=20.0", with: "fps=nan"))) == nil)
        print("Launcher preferences, argument mapping, privacy, log streaming and chart checks passed.")
    }
}
