import SwiftUI
import AppKit

private let navy = Color(red: 0.035, green: 0.034, blue: 0.061)
private let peach = Color(red: 1, green: 0.69, blue: 0.45)
private let pink = Color(red: 1, green: 0.18, blue: 0.53)
private let violet = Color(red: 0.67, green: 0.34, blue: 1)
private let muted = Color(red: 0.70, green: 0.69, blue: 0.77)
private let sunset = LinearGradient(colors: [peach, Color(red: 1, green: 0.43, blue: 0.41), pink], startPoint: .topLeading, endPoint: .bottomTrailing)

struct Horizon: View {
    var body: some View {
        Canvas { ctx, size in
            let sun = CGRect(x: size.width - 169, y: 17, width: 112, height: 112)
            let center = CGPoint(x: sun.midX, y: sun.midY)
            ctx.fill(Path(CGRect(origin: .zero, size: size)), with: .radialGradient(
                Gradient(colors: [pink.opacity(0.40), .clear]), center: center, startRadius: 0, endRadius: 190))
            ctx.drawLayer { layer in
                layer.clip(to: Path(ellipseIn: sun))
                for i in 0...12 {
                    let y = i == 0 ? sun.minY : sun.minY + 45 + CGFloat(i - 1) * 7
                    layer.fill(Path(CGRect(x: sun.minX, y: y, width: sun.width, height: i == 0 ? 43 : 6 - CGFloat(i) * 0.32)),
                               with: .linearGradient(Gradient(colors: [peach, Color(red: 1, green: 0.45, blue: 0.35), pink]), startPoint: CGPoint(x: 0, y: sun.minY), endPoint: CGPoint(x: 0, y: sun.maxY)))
                }
            }
            for i in 0...25 {
                var line = Path()
                let t = Double(i)
                for n in stride(from: 0, through: Int(size.width), by: 3) {
                    let x = Double(n)
                    let y = 92 + t * 4 + 13 * sin(x * 0.021 + t * 0.11) - 7 * cos(x * 0.043 - t * 0.09)
                    if n == 0 { line.move(to: CGPoint(x: x, y: y)) }
                    else { line.addLine(to: CGPoint(x: x, y: y)) }
                }
                if i == 0 {
                    var land = line
                    land.addLine(to: CGPoint(x: size.width, y: size.height))
                    land.addLine(to: CGPoint(x: 0, y: size.height))
                    ctx.fill(land, with: .color(navy))
                }
                ctx.stroke(line, with: .linearGradient(Gradient(colors: [.clear, pink.opacity(0.65), violet.opacity(0.85)]), startPoint: .zero, endPoint: CGPoint(x: size.width, y: 0)), lineWidth: 0.85)
            }
        }
        .mask(LinearGradient(colors: [.clear, .white, .white], startPoint: .leading, endPoint: .trailing))
        .mask(LinearGradient(stops: [.init(color: .white, location: 0.5), .init(color: .clear, location: 1)], startPoint: .top, endPoint: .bottom))
        .accessibilityHidden(true)
    }
}

private var savedDiscordID: String {
    UserDefaults.standard.string(forKey: "discordApplicationID") ?? ""
}

private var sharesActivity: Bool {
    UserDefaults.standard.object(forKey: "discordEnabled") as? Bool ?? !savedDiscordID.isEmpty
}

