import SwiftUI
import AppKit

@MainActor final class Launcher: ObservableObject {
    @Published var options = PlayOptions(.standard) {
        didSet { options.save(to: .standard) }
    }
    @Published var page = Page.home
    @Published var confirmStop = false
    @Published var launchCheck = ""
    @Published var capacity: CapacitySnapshot?
    @Published var diskBlocked = false
    @Published var runtimeBlocked = false
    @Published var pathsVerified = false
    @Published var session = SessionData()
    @Published var history: [URL] = []
    @Published var selectedRun: URL?
    @Published var toast = ""
    @Published var cacheSummary: String?
    @Published private(set) var paths = Launcher.readPaths()
    let reader = SessionReader()
    private var noticeTask: Task<Void, Never>?
    private var sessionOptions = PlayOptions()
    var currentOptions: PlayOptions { playing ? sessionOptions : options }
    var runningGame: Bool { playing && !queued && shaderStart == nil }
    var canStart: Bool { !busy && !installing && (ready || memoryBlocked) && !diskBlocked && !runtimeBlocked }
    var isLive: Bool { playing && !queued && runURL != nil && selectedRun == runURL }

    @Published var status = "Checking system"
    @Published var detail = ""
    @Published var shaderStart: Date?
    @Published var shaderPercent: Int?
    @Published var cacheFiles: Int?
    @Published var ready = false
    @Published var memoryBlocked = false
    @Published var queued = false
    @Published var busy = false
    @Published var playing = false
    @Published var stopping = false
    @Published var setup = false
    @Published var installing = false
    @Published var installStatus = ""
    private var task: Process?
    @Published var runURL: URL?
    private let home = FileManager.default.homeDirectoryForCurrentUser
    private var python: String {
        FileManager.default.isExecutableFile(atPath: "/opt/homebrew/bin/python3") ? "/opt/homebrew/bin/python3" : "/usr/bin/python3"
    }
    private var environment: [String: String] {
        var env = ProcessInfo.processInfo.environment
        env["PATH"] = "/opt/homebrew/bin:/usr/local/bin:/usr/bin:/bin:/usr/sbin:/sbin"
        return env
    }
    private static func readPaths() -> [String: String] {
        let file = FileManager.default.homeDirectoryForCurrentUser.appendingPathComponent("Library/Application Support/ScarlettMac/direct-metal-v0113.json")
        guard let data = try? Data(contentsOf: file) else { return [:] }
        return (try? JSONDecoder().decode([String: String].self, from: data)) ?? [:]
    }
    var defaultRuntime: URL { home.appendingPathComponent("Developer/WinMac-v0113") }
    var installLog: URL { home.appendingPathComponent("Library/Logs/ScarlettMac/install.log") }
    var initialPaths: [String: String] {
        if !paths.isEmpty { return paths }
        var result = [String: String]()
        let old = home.appendingPathComponent("Library/Application Support/ScarlettMac/direct-metal-v016.json")
        if let data = try? Data(contentsOf: old), let saved = try? JSONDecoder().decode([String: String].self, from: data) {
            result = saved.filter { ["game", "profile", "runs"].contains($0.key) }
        }
        if FileManager.default.fileExists(atPath: defaultRuntime.appendingPathComponent("target/scarlettmac-metal/ScarlettMac.hud").path) {
            result["source"] = defaultRuntime.path
        }
        return result
    }

    var logsFolder: URL {
        URL(fileURLWithPath: paths["runs"] ?? home.appendingPathComponent("ScarlettMac Direct Metal Runs").path)
    }

    var cacheFolder: URL {
        if let location = paths["cache"] { return URL(fileURLWithPath: location) }
        let current = home.appendingPathComponent("Library/Application Support/ScarlettMac/Shader Cache/direct-metal-v0113")
        let old = home.appendingPathComponent("Library/Caches/ScarlettMac/direct-metal-v0113")
        return FileManager.default.fileExists(atPath: old.path) && !FileManager.default.fileExists(atPath: current.path) ? old : current
    }

    func notify(_ message: String) {
        noticeTask?.cancel()
        toast = message
        noticeTask = Task {
            try? await Task.sleep(for: .seconds(3))
            if !Task.isCancelled { toast = "" }
        }
    }

    func loadSessions() async {
        let directory = logsFolder
        let latest = await reader.sessions(in: directory)
        guard directory == logsFolder else { return }
        history = latest
        if let active = runURL, playing { selectedRun = active }
        if !playing && !(selectedRun.map(latest.contains) ?? false) { selectedRun = latest.first }
        await updateMetrics()
    }

