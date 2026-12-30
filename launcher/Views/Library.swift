import SwiftUI
import AppKit

struct Library: View {
    @ObservedObject var app: Launcher
    @State private var backups: SaveArchive?
    private var profileName: String {
        guard let profile = app.paths["profile"] else { return "New game" }
        return URL(fileURLWithPath: profile).lastPathComponent
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 19) {
                ScreenHeader(title: "Library", subtitle: "Manage your local files, progress and saved shaders.") {
                    Button { app.setup = true } label: { Label("Setup", systemImage: "folder.badge.gearshape") }
                        .playerAction(primary: true).disabled(app.busy || app.installing)
                }
                Panel {
                    Row(title: "Game", icon: "gamecontroller") {
                        Text(app.paths["game"].map { URL(fileURLWithPath: $0).lastPathComponent } ?? "Choose a game in Setup")
                            .foregroundStyle(Paint.muted).lineLimit(1).truncationMode(.middle).help(app.paths["game"] ?? "")
                        Button("Reveal") {
                            if let file = app.paths["game"] { NSWorkspace.shared.activateFileViewerSelecting([URL(fileURLWithPath: file)]) }
                        }.playerAction().disabled(app.paths["game"] == nil)
                    }
                    Rule()
                    Row(title: "Save profile", icon: "tray.and.arrow.down") {
                        Text(profileName).lineLimit(1).truncationMode(.middle).foregroundStyle(Paint.muted).help(app.paths["profile"] ?? "New game")
                        Button("Backups") {
                            app.showSaves { path in
                                do { backups = try SaveArchive(live: path) }
                                catch { app.notify(error.localizedDescription) }
                            }
                        }.playerAction().disabled(app.paths.isEmpty || app.playing || app.installing)
                        Button("Open saves") { app.showSaves() }.playerAction().disabled(app.paths.isEmpty)
                    }
                    Rule()
                    Row(title: "Session logs", icon: "text.document") {
                        Text(app.logsFolder.path).lineLimit(1).truncationMode(.middle).foregroundStyle(Paint.muted).help(app.logsFolder.path)
                        Button("Open folder") { app.openFolder(app.logsFolder) }.playerAction()
                    }
                }
                HStack(alignment: .top, spacing: 19) {
                    Panel {
                        VStack(alignment: .leading, spacing: 13) {
                            HStack {
                                Label("Shader cache", systemImage: "square.stack.3d.up").font(.system(size: 17, weight: .semibold))
                                Spacer()
                                Text(app.cacheSummary ?? "Checking…").font(.caption)
                                    .foregroundStyle(app.cacheSummary?.contains("unavailable") == true ? Paint.flame : Paint.mint)
                                    .help("Saved Metal pipeline archives for all settings in this folder. Converted shaders are counted separately by the runtime.")
                            }
                            if let start = app.shaderStart {
                                HStack {
                                    Text(app.status).fontWeight(.semibold)
                                    Spacer()
                                    if let percent = app.shaderPercent { Text("\(percent)%").fontWeight(.semibold) }
                                    Text(start, style: .timer).monospacedDigit().fixedSize()
                                }
                                if let percent = app.shaderPercent {
                                    ProgressView(value: Double(percent), total: 100).progressViewStyle(.linear)
                                } else {
                                    ProgressView().progressViewStyle(.linear)
                                }
                                Text(app.detail).fixedSize(horizontal: false, vertical: true).foregroundStyle(Paint.muted)
                            } else {
                                Text("Prepare shaders before playing to reduce stutter. The game reuses this folder and can still build new pipelines during play.")
                                    .fixedSize(horizontal: false, vertical: true).lineSpacing(2).foregroundStyle(Paint.muted)
                            }
                            Text(app.cacheFolder.path).font(.caption).foregroundStyle(Paint.muted)
                                .lineLimit(1).truncationMode(.middle).help(app.cacheFolder.path)
                            HStack {
                                Button(app.shaderStart == nil ? "Prepare shaders" : "Stop preparation") {
                                    if app.shaderStart == nil { app.start(true, prepare: true) } else { app.stop() }
                                }
                                .playerAction(primary: app.shaderStart == nil, danger: app.shaderStart != nil)
                                .disabled((app.shaderStart == nil && !app.canStart) || app.stopping)
                                Button("Open cache") { app.openFolder(app.cacheFolder) }
                                    .playerAction().disabled(app.paths.isEmpty)
                            }
                        }.padding(.vertical, 12)
                    }
                    Panel {
                        VStack(alignment: .leading, spacing: 13) {
                            Label(app.status, systemImage: app.ready ? "checkmark.circle.fill" : "info.circle")
                                .font(.system(size: 17, weight: .semibold)).foregroundStyle(app.ready ? Paint.mint : Paint.flame)
                            if app.pathsVerified { Text("Game and runtime files verified").fontWeight(.medium) }
                            Text(app.detail).fixedSize(horizontal: false, vertical: true).lineSpacing(2)
                                .foregroundStyle(Paint.muted).textSelection(.enabled)
                            HStack {
                                Button("Check again") { app.start() }.playerAction().disabled(app.busy || app.installing)
                                Button("Play guide") { openGuide() }.playerAction()
                            }
                        }.padding(.vertical, 12)
                    }.frame(width: 336)
                }
            }.pagePadding()
        }
        .sheet(item: $backups) { Backups(store: $0, profile: profileName) }
        .task(id: app.cacheFolder.path + String(app.playing)) {
            let path = app.cacheFolder
            repeat {
                let summary = await app.reader.cacheSummary(in: path)
                guard !Task.isCancelled else { break }
                app.cacheSummary = summary
                guard app.playing else { break }
                do { try await Task.sleep(for: .seconds(10)) } catch { break }
            } while !Task.isCancelled
        }
    }
}

