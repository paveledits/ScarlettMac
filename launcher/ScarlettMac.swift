import SwiftUI
import AppKit

private let navy = Color(red: 0.044, green: 0.061, blue: 0.105)
private let coral = Color(red: 1, green: 0.43, blue: 0.33)
private let pink = Color(red: 1, green: 0.22, blue: 0.47)
private let mint = Color(red: 0.39, green: 0.94, blue: 0.79)
private let muted = Color(red: 0.65, green: 0.70, blue: 0.80)
private let sunset = LinearGradient(colors: [coral, pink], startPoint: .topLeading, endPoint: .bottomTrailing)

struct Slashes: Shape {
    func path(in rect: CGRect) -> Path {
        var p = Path()
        for x in [0.0, 0.38] {
            p.move(to: CGPoint(x: x * rect.width, y: rect.height))
            p.addLine(to: CGPoint(x: (x + 0.34) * rect.width, y: 0))
            p.addLine(to: CGPoint(x: (x + 0.62) * rect.width, y: 0))
            p.addLine(to: CGPoint(x: (x + 0.28) * rect.width, y: rect.height))
            p.closeSubpath()
        }
        return p
    }
}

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
                               with: .linearGradient(Gradient(colors: [Color.orange, coral, pink]), startPoint: CGPoint(x: 0, y: sun.minY), endPoint: CGPoint(x: 0, y: sun.maxY)))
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
                ctx.stroke(line, with: .linearGradient(Gradient(colors: [.clear, pink.opacity(0.65), mint.opacity(0.65)]), startPoint: .zero, endPoint: CGPoint(x: size.width, y: 0)), lineWidth: 0.85)
            }
        }
        .mask(LinearGradient(colors: [.clear, .white, .white], startPoint: .leading, endPoint: .trailing))
        .mask(LinearGradient(stops: [.init(color: .white, location: 0.5), .init(color: .clear, location: 1)], startPoint: .top, endPoint: .bottom))
        .accessibilityHidden(true)
    }
}

@MainActor final class Launcher: ObservableObject {
    @Published var walk = false
    @Published var hud = "graph"
    @Published var status = "Checking system"
    @Published var detail = ""
    @Published var ready = false
    @Published var busy = false
    @Published var playing = false
    @Published var stopping = false
    @Published var setup = false
    private var task: Process?
    private var runURL: URL?
    private let home = FileManager.default.homeDirectoryForCurrentUser
    var paths: [String: String] {
        let file = home.appendingPathComponent("Library/Application Support/ScarlettMac/direct-metal-v016.json")
        guard let data = try? Data(contentsOf: file) else { return [:] }
        return (try? JSONDecoder().decode([String: String].self, from: data)) ?? [:]
    }

    func openRuns() {
        let folder = runURL ?? URL(fileURLWithPath: paths["runs"] ?? home.appendingPathComponent("ScarlettMac Direct Metal Runs").path)
        if !NSWorkspace.shared.open(folder) {
            detail = "No run folder found. A new folder is created when a session starts."
        }
    }

    func cancelCheck() {
        if !playing, let task, task.isRunning { task.terminate() }
    }

    func stop() {
        guard playing, let task, task.isRunning, !stopping else { return }
        stopping = true
        status = "Stopping session"
        task.terminate()
    }