@MainActor final class Launcher: ObservableObject {
    @Published var controller = UserDefaults.standard.string(forKey: "controller") ?? "auto" {
        didSet { UserDefaults.standard.set(controller, forKey: "controller") }
    }
    @Published var hud = UserDefaults.standard.string(forKey: "hud") ?? "graph" {
        didSet { UserDefaults.standard.set(hud, forKey: "hud") }
    }
    @Published private var selectedResolution = UserDefaults.standard.string(forKey: "resolution")
    var resolution: String {
        get { selectedResolution ?? (scale == "quality" ? "936p" : "720p") }
        set {
            selectedResolution = newValue
            UserDefaults.standard.set(newValue, forKey: "resolution")
        }
    }
    @Published var scale = UserDefaults.standard.string(forKey: "renderScale") ?? "balanced" {
        didSet { UserDefaults.standard.set(scale, forKey: "renderScale") }
    }
    @Published var intro = UserDefaults.standard.bool(forKey: "autoReturn") {
        didSet { UserDefaults.standard.set(intro, forKey: "autoReturn") }
    }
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
    private var runURL: URL?
    private let home = FileManager.default.homeDirectoryForCurrentUser
    private var python: String {
        FileManager.default.isExecutableFile(atPath: "/opt/homebrew/bin/python3") ? "/opt/homebrew/bin/python3" : "/usr/bin/python3"
    }
    private var environment: [String: String] {
        var env = ProcessInfo.processInfo.environment
        env["PATH"] = "/opt/homebrew/bin:/usr/local/bin:/usr/bin:/bin:/usr/sbin:/sbin"
        return env
    }
    var paths: [String: String] {
        let file = home.appendingPathComponent("Library/Application Support/ScarlettMac/direct-metal-v0113.json")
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

    func showSaves() {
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
                    if !NSWorkspace.shared.open(URL(fileURLWithPath: path)) {
                        detail = "Your save folder is created when you first play."
                    }
                    return
                }
                detail = "Choose your game in Setup to locate its saves."
            } catch { detail = error.localizedDescription }
        }
    }

    func openLogs() {
        let folder = runURL ?? URL(fileURLWithPath: paths["runs"] ?? home.appendingPathComponent("ScarlettMac Direct Metal Runs").path)
        if !NSWorkspace.shared.open(folder) { detail = "Logs are available after your first session." }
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
        var args = ["--controller", controller, "--resolution", resolution, "--render-scale", scale, "--hud", hud]
        if UserDefaults.standard.bool(forKey: "compatQueue") { args.append("--compat-queue") }
        if let save {
            args += ["--save-paths"] + save.keys.sorted().flatMap { ["--" + $0, save[$0]!] }
        } else if !play {
            args.append("--check")
        } else {
            args.append("--wait-for-memory")
            if prepare { args.append("--prepare-shaders") }
            else {
                if intro { args.append("--intro") }
                if sharesActivity {
                    let id = savedDiscordID
                    args += id.isEmpty ? ["--discord"] : ["--discord-id", id]
                }
            }
        }
        process.arguments = ["-Bu", script.path] + args
        process.environment = environment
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
        busy = true
        playing = play
        ready = false
        memoryBlocked = false
        cacheFiles = nil
        shaderStart = prepare ? Date() : nil
        shaderPercent = nil
        status = prepare ? "Checking shader cache" : play ? "Starting session" : "Checking system"
        detail = "Allow access to your game drive if macOS asks."
        Task {
            var last = ""
            var errorLine: String?
            var memoryError: String?
            var originalCounter = false
            var shaderResult: String?
            var closeWarning: String?
            do {
                for try await line in pipe.fileHandleForReading.bytes.lines {
                    last = line
                    if line.hasPrefix("Memory check: ") {
                        memoryError = String(line.dropFirst("Memory check: ".count))
                    } else if line.hasPrefix("Waiting for memory: "), !stopping {
                        queued = true
                        status = "Waiting for memory"
                        detail = String(line.dropFirst("Waiting for memory: ".count))
                    } else if line.hasPrefix("Session logs: "), !stopping {
                        queued = false
                        runURL = URL(fileURLWithPath: String(line.dropFirst("Session logs: ".count)))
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
                        detail = intro ? "Return presses are scheduled for the first 146 seconds. Movement is yours." : "Click the game window and press Return at the account prompt, even if it looks dark."
                    } else if line.hasPrefix("For the ScarlettMac panel") {
                        originalCounter = true
                    } else if line.hasPrefix("macOS memory") {
                        detail = line
                    } else if line.hasPrefix("Launch guard:") || line.hasPrefix("Host guard:") || line.hasPrefix("Launcher error:") || line.hasPrefix("Renderer exited") {
                        errorLine = line
                    }
                }
            } catch { errorLine = error.localizedDescription }
            process.waitUntilExit()
            let success = process.terminationStatus == 0
            memoryBlocked = memoryError != nil || (queued && stopping)
            ready = (success || stopping) && !memoryBlocked
            detail = memoryError ?? (queued && stopping ? "Choose Play when ready to try again." : errorLine ?? last)
            if memoryBlocked {
                status = stopping ? "Launch cancelled" : play ? "Launch timed out" : "Waiting for memory"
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

struct Setup: View {
    @ObservedObject var app: Launcher
    @State var paths: [String: String]
    @State private var confirmInstall = false
    @State private var compatQueue = UserDefaults.standard.bool(forKey: "compatQueue")
    @State private var discordEnabled = sharesActivity
    @State private var discordID = savedDiscordID
    @Environment(\.dismiss) var dismiss

    private var validID: Bool {
        discordID.isEmpty || ((17...20).contains(discordID.count) && discordID.first != "0"
            && discordID.allSatisfy { $0.isASCII && $0.isNumber } && UInt64(discordID) != nil)
    }

    func row(_ key: String, _ label: String) -> some View {
        HStack {
            Text(label).frame(width: 122, alignment: .leading)
            Text(paths[key] ?? (key == "cache" ? "Default folder" : "Not selected")).truncationMode(.middle).lineLimit(1).help(paths[key] ?? "")
            Spacer()
            if ["profile", "bridge", "cache"].contains(key), paths[key] != nil {
                Button(key == "cache" ? "Default" : "Clear") { paths[key] = nil }
            }
            Button("Choose…") {
                let panel = NSOpenPanel()
                panel.canChooseDirectories = key != "game"
                panel.canChooseFiles = key == "game"
                panel.message = label
                guard panel.runModal() == .OK, let url = panel.url else { return }
                if key == "source" && paths[key] != url.path {
                    paths = paths.filter { ["game", "profile", "runs", "cache"].contains($0.key) }
                }
                paths[key] = url.path
            }
        }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 18) {
            HStack {
                Text("Setup").font(.title2.bold())
                Spacer()
                if app.installing { ProgressView().controlSize(.small) }
                if !app.installStatus.isEmpty {
                    Button("Install log") { NSWorkspace.shared.open(app.installLog) }
                }
                Button("Install runtime") { confirmInstall = true }
                    .disabled(app.installing)
                    .alert("Install runtime?", isPresented: $confirmInstall) {
                        Button("Cancel", role: .cancel) {}
                        Button("Install") {
                            app.install {
                                paths = paths.filter { ["game", "profile", "runs", "cache"].contains($0.key) }
                                paths["source"] = app.defaultRuntime.path
                            }
                        }
                    } message: {
                        Text("Requires Rosetta 2, Xcode Command Line Tools, Homebrew, 15 GiB free and Game Porting Toolkit 4.0 beta 3 or newer in Downloads. This downloads pinned source, installs build dependencies with Homebrew and Rust, and builds Wine and WinMac 0.1.13 in ~/Developer/WinMac-v0113. Allow about an hour. Keep ScarlettMac open.")
                    }
            }
            if !app.installStatus.isEmpty {
                Text(app.installStatus).font(.callout).lineLimit(3).textSelection(.enabled)
            }
            Group {
            Text("Install the runtime or choose an existing build. Changing the source resets custom runtime paths.").foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true)
            row("source", "Runtime source")
            row("game", "Game executable")
            row("bridge", "Metal bridge")
            row("cache", "Shader cache")
            Text("Preparation and play share this folder. Changing it leaves the previous cache in place.").font(.callout).foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true)
            row("profile", "Import save")
            Text("Optional. A new game or imported profile gets its own save folder. Return to the same selection to keep your progress.").font(.callout).foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true)
            Divider()
            VStack(alignment: .leading, spacing: 5) {
                Toggle("Metal compatibility mode", isOn: $compatQueue).toggleStyle(.switch).fontWeight(.semibold)
                Text("Try the Metal 3 queue if the game freezes for several seconds. FPS may drop.")
                    .font(.callout).foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true)
            }
            VStack(alignment: .leading, spacing: 7) {
                Toggle("Discord Rich Presence", isOn: $discordEnabled)
                    .toggleStyle(.switch).fontWeight(.semibold)
                Text("Share the game title, artwork and elapsed time on your Discord profile.")
                    .font(.callout).foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
                if discordEnabled {
                    TextField("Custom public Application ID (leave blank for ScarlettMac)", text: $discordID)
                        .textFieldStyle(.roundedBorder)
                        .accessibilityLabel("Discord Application ID")
                    if !validID {
                        Text("Use a 17 to 20 digit public Application ID. Never enter a token or secret.")
                            .font(.callout).foregroundStyle(.orange)
                    }
                }
            }
            HStack {
                Button("Setup guide") { NSWorkspace.shared.open([Bundle.main.url(forResource: "Play", withExtension: "txt")!], withApplicationAt: URL(fileURLWithPath: "/System/Applications/TextEdit.app"), configuration: .init()) }
                Spacer()
                Button("Cancel") { dismiss() }.keyboardShortcut(.cancelAction)
                Button("Save and check") {
                    UserDefaults.standard.set(compatQueue, forKey: "compatQueue")
                    UserDefaults.standard.set(discordEnabled, forKey: "discordEnabled")
                    if validID { UserDefaults.standard.set(discordID, forKey: "discordApplicationID") }
                    dismiss()
                    app.start(save: paths)
                }
                    .disabled((discordEnabled && !validID) || paths["source"] == nil || paths["game"] == nil)
                    .keyboardShortcut(.defaultAction)
            }
            }.disabled(app.installing)
        }.padding(24).frame(width: 560).interactiveDismissDisabled(app.installing)
    }
}