private func openGuide() {
    guard let guide = Bundle.main.url(forResource: "Play", withExtension: "txt") else { return }
    NSWorkspace.shared.open([guide], withApplicationAt: URL(fileURLWithPath: "/System/Applications/TextEdit.app"), configuration: NSWorkspace.OpenConfiguration(), completionHandler: nil)
}

struct Setup: View {
    @ObservedObject var app: Launcher
    @State var paths: [String: String]
    @State private var confirmInstall = false
    @Environment(\.dismiss) var dismiss

    private func row(_ key: String, _ label: String, _ fallback: String = "Not selected") -> some View {
        HStack(spacing: 10) {
            Text(label).fontWeight(.medium).frame(width: 117, alignment: .leading)
            Text(paths[key] ?? fallback).truncationMode(.middle).lineLimit(1)
                .foregroundStyle(Paint.muted).help(paths[key] ?? fallback)
            Spacer(minLength: 0)
            if !["game", "source"].contains(key), paths[key] != nil {
                Button { paths[key] = nil } label: { Image(systemName: "xmark.circle.fill") }
                    .buttonStyle(.plain).foregroundStyle(Paint.muted).help("Use \(fallback.lowercased())")
                    .accessibilityLabel("Reset \(label)")
            }
            Button("Choose…") {
                let panel = NSOpenPanel()
                panel.canChooseDirectories = key != "game"
                panel.canChooseFiles = key == "game"
                panel.canCreateDirectories = ["cache", "runs"].contains(key)
                panel.message = label
                guard panel.runModal() == .OK, let url = panel.url else { return }
                if key == "source" && paths[key] != url.path {
                    paths = paths.filter { ["game", "profile", "runs", "cache"].contains($0.key) }
                }
                paths[key] = url.path
            }.accessibilityLabel("Choose \(label)")
        }.frame(height: 37)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 15) {
            HStack {
                Text("Setup").font(.title.bold())
                Spacer()
                if app.installing || app.busy { ProgressView().controlSize(.small) }
                if !app.installStatus.isEmpty {
                    Button("Install log") { NSWorkspace.shared.open(app.installLog) }
                }
                Button("Install runtime") { confirmInstall = true }.disabled(app.busy || app.installing)
                    .alert("Install runtime?", isPresented: $confirmInstall) {
                        Button("Cancel", role: .cancel) {}
                        Button("Install") {
                            app.install {
                                paths = paths.filter { ["game", "profile", "runs", "cache"].contains($0.key) }
                                paths["source"] = app.defaultRuntime.path
                            }
                        }
                    } message: {
                        Text("Requires Rosetta 2, Xcode Command Line Tools, Homebrew, 15 GiB free and Game Porting Toolkit 4.0 beta 3 or newer in Downloads. This installs dependencies through Homebrew and Rust, then builds Wine and WinMac 0.1.13 in ~/Developer/WinMac-v0113. Allow about an hour. Keep ScarlettMac open.")
                    }
            }
            if !app.installStatus.isEmpty {
                Text(app.installStatus).font(.callout).lineLimit(3).textSelection(.enabled)
            }
            Text("Select your own game files. Changing the runtime resets custom loader and bridge paths.")
                .foregroundStyle(Paint.muted).fixedSize(horizontal: false, vertical: true)
            Group {
                Panel {
                    row("source", "Runtime source")
                    row("game", "Game executable")
                    row("bridge", "Metal bridge", "Runtime default")
                }
                Panel {
                    row("profile", "Import save", "New game")
                    row("cache", "Shader cache", "Default cache")
                    row("runs", "Session logs", "Default folder")
                }
                Text("Each imported profile gets a separate local save folder. Return to the same selection to keep your progress. Changing the shader folder keeps the old cache intact.")
                    .foregroundStyle(Paint.muted).font(.callout).lineSpacing(2).fixedSize(horizontal: false, vertical: true)
                if !app.pathsVerified && !app.detail.isEmpty && app.status == "Check setup" {
                    Text(app.detail).foregroundStyle(Paint.flame).lineLimit(3).textSelection(.enabled)
                }
                HStack {
                    Button("Play guide") { openGuide() }.playerAction()
                    Spacer()
                    Button("Cancel") { dismiss() }.keyboardShortcut(.cancelAction).playerAction()
                    Button("Save and check") { app.start(save: paths) }
                        .playerAction(primary: true).keyboardShortcut(.defaultAction)
                        .disabled(paths["source"] == nil || paths["game"] == nil)
                }
            }.disabled(app.busy || app.installing)
        }.padding(24).frame(width: 628)
            .interactiveDismissDisabled(app.installing || app.busy)
    }
}
