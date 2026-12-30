import SwiftUI

struct SettingsPage: View {
    @ObservedObject var app: Launcher
    @State private var update = "Check GitHub for a newer release."
    @State private var checking = false

    private var hudNote: String {
        switch app.options.hud {
        case "graph": "FPS, frame time, memory and recent spikes."
        case "compact": "A small frame counter and frame time."
        case "original": "Use the runtime’s built-in counter."
        default: "Hide the in-game overlay. Session logs stay available."
        }
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                ScreenHeader(title: "Settings", subtitle: "Appearance changes take effect now. Game settings apply on your next launch.") {
                    Button("Check system") { app.start() }.playerAction().disabled(app.busy || app.installing)
                }
                HStack(alignment: .top, spacing: 20) {
                    VStack(alignment: .leading, spacing: 16) {
                        GlassPreference()
                        Panel {
                            Row(title: "Performance overlay", note: hudNote, icon: "waveform.path.ecg") {
                                Picker("In-game overlay", selection: $app.options.hud) {
                                    Text("Graph").tag("graph")
                                    Text("Compact").tag("compact")
                                    Text("Standard").tag("original")
                                    Text("Off").tag("off")
                                }.labelsHidden().tint(Paint.coral).frame(width: 124)
                            }
                            Rule()
                            Row(title: "Discord Rich Presence", note: "Share the game title, artwork and elapsed time with Discord during play.", icon: "person.2") {
                                Toggle("Discord Rich Presence", isOn: $app.options.discord).toggleStyle(.switch).labelsHidden()
                            }
                            if app.options.discord {
                                VStack(alignment: .leading, spacing: 6) {
                                    TextField("Public application ID (optional)", text: $app.options.discordID)
                                        .textFieldStyle(.roundedBorder)
                                    Text(app.options.validDiscordID ? "Leave blank to use ScarlettMac." : "Use a public ID of 17 to 20 digits. Do not enter a token.")
                                        .font(.caption).foregroundStyle(app.options.validDiscordID ? Paint.muted : Paint.flame)
                                }.padding(.leading, 35).padding(.bottom, 10)
                            }
                        }
                        Panel {
                            Row(title: "Metal compatibility mode", note: "Try the Metal 3 queue if the game freezes. This can reduce frame rate.", icon: "square.2.layers.3d") {
                                Toggle("Metal compatibility mode", isOn: $app.options.compatible).toggleStyle(.switch).labelsHidden()
                            }
                            Rule()
                            Row(title: "Memory recovery time", note: "Allow warning pressure to clear. Critical pressure always stops the game.", icon: "memorychip") {
                                Stepper(value: $app.options.grace, in: 0...30) {
                                    Text("\(app.options.grace) s").monospacedDigit().frame(minWidth: 32, alignment: .trailing)
                                }.fixedSize().accessibilityLabel("Memory recovery time in seconds")
                            }
                        }
                    }
                    VStack(alignment: .leading, spacing: 16) {
                        Panel {
                            VStack(alignment: .leading, spacing: 12) {
                                Kicker(title: "This Mac")
                                Text(Machine.hardware).font(.system(size: 17, weight: .semibold))
                                Text("macOS " + ProcessInfo.processInfo.operatingSystemVersionString)
                                    .font(.caption).foregroundStyle(Paint.muted)
                                Rule()
                                Text(app.status).fontWeight(.semibold).foregroundStyle(app.ready ? Paint.mint : Paint.flame)
                                if let c = app.capacity, !app.playing && app.pathsVerified {
                                    resource("Memory pressure", c.pressureName, c.pressure == 1)
                                    resource("Free memory", "\(c.free)% / \(c.minFree)%", c.free >= c.minFree)
                                    resource("Startup disk", String(format: "%.1f / %.1f GiB", c.disk, c.minDisk), c.disk >= c.minDisk)
                                    Text("Available / required to launch").foregroundStyle(Paint.muted).font(.caption)
                                    if c.diskShortfall > 0 {
                                        Text(String(format: "Free at least %.1f GiB more on the startup disk.", c.diskShortfall))
                                            .font(.callout).fixedSize(horizontal: false, vertical: true)
                                    }
                                    if c.pressure != 1 || c.free < c.minFree {
                                        Text("Save your work, then quit apps using a lot of memory. ScarlettMac will check again automatically.")
                                            .font(.callout).fixedSize(horizontal: false, vertical: true)
                                        if let url = NSWorkspace.shared.urlForApplication(withBundleIdentifier: "com.apple.ActivityMonitor") {
                                            Button("Open Activity Monitor") { NSWorkspace.shared.open(url) }
                                                .playerAction()
                                        }
                                    }
                                } else {
                                    Text(app.detail).font(.system(size: 13)).foregroundStyle(Paint.muted).lineSpacing(2)
                                        .fixedSize(horizontal: false, vertical: true)
                                }
                            }.padding(.vertical, 11)
                        }
                        Panel {
                            VStack(alignment: .leading, spacing: 12) {
                                Kicker(title: "Updates")
                                Text("ScarlettMac \(Machine.version)").font(.system(size: 17, weight: .semibold))
                                Text(update).foregroundStyle(Paint.muted).fixedSize(horizontal: false, vertical: true)
                                HStack(spacing: 10) {
                                    Button(checking ? "Checking…" : "Check now") { Task { await checkUpdate() } }
                                        .playerAction().disabled(checking)
                                    Link("Releases", destination: URL(string: "https://github.com/paveledits/ScarlettMac/releases")!)
                                        .foregroundStyle(Paint.coral)
                                }
                            }.padding(.vertical, 11)
                        }
                    }.frame(width: 305)
                }
            }.pagePadding()
        }
    }

    private func resource(_ label: String, _ reading: String, _ good: Bool) -> some View {
        HStack(spacing: 5) {
            Image(systemName: good ? "checkmark.circle" : "exclamationmark.triangle")
                .foregroundStyle(good ? Paint.mint : Paint.flame)
            Text(label).foregroundStyle(Paint.muted)
            Spacer(minLength: 2)
            Text(reading).monospacedDigit().foregroundStyle(good ? .primary : Paint.flame)
        }.font(.system(size: 12, weight: .medium))
    }

    private func checkUpdate() async {
        checking = true
        defer { checking = false }
        let url = URL(string: "https://api.github.com/repos/paveledits/ScarlettMac/releases/latest")!
        do {
            let session = URLSession(configuration: .ephemeral)
            defer { session.finishTasksAndInvalidate() }
            let (data, response) = try await session.data(for: URLRequest(url: url, timeoutInterval: 12))
            guard (response as? HTTPURLResponse)?.statusCode == 200,
                  let object = try JSONSerialization.jsonObject(with: data) as? [String: Any],
                  let tag = object["tag_name"] as? String,
                  tag.range(of: "^v?[0-9]+[.][0-9]+[.][0-9]+$", options: .regularExpression) != nil
            else { throw URLError(.badServerResponse) }
            let version = tag.hasPrefix("v") ? String(tag.dropFirst()) : tag
            switch version.compare(Machine.version, options: .numeric) {
            case .orderedAscending: update = "This build is newer than the latest release (\(version))."
            case .orderedDescending: update = "Version \(version) is available on GitHub."
            default: update = "You’re on the latest release."
            }
        } catch { update = "Couldn’t check GitHub. Try again or open Releases." }
    }
}