    func updateMetrics() async {
        guard let url = selectedRun else { session = SessionData(); return }
        let metrics = await reader.read(url)
        if url == selectedRun && metrics != session { session = metrics }
    }

    func copySummary() {
        let text = "Version " + Machine.version + " | " + Machine.hardware + "\n" + session.report
        NSPasteboard.general.clearContents()
        NSPasteboard.general.setString(text, forType: .string)
        notify("Session summary copied")
    }

    func openFolder(_ url: URL) {
        guard FileManager.default.fileExists(atPath: url.path), NSWorkspace.shared.open(url) else {
            notify("This folder is unavailable. Check your drive and setup.")
            return
        }
    }

    func act() {
        if playing {
            if queued || shaderStart != nil { stop() } else { confirmStop = true }
        } else if paths.isEmpty { setup = true }
        else if canStart { start(true) }
        else if !busy && !installing { start() }
    }

    var actionTitle: String {
        if stopping { return "Stopping" }
        if queued { return "Cancel launch" }
        if shaderStart != nil { return "Stop preparation" }
        if playing { return "Stop game" }
        if busy { return "Checking" }
        if paths.isEmpty { return "Set up" }
        if memoryBlocked && canStart { return "Play when ready" }
        if status == "Ready to check" { return "Check system" }
        return ready ? "Play game" : "Check again"
    }

    var actionIcon: String {
        if playing { return queued ? "xmark" : "stop.fill" }
        if paths.isEmpty { return "folder.fill" }
        return canStart ? "play.fill" : "arrow.clockwise"
    }

    func install(completion: @escaping () -> Void) {
        guard !busy, !installing, let resources = Bundle.main.resourceURL else { return }
        let process = Process()
        let pipe = Pipe()
        process.executableURL = URL(fileURLWithPath: "/bin/bash")
        process.arguments = [resources.appendingPathComponent("scripts/install-runtime.sh").path]
        process.environment = environment
        process.currentDirectoryURL = home
        process.standardOutput = pipe
        process.standardError = pipe
        process.standardInput = FileHandle.nullDevice
        let log: FileHandle
        do {
            try FileManager.default.createDirectory(at: installLog.deletingLastPathComponent(), withIntermediateDirectories: true)
            try Data().write(to: installLog, options: .atomic)
            log = try FileHandle(forWritingTo: installLog)
            try process.run()
        } catch { installStatus = error.localizedDescription; return }
        installing = true
        installStatus = "Preparing the runtime…"
        Task {
            defer { installing = false; try? log.close() }
            do {
                for try await line in pipe.fileHandleForReading.bytes.lines {
                    try? log.write(contentsOf: Data((line + "\n").utf8))
                    if !line.isEmpty { installStatus = String(line.prefix(200)) }
                }
            } catch { installStatus = error.localizedDescription }
            process.waitUntilExit()
            if process.terminationStatus == 0 {
                completion()
                installStatus = "Runtime installed. Choose your game, then save."
            } else if installStatus.isEmpty {
                installStatus = "Installation stopped. Open the log for details."
            }
        }
    }

    func showSaves(_ action: ((URL) -> Void)? = nil) {
        let process = Process()
        let pipe = Pipe()
        process.executableURL = URL(fileURLWithPath: python)
        process.arguments = ["-Bu", Bundle.main.url(forResource: "scarlettmac", withExtension: "py")!.path, "--show-saves"]
        process.environment = environment
        process.standardOutput = pipe
        do { try process.run() } catch { detail = error.localizedDescription; return }
        Task {
            do {
                for try await path in pipe.fileHandleForReading.bytes.lines where path.hasPrefix("/") {
                    let folder = URL(fileURLWithPath: path)
                    if let action { action(folder); return }
                    if !NSWorkspace.shared.open(folder) {
                        notify("Your save folder is created when you first play.")
                    }
                    return
                }
                notify("Choose your game in Setup to locate its saves.")
            } catch { detail = error.localizedDescription }
        }
    }

    func openLogs() {
        openFolder(selectedRun ?? logsFolder)
    }

    func cancelCheck() {
        if !playing, let task, task.isRunning { task.terminate() }
    }

    func stop() {
        guard playing, let task, task.isRunning, !stopping else { return }
        stopping = true
        status = queued ? "Cancelling launch" : shaderStart != nil ? "Stopping preparation" : "Closing game"
        if !queued && shaderStart == nil { detail = "Waiting for the game to close and save its cache." }
        task.terminate()
    }