struct Switcher<Value: Equatable>: View {
    @Binding var value: Value
    let choices: [(String, Value)]
    var width: CGFloat = 247
    var body: some View {
        HStack(spacing: 2) {
            ForEach(choices.indices, id: \.self) { i in
                let selected = value == choices[i].1
                Button { value = choices[i].1 } label: {
                    Text(choices[i].0).font(.system(size: 12, weight: selected ? .bold : .medium, design: .monospaced))
                        .foregroundStyle(selected ? peach : muted)
                        .frame(maxWidth: .infinity, minHeight: 24)
                        .background(selected ? peach.opacity(0.12) : .clear, in: RoundedRectangle(cornerRadius: 4))
                        .contentShape(Rectangle())
                }.accessibilityAddTraits(selected ? .isSelected : [])
            }
        }.padding(3).frame(width: width).background(.white.opacity(0.06), in: RoundedRectangle(cornerRadius: 6))
    }
}

struct Home: View {
    @ObservedObject var app: Launcher
    private static let logo = NSImage(contentsOf: Bundle.main.url(forResource: "scarlettmac", withExtension: "png", subdirectory: "assets/brand")!)!
    private let profiles = [("Auto", "auto"), ("Xbox", "xbox"), ("PS5", "ps5"),
                            ("PS4", "ps4"), ("PS3", "ps3"), ("Keys", "keyboard")]