    func start(_ play: Bool = false, save: [String: String]? = nil) {
        guard !busy else { return }
        guard save != nil || !paths.isEmpty else {
            status = "Setup required"
            detail = "Choose your runtime and game in Setup."
            ready = false
            return
        }
        let process = Process()
        let pipe = Pipe()
        let script = Bundle.main.url(forResource: "scarlettmac", withExtension: "py")!
        let python = FileManager.default.isExecutableFile(atPath: "/opt/homebrew/bin/python3") ? "/opt/homebrew/bin/python3" : "/usr/bin/python3"
        process.executableURL = URL(fileURLWithPath: python)
        var args = play ? (walk ? ["--walk"] : []) : ["--check"]
        if let save {
            args = ["--save-paths"] + save.keys.sorted().flatMap { ["--" + $0, save[$0]!] }
        }
        process.arguments = ["-Bu", script.path] + args
        var env = ProcessInfo.processInfo.environment
        env["SCARLETT_HUD"] = hud
        env["PATH"] = "/opt/homebrew/bin:/usr/local/bin:/usr/bin:/bin:/usr/sbin:/sbin"
        process.environment = env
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
        status = play ? "Starting session" : "Checking system"
        detail = "Allow access to your game drive if macOS asks."
        Task {
            var last = ""
            var errorLine: String?
            var originalCounter = false
            do {
                for try await line in pipe.fileHandleForReading.bytes.lines {
                    last = line
                    if line.hasPrefix("Logs and profile: ") {
                        runURL = URL(fileURLWithPath: String(line.dropFirst("Logs and profile: ".count)))
                        status = walk ? "Timed walk running" : "Game running"
                        detail = "Open Runs to view this session’s profile and logs."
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
            ready = success || stopping
            if play {
                status = stopping ? "Session stopped" : success ? "Session finished" : "Session ended"
            } else {
                status = success ? "Ready to play" : "Check setup"
            }
            detail = errorLine ?? last
            if success, !play, let free = last.firstIndex(of: "%"), let available = last.components(separatedBy: " and ").last?.components(separatedBy: " GiB available.").first, Double(available) != nil {
                detail = "\(last[...free]) memory free    /    \(available) GiB available on the startup disk"
                if originalCounter {
                    detail = "Original counter active. Build the ScarlettMac bridge and select it in Setup to use Graph or Compact."
                }
            }
            busy = false
            playing = false
            stopping = false
            task = nil
        }
    }
}

struct Setup: View {
    @ObservedObject var app: Launcher
    @State var paths: [String: String]
    @Environment(\.dismiss) var dismiss

    func row(_ key: String, _ label: String) -> some View {
        HStack {
            Text(label).frame(width: 122, alignment: .leading)
            Text(paths[key] ?? "Not selected").truncationMode(.middle).lineLimit(1).help(paths[key] ?? "")
            Spacer()
            if (key == "profile" || key == "bridge"), paths[key] != nil {
                Button("Clear") { paths[key] = nil }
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
            Text("Setup").font(.title2.bold())
            Text("Build the runtime first. Changing its source folder resets custom runtime paths to the standard build layout.").foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true)
            row("source", "Runtime source")
            row("game", "Game executable")
            row("bridge", "Metal bridge")
            row("profile", "Profile (optional)")
            HStack {
                Button("Setup guide") { NSWorkspace.shared.open([Bundle.main.url(forResource: "DIRECT-METAL", withExtension: "md")!], withApplicationAt: URL(fileURLWithPath: "/System/Applications/TextEdit.app"), configuration: .init()) }
                Spacer()
                Button("Cancel") { dismiss() }.keyboardShortcut(.cancelAction)
                Button("Save and check") { dismiss(); app.start(save: paths) }
                    .disabled(paths["source"] == nil || paths["game"] == nil)
                    .keyboardShortcut(.defaultAction)
            }
        }.padding(24).frame(width: 540)
    }
}

struct Switcher<Value: Equatable>: View {
    @Binding var value: Value
    let choices: [(String, Value)]
    var body: some View {
        HStack(spacing: 2) {
            ForEach(choices.indices, id: \.self) { i in
                let selected = value == choices[i].1
                Button { value = choices[i].1 } label: {
                    Text(choices[i].0).font(.system(size: 13, weight: selected ? .semibold : .medium))
                        .foregroundStyle(selected ? mint : muted)
                        .frame(maxWidth: .infinity, minHeight: 24)
                        .background(selected ? mint.opacity(0.13) : .clear, in: RoundedRectangle(cornerRadius: 6))
                        .contentShape(Rectangle())
                }.accessibilityAddTraits(selected ? .isSelected : [])
            }
        }.padding(3).frame(width: 247).background(.white.opacity(0.06), in: RoundedRectangle(cornerRadius: 8))
    }
}

struct Home: View {
    @ObservedObject var app: Launcher

    var body: some View {
        VStack(spacing: 0) {
            HStack(spacing: 10) {
                Slashes().fill(sunset).frame(width: 36, height: 32)
                Text("ScarlettMac").font(.system(size: 32, weight: .bold, design: .rounded)).tracking(-1)
                Spacer()
            }
            HStack {
                Text("DIRECT METAL   /   SERIES S   /   720P").font(.system(size: 11, weight: .semibold, design: .monospaced)).tracking(1).foregroundStyle(muted)
                Spacer()
            }.padding(.top, 8)
            HStack(spacing: 8) {
                Circle().fill(app.busy ? coral : app.ready ? mint : .orange).frame(width: 8, height: 8)
                Text(app.status).font(.system(size: 15, weight: .semibold))
                Spacer()
                Button { app.start() } label: { Label("Check", systemImage: "arrow.clockwise") }
                    .disabled(app.busy).keyboardShortcut("r")
            }.padding(.top, 41)
            Text(app.detail).font(.system(size: 12)).foregroundStyle(muted)
                .frame(maxWidth: .infinity, alignment: .leading).lineLimit(2).truncationMode(.middle)
                .frame(height: 36, alignment: .topLeading).padding(.top, 5).help(app.detail).textSelection(.enabled)
            Divider()
            HStack {
                Label("Session", systemImage: "gamecontroller")
                Spacer()
                Switcher(value: $app.walk, choices: [("Interactive", false), ("Timed walk", true)]).disabled(app.busy)
            }.padding(.top, 17)
            HStack {
                Label("Performance overlay", systemImage: "waveform.path.ecg")
                Spacer()
                Switcher(value: $app.hud, choices: [("Graph", "graph"), ("Compact", "compact"), ("Off", "off")]).disabled(app.busy)
            }.padding(.vertical, 14)
            Text(app.walk ? "Automated input for 4 min 47 sec. Use a Prologue profile." : "Manual controls. No time limit.")
                .font(.system(size: 12)).foregroundStyle(muted).frame(maxWidth: .infinity, alignment: .leading)
            Spacer()
            HStack(spacing: 19) {
                Button { app.setup = true } label: { Label("Setup", systemImage: "gearshape") }.keyboardShortcut(",").disabled(app.busy)
                Button { app.openRuns() } label: { Label("Runs", systemImage: "folder") }.keyboardShortcut("o")
                Spacer()
                Button {
                    if app.playing { app.stop() }
                    else if app.paths.isEmpty { app.setup = true }
                    else if app.ready { app.start(true) }
                    else { app.start() }
                } label: {
                    Label(app.playing ? (app.stopping ? "Stopping" : "Stop session") : app.busy ? "Checking" : app.paths.isEmpty ? "Set up" : !app.ready ? "Run checks" : app.walk ? "Start walk" : "Play game",
                          systemImage: app.playing ? "stop.fill" : app.ready ? "play.fill" : "arrow.right")
                        .font(.system(size: 15, weight: .bold, design: .rounded)).foregroundStyle(.white)
                        .frame(width: 174, height: 44).background(sunset, in: RoundedRectangle(cornerRadius: 12))
                        .contentShape(Rectangle())
                }.keyboardShortcut(.defaultAction).disabled(app.stopping || (app.busy && !app.playing))
            }
        }
        .buttonStyle(.plain).font(.system(size: 14, weight: .medium)).foregroundStyle(.white)
        .padding(30).padding(.top, 19).frame(width: 584, height: 424)
        .background(alignment: .topTrailing) { Horizon().frame(width: 333, height: 149) }
        .background(navy).preferredColorScheme(.dark)
        .sheet(isPresented: $app.setup) { Setup(app: app, paths: app.paths) }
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
        window = NSWindow(contentRect: NSRect(x: 0, y: 0, width: 584, height: 424), styleMask: [.titled, .closable, .miniaturizable, .fullSizeContentView], backing: .buffered, defer: false)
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
    func windowShouldClose(_ sender: NSWindow) -> Bool { !launcher.playing }
    func applicationShouldTerminate(_ sender: NSApplication) -> NSApplication.TerminateReply {
        launcher.playing ? .terminateCancel : .terminateNow
    }
    func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool { true }
}