    func start(_ play: Bool = false, save: [String: String]? = nil, prepare: Bool = false) {
        guard !busy, !installing else { return }
        guard save != nil || !paths.isEmpty else {
            status = "Welcome to ScarlettMac"
            detail = "Open Setup to install the runtime and choose your game."
            ready = false
            return
        }
        let process = Process()
        let pipe = Pipe()
        let script = Bundle.main.url(forResource: "scarlettmac", withExtension: "py")!
        process.executableURL = URL(fileURLWithPath: python)
        var args = options.arguments
        if let save {
            args += ["--save-paths"] + save.keys.sorted().flatMap { ["--" + $0, save[$0]!] }
        } else if !play {
            args.append("--check")
        } else {
            args.append("--wait-for-memory")
            if prepare { args.append("--prepare-shaders") }
            else {
                if options.discord && !options.validDiscordID {
                    page = .settings
                    notify("Enter a valid Discord application ID or clear the field.")
                    return
                }
                args += options.interactiveArguments
            }
        }
        process.arguments = ["-Bu", script.path] + args
        process.environment = environment.merging(["SCARLETT_LAUNCHER": "1"]) { _, new in new }
        process.standardOutput = pipe
        process.standardError = pipe
        process.currentDirectoryURL = home
        do { try process.run() }
        catch {
            status = "Unable to start Python"
            detail = error.localizedDescription
            ready = false
            return
        }
        task = process
        let rechecking = !play && save == nil && (memoryBlocked || diskBlocked || runtimeBlocked) && pathsVerified
        if play {
            sessionOptions = options
            runURL = nil
            selectedRun = nil
            session = SessionData()
        } else if !rechecking {
            launchCheck = ""
            capacity = nil
            pathsVerified = false
        }
        if !rechecking { diskBlocked = false }
        runtimeBlocked = false
        busy = true
        playing = play
        ready = false
        if !rechecking { memoryBlocked = false }
        cacheFiles = nil
        shaderStart = prepare ? Date() : nil
        shaderPercent = nil
        if !rechecking {
            status = prepare ? "Checking shader cache" : play ? "Starting session" : "Checking system"
            detail = "Allow access to your game drive if macOS asks."
        }
        Task {
            var last = ""
            var diskError = false
            var verified = false
            var errorLine: String?
            var memoryError: String?
            var originalCounter = false
            var shaderResult: String?
            var closeWarning: String?
            do {
                for try await line in pipe.fileHandleForReading.bytes.lines {
                    last = line
                    if line.hasPrefix("Configured paths passed.") {
                        verified = true
                        pathsVerified = true
                        if save != nil {
                            paths = Self.readPaths()
                            runURL = nil
                            selectedRun = nil
                            cacheSummary = nil
                            setup = false
                            Task { await loadSessions() }
                        }
                    } else if line.contains("% memory free, pressure ") {
                        launchCheck = line
                    } else if line.hasPrefix("System snapshot: ") {
                        capacity = CapacitySnapshot.decode(String(line.dropFirst("System snapshot: ".count)))
                    } else if line.hasPrefix("Launch guard: ") {
                        diskError = true
                        errorLine = String(line.dropFirst("Launch guard: ".count))
                    } else if line.hasPrefix("Memory check: ") {
                        memoryError = String(line.dropFirst("Memory check: ".count))
                    } else if line.hasPrefix("Waiting for memory: "), !stopping {
                        queued = true
                        status = "Waiting for memory"
                        detail = String(line.dropFirst("Waiting for memory: ".count))
                    } else if line.hasPrefix("Session logs: "), !stopping {
                        queued = false
                        runURL = URL(fileURLWithPath: String(line.dropFirst("Session logs: ".count)))
                        selectedRun = runURL
                        if let url = runURL, !history.contains(url) { history.insert(url, at: 0) }
                        status = prepare ? "Checking shader cache" : "Loading game"
                        detail = prepare ? "Looking for previously prepared shaders." : "Startup can take a few minutes. Check for a macOS drive access prompt."
                    } else if prepare && line.hasPrefix("Shader progress: "), !stopping {
                        let progress = line.dropFirst("Shader progress: ".count).components(separatedBy: "% | ")
                        if progress.count == 2, let percent = Int(progress[0]), (0...100).contains(percent) {
                            shaderPercent = percent
                            status = percent == 100 ? "Saving shader cache" : "Preparing shaders"
                            detail = progress[1]
                        }
                    } else if prepare && line == "Shader cache reused", !stopping {
                        status = "Loading saved shaders"
                        detail = "This shader pack was already prepared."
                    } else if prepare && line.hasPrefix("Shader result: ") {
                        shaderResult = String(line.dropFirst("Shader result: ".count))
                    } else if line.hasPrefix("Metal cache loaded: "), !stopping {
                        cacheFiles = Int(line.dropFirst("Metal cache loaded: ".count))
                    } else if line.hasPrefix("Clean shutdown timed out") {
                        closeWarning = line
                    } else if line == "Game window ready", !stopping {
                        status = "Game window open"
                        detail = sessionOptions.intro ? "Return presses are scheduled for the first 146 seconds. Movement is yours." : "Click the game window and press Return at the account prompt, even if it looks dark."
                    } else if line.hasPrefix("For the ScarlettMac panel") {
                        originalCounter = true
                    } else if line.hasPrefix("macOS memory") {
                        detail = line
                    } else if line.hasPrefix("ScarlettMac Direct Metal:") || line.hasPrefix("Host guard:") || line.hasPrefix("Launcher error:") || line.hasPrefix("Renderer exited") {
                        errorLine = line
                    }
                }
            } catch { errorLine = error.localizedDescription }
            process.waitUntilExit()
            let success = process.terminationStatus == 0
            if !play { pathsVerified = verified }
            diskBlocked = diskError
            memoryBlocked = memoryError != nil || (queued && stopping)
            runtimeBlocked = errorLine?.contains("Another compatibility runtime is running") == true || errorLine?.contains("run is active") == true
            ready = (success || stopping) && !memoryBlocked && !diskBlocked && !runtimeBlocked
            detail = memoryError ?? (queued && stopping ? "Choose Play when ready to try again." : errorLine ?? last)
            if runtimeBlocked {
                status = "Runtime in use"
                detail = "Close the other compatibility session, then choose Check again."
            } else if diskBlocked {
                status = "Low startup disk space"
            } else if memoryBlocked {
                status = stopping ? "Launch cancelled" : play ? "Launch timed out" : "Waiting for memory"
            } else if play && runURL == nil && !success && !stopping {
                status = prepare ? "Could not start preparation" : "Could not start the game"
                detail = detail.replacingOccurrences(of: "ScarlettMac Direct Metal: ", with: "")
            } else if prepare {
                status = stopping ? "Preparation stopped" : success ? "Shader preparation complete" : "Preparation failed"
                if stopping { detail = "Choose Prepare shaders to resume using the existing cache." }
                else if success { detail = shaderResult ?? "Some pipelines may still compile during play." }
            } else if play {
                status = stopping ? "Session stopped" : success ? "Session finished" : "Session ended"
                if stopping || success { detail = closeWarning ?? "Play again to use the same local saves and shader cache." }
            } else {
                status = success ? "Ready to play" : "Check setup"
                if success {
                    detail = originalCounter ? "Using the standard counter. Install the ScarlettMac bridge for the graph." : "ScarlettMac keeps your saves and shader cache on this Mac."
                }
            }
            if save != nil && !pathsVerified { notify(detail) }
            if play { Task { await loadSessions() } }
            shaderStart = nil
            shaderPercent = nil
            busy = false
            queued = false
            playing = false
            stopping = false
            task = nil
        }
    }
}