    private var actionTitle: String {
        if app.stopping { return "Stopping" }
        if app.queued { return "Cancel launch" }
        if app.shaderStart != nil { return "Stop preparation" }
        if app.playing { return "Stop session" }
        if app.busy { return "Checking" }
        if app.paths.isEmpty { return "Set up" }
        if app.memoryBlocked { return "Play when ready" }
        return app.ready ? "Play game" : "Check setup"
    }

    private var hint: String {
        if app.queued { return "Waiting up to three minutes for memory. Cancel at any time." }
        if app.shaderStart != nil { return "Completed shaders are saved automatically. You can stop and resume later." }
        if app.playing, let count = app.cacheFiles {
            return count == 0 ? "Building a new Metal cache as you play." : "Loaded \(count) Metal cache \(count == 1 ? "file" : "files"). New pipelines can still compile during play."
        }
        if app.memoryBlocked { return "Close unused apps or let ScarlettMac wait up to three minutes." }
        if app.controller == "ps3" { return "PS3 USB support is experimental. Play enables SDL in this prefix if unset." }
        if app.controller.hasPrefix("ps") { return "Connect by Bluetooth or USB. Play enables SDL in this prefix if unset." }
        return app.intro ? "Sends Return through second 146. Leave off to choose an account manually." : "WASD to move, IJKL to look, Return to confirm, Escape to pause."
    }