@main @MainActor final class App: NSObject, NSApplicationDelegate, NSWindowDelegate {
    let launcher = Launcher()
    private lazy var toolbar = PlayerToolbar(app: launcher)
    var window: NSWindow!
    static func main() {
        let app = NSApplication.shared
        let delegate = App()
        app.delegate = delegate
        app.setActivationPolicy(.regular)
        withExtendedLifetime(delegate) { app.run() }
    }
    func applicationDidFinishLaunching(_ note: Notification) {
        if let url = Bundle.main.url(forResource: "ScarlettMac", withExtension: "icns"),
           let icon = NSImage(contentsOf: url) {
            NSApp.applicationIconImage = icon
        }
        window = NSWindow(contentRect: NSRect(x: 0, y: 0, width: 1070, height: 690), styleMask: [.titled, .closable, .miniaturizable, .resizable, .fullSizeContentView], backing: .buffered, defer: false)
        window.title = "ScarlettMac"
        window.titleVisibility = .hidden
        window.minSize = NSSize(width: 922, height: 610)
        window.isMovableByWindowBackground = true
        window.titlebarAppearsTransparent = true
        window.isReleasedWhenClosed = false
        window.delegate = self
        let host = NSHostingView(rootView: PlayerView(app: launcher))
        host.sizingOptions = []
        window.contentView = host
        window.initialFirstResponder = host
        toolbar.attach(to: window)
        let bar = NSMenu()
        let menu = NSMenu()
        menu.addItem(withTitle: "Hide ScarlettMac", action: #selector(NSApplication.hide(_:)), keyEquivalent: "h")
        menu.addItem(withTitle: "Quit ScarlettMac", action: #selector(NSApplication.terminate(_:)), keyEquivalent: "q")
        bar.addItem(NSMenuItem())
        bar.items[0].submenu = menu
        let edit = NSMenu(title: "Edit")
        edit.addItem(withTitle: "Cut", action: #selector(NSText.cut(_:)), keyEquivalent: "x")
        edit.addItem(withTitle: "Copy", action: #selector(NSText.copy(_:)), keyEquivalent: "c")
        edit.addItem(withTitle: "Paste", action: #selector(NSText.paste(_:)), keyEquivalent: "v")
        edit.addItem(withTitle: "Select All", action: #selector(NSText.selectAll(_:)), keyEquivalent: "a")
        bar.addItem(NSMenuItem())
        bar.items[1].submenu = edit
        let view = NSMenu(title: "View")
        for (index, page) in Page.allCases.enumerated() {
            let item = view.addItem(withTitle: page.rawValue, action: #selector(selectPage(_:)), keyEquivalent: String(index + 1))
            item.target = self
            item.tag = index
        }
        view.addItem(.separator())
        view.addItem(withTitle: "Check System", action: #selector(check), keyEquivalent: "r").target = self
        view.addItem(withTitle: "Play", action: #selector(play), keyEquivalent: "\r").target = self
        bar.addItem(NSMenuItem())
        bar.items[2].submenu = view
        let settings = menu.insertItem(withTitle: "Settings…", action: #selector(selectPage(_:)), keyEquivalent: ",", at: 0)
        settings.tag = Page.allCases.count - 1
        settings.target = self
        menu.insertItem(.separator(), at: 1)
        let windows = NSMenu(title: "Window")
        windows.addItem(withTitle: "Minimize", action: #selector(NSWindow.performMiniaturize(_:)), keyEquivalent: "m")
        windows.addItem(withTitle: "Zoom", action: #selector(NSWindow.performZoom(_:)), keyEquivalent: "")
        windows.addItem(withTitle: "Close", action: #selector(NSWindow.performClose(_:)), keyEquivalent: "w")
        bar.addItem(NSMenuItem())
        bar.items[3].submenu = windows
        NSApp.windowsMenu = windows
        NSApp.mainMenu = bar
        if !window.setFrameUsingName("ScarlettMacPlayer") { window.center() }
        window.setFrameAutosaveName("ScarlettMacPlayer")
        if CommandLine.arguments.contains("--no-preflight") {
            launcher.status = "Ready to check"
            launcher.detail = "Check your runtime, game files and memory before playing."
            window.orderFront(nil)
        } else {
            window.makeKeyAndOrderFront(nil)
            NSApp.activate(ignoringOtherApps: true)
            launcher.start()
        }
    }
    @objc func selectPage(_ item: NSMenuItem) {
        if window.attachedSheet == nil { launcher.page = Page.allCases[item.tag] }
    }
    @objc func check() { if window.attachedSheet == nil { launcher.start() } }
    @objc func play() { if launcher.canStart && window.attachedSheet == nil { launcher.start(true) } }
    func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows flag: Bool) -> Bool {
        window.makeKeyAndOrderFront(nil)
        return true
    }
    func applicationWillTerminate(_ note: Notification) { launcher.cancelCheck() }
    func windowShouldClose(_ sender: NSWindow) -> Bool {
        if launcher.installing { launcher.notify("Finish the runtime installation before closing."); return false }
        if launcher.playing {
            launcher.page = .home
            if launcher.runningGame && !launcher.stopping { launcher.confirmStop = true }
            else { launcher.notify("Stop or cancel the current session first.") }
            return false
        }
        return true
    }
    func applicationShouldTerminate(_ sender: NSApplication) -> NSApplication.TerminateReply {
        windowShouldClose(window) ? .terminateNow : .terminateCancel
    }
    func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool { true }
}