    var body: some View {
        VStack(spacing: 0) {
            HStack(spacing: 14) {
                Image(nsImage: Self.logo)
                    .resizable().interpolation(.high).scaledToFit().frame(width: 84, height: 84)
                    .clipShape(RoundedRectangle(cornerRadius: 16)).accessibilityHidden(true)
                VStack(alignment: .leading, spacing: 6) {
                    Text("ScarlettMac").font(.system(size: 32, weight: .heavy)).tracking(-1.2)
                    Text("DIRECT METAL  /  SERIES S")
                        .font(.system(size: 11, weight: .semibold, design: .monospaced))
                        .tracking(0.65).foregroundStyle(peach)
                }
                Spacer()
            }
            HStack(spacing: 8) {
                if app.busy && (app.shaderStart != nil || app.queued || app.stopping || app.status == "Loading game") {
                    ProgressView().controlSize(.small).accessibilityLabel(app.status)
                } else {
                    Circle().fill(app.busy ? pink : app.ready ? Color(red: 0.40, green: 0.94, blue: 0.75) : peach).frame(width: 8, height: 8)
                }
                Text(app.status).font(.system(size: 15, weight: .semibold))
                Spacer()
                if let started = app.shaderStart {
                    Text(started, style: .timer).monospacedDigit().foregroundStyle(muted).fixedSize()
                    if let percent = app.shaderPercent {
                        Text("\(percent)%").font(.system(size: 16, weight: .bold, design: .monospaced)).foregroundStyle(peach)
                    }
                }
                if !app.busy && !app.paths.isEmpty {
                    Button { app.start(true, prepare: true) } label: {
                        Label("Prepare shaders", systemImage: "square.stack.3d.up")
                    }.foregroundStyle(peach).disabled(!app.ready)
                        .help("Warm the cache from shaders.rpf before the first game launch.")
                }
            }.padding(.top, 26)
            VStack(alignment: .leading, spacing: 6) {
                Text(app.detail).font(.system(size: 12)).foregroundStyle(muted)
                    .frame(maxWidth: .infinity, alignment: .leading).lineLimit(2).truncationMode(.middle)
                    .help(app.detail).textSelection(.enabled)
                if app.shaderStart != nil && !app.queued && !app.stopping {
                    if let percent = app.shaderPercent {
                        GeometryReader { geo in
                            Capsule().fill(.white.opacity(0.13)).overlay(alignment: .leading) {
                                Capsule().fill(sunset).frame(width: geo.size.width * CGFloat(percent) / 100)
                                    .animation(.easeOut(duration: 0.3), value: percent)
                            }
                        }.frame(height: 6).accessibilityElement().accessibilityLabel("Shader preparation")
                            .accessibilityValue("\(percent) percent")
                    } else {
                        ProgressView().progressViewStyle(.linear).tint(peach).frame(height: 6)
                    }
                }
            }.frame(height: 36, alignment: .topLeading).padding(.top, 5)
            Divider()
            VStack(spacing: 12) {
                HStack {
                    Label("Display", systemImage: "display")
                    Spacer()
                    Switcher(value: $app.resolution, choices: [("720p", "720p"), ("936p", "936p"), ("1080p", "1080p")], width: 173)
                        .help("MetalFX output size. Larger sizes use more GPU time.")
                    Switcher(value: $app.scale, choices: [("Balanced", "balanced"), ("Quality", "quality")], width: 150)
                        .help("Quality increases texture detail, draw distance and internal resolution. Balanced favors frame rate.")
                }
                HStack {
                    Label("Controller", systemImage: "gamecontroller")
                    Spacer()
                    Switcher(value: $app.controller, choices: profiles, width: 331)
                }
                HStack {
                    Label("Performance overlay", systemImage: "waveform.path.ecg")
                    Spacer()
                    Switcher(value: $app.hud, choices: [("Graph", "graph"), ("Compact", "compact"), ("Off", "off")], width: 331)
                }
                Toggle(isOn: $app.intro) {
                    Label("Auto Return during intro", systemImage: "return")
                        .frame(maxWidth: .infinity, alignment: .leading)
                }.toggleStyle(.switch).controlSize(.small).tint(pink)
                    .help("Optional timed Return presses during the first 146 seconds.")
            }.disabled(app.busy).padding(.vertical, 16)
            Text(hint).font(.system(size: 12)).foregroundStyle(muted)
                .frame(maxWidth: .infinity, alignment: .leading).lineLimit(2)
            Spacer()
            HStack(spacing: 21) {
                Button { app.setup = true } label: { Label("Setup", systemImage: "gearshape") }.keyboardShortcut(",").disabled(app.busy)
                Button { app.showSaves() } label: { Label("Saves", systemImage: "folder") }.keyboardShortcut("o").disabled(app.paths.isEmpty)
                Button { app.openLogs() } label: { Label("Logs", systemImage: "doc.text") }.disabled(app.paths.isEmpty)
                Spacer()
                Button {
                    if app.playing { app.stop() }
                    else if app.paths.isEmpty || (!app.ready && !app.memoryBlocked) { app.setup = true }
                    else { app.start(true) }
                } label: {
                    Label(actionTitle, systemImage: app.playing ? "stop.fill" : app.ready ? "play.fill" : "arrow.right")
                        .font(.system(size: 15, weight: .bold)).foregroundStyle(navy)
                        .frame(width: 174, height: 44).background(sunset, in: RoundedRectangle(cornerRadius: 8))
                        .contentShape(Rectangle())
                }.keyboardShortcut(app.playing ? KeyboardShortcut(".", modifiers: .command) : .defaultAction)
                    .disabled(app.stopping || (app.busy && !app.playing))
            }
        }
        .buttonStyle(.plain).font(.system(size: 14, weight: .medium)).foregroundStyle(.white)
        .padding(30).padding(.top, 7).frame(width: 584, height: 514)
        .background(alignment: .topTrailing) { Horizon().frame(width: 333, height: 149) }
        .background(navy).preferredColorScheme(.dark)
        .sheet(isPresented: $app.setup) { Setup(app: app, paths: app.initialPaths) }
    }
}

@main @MainActor final class App: NSObject, NSApplicationDelegate, NSWindowDelegate {
    let launcher = Launcher()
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
        window = NSWindow(contentRect: NSRect(x: 0, y: 0, width: 584, height: 514), styleMask: [.titled, .closable, .miniaturizable, .fullSizeContentView], backing: .buffered, defer: false)
        window.title = "ScarlettMac"
        window.titleVisibility = .hidden
        window.titlebarAppearsTransparent = true
        window.appearance = NSAppearance(named: .darkAqua)
        window.isReleasedWhenClosed = false
        window.delegate = self
        let host = NSHostingView(rootView: Home(app: launcher))
        host.sizingOptions = []
        host.safeAreaRegions = []
        window.contentView = host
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
        NSApp.mainMenu = bar
        window.center()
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
    func applicationWillTerminate(_ note: Notification) { launcher.cancelCheck() }
    func windowShouldClose(_ sender: NSWindow) -> Bool { !launcher.playing && !launcher.installing }
    func applicationShouldTerminate(_ sender: NSApplication) -> NSApplication.TerminateReply {
        launcher.playing || launcher.installing ? .terminateCancel : .terminateNow
    }
    func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool { true }
}
