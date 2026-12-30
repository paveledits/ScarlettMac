import SwiftUI
import AppKit

enum Page: String, CaseIterable {
    case home = "Home", sessions = "Sessions", graphics = "Graphics", controls = "Controls"
    case library = "Library", settings = "Settings"
}

enum Machine {
    static let version = Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "Local"
    static let hardware: String = {
        var count = 0
        let key = "machdep.cpu.brand_string"
        sysctlbyname(key, nil, &count, nil, 0)
        var buffer = [CChar](repeating: 0, count: count)
        let chip = count > 0 && sysctlbyname(key, &buffer, &count, nil, 0) == 0 ? String(cString: buffer) : "Apple silicon"
        return "\(chip)  ·  \(ProcessInfo.processInfo.physicalMemory >> 30) GB"
    }()
}

enum Paint {
    private static func color(_ light: UInt32, _ dark: UInt32) -> Color {
        Color(nsColor: NSColor(name: nil) { appearance in
            let rgb = appearance.bestMatch(from: [.darkAqua, .aqua]) == .darkAqua ? dark : light
            return NSColor(srgbRed: CGFloat(rgb >> 16) / 255, green: CGFloat((rgb >> 8) & 255) / 255,
                           blue: CGFloat(rgb & 255) / 255, alpha: 1)
        })
    }

    static let base = color(0xf6f5f8, 0x0f0f16)
    static let layer = color(0xffffff, 0x191923)
    static let line = Color.primary.opacity(0.10)
    static let muted = color(0x51505f, 0xbebdc9)
    static let coral = color(0xaa203b, 0xff9185)
    static let flame = color(0x904407, 0xffb177)
    static let lilac = color(0x6041b4, 0xbeacff)
    static let mint = color(0x08634c, 0x73e2c3)
    static let accent = color(0xb31f48, 0xd8274b)
    static let sunset = LinearGradient(colors: [Color(red: 1, green: 0.69, blue: 0.43), Color(red: 1, green: 0.38, blue: 0.50)], startPoint: .topLeading, endPoint: .bottomTrailing)
}

struct PlayerView: View {
    @ObservedObject var app: Launcher
    @Environment(\.accessibilityReduceMotion) var reduceMotion

    var body: some View {
        VStack(spacing: 0) {
            Group {
                switch app.page {
                case .home: Home(app: app)
                case .sessions: Sessions(app: app)
                case .graphics: Graphics(app: app)
                case .controls: Controls(app: app)
                case .library: Library(app: app)
                case .settings: SettingsPage(app: app)
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .id(app.page)
            .transition(.opacity)
            Footer(app: app)
        }
        .animation(reduceMotion ? nil : .easeOut(duration: 0.16), value: app.page)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background { PlayerBackdrop(home: app.page == .home).ignoresSafeArea() }
        .tint(Paint.accent)
        .sheet(isPresented: $app.setup) { Setup(app: app, paths: app.initialPaths) }
        .alert("Close the game?", isPresented: $app.confirmStop) {
            Button("Keep playing", role: .cancel) {}
            Button("Stop game", role: .destructive) { app.stop() }
        } message: { Text("Save your progress in the game first. ScarlettMac will ask the game to close and write its cache.") }
        .task {
            await app.loadSessions()
            while !Task.isCancelled {
                do { try await Task.sleep(for: .seconds(20)) } catch { break }
                if !app.busy && !app.setup && !app.installing && app.pathsVerified && (app.memoryBlocked || app.diskBlocked || app.runtimeBlocked) {
                    app.start()
                }
            }
        }
    }
}

private struct Footer: View {
    @ObservedObject var app: Launcher
    var body: some View {
        HStack(spacing: 10) {
            if !app.toast.isEmpty {
                Text(app.toast).fontWeight(.medium).foregroundStyle(.primary).lineLimit(1)
            } else {
                Image(systemName: "cpu")
                Text(Machine.hardware)
                Rectangle().fill(Paint.line).frame(width: 1, height: 12).padding(.horizontal, 4)
                Text("Direct Metal")
                if app.page != .home && app.playing {
                    Circle().fill(Paint.mint).frame(width: 6, height: 6).padding(.leading, 7)
                    Text(app.status).lineLimit(1)
                }
            }
            Spacer()
            if app.page != .home {
                if app.playing && app.page != .sessions {
                    Button("Session") { app.page = .sessions }.buttonStyle(.plain).foregroundStyle(Paint.coral)
                }
                Button(app.actionTitle) { app.act() }.buttonStyle(.plain)
                    .foregroundStyle(Paint.coral).fontWeight(.semibold)
                    .disabled(app.stopping || (app.busy && !app.playing) || app.installing)
                Rectangle().fill(Paint.line).frame(width: 1, height: 12).padding(.horizontal, 3)
            }
            Text("v\(Machine.version)").monospacedDigit()
        }
        .foregroundStyle(Paint.muted).font(.system(size: 12, weight: .medium))
        .padding(.horizontal, 37).frame(height: 39)
    }
}

struct ScreenHeader<Actions: View>: View {
    var title: String
    var subtitle: String
    @ViewBuilder var actions: Actions
    var body: some View {
        HStack(spacing: 12) {
            VStack(alignment: .leading, spacing: 5) {
                Text(title).font(.system(size: 29, weight: .bold)).tracking(-0.7)
                Text(subtitle).font(.system(size: 13)).foregroundStyle(Paint.muted).fixedSize(horizontal: false, vertical: true)
            }
            Spacer()
            actions
        }
    }
}

struct Panel<Content: View>: View {
    @ViewBuilder var content: Content
    var body: some View {
        VStack(alignment: .leading, spacing: 0) { content }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.horizontal, 19).padding(.vertical, 6)
            .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 17, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: 17, style: .continuous).stroke(Paint.line, lineWidth: 1))
    }
}

struct Row<Content: View>: View {
    var title: String
    var note: String = ""
    var icon: String = ""
    @ViewBuilder var control: Content
    var body: some View {
        HStack(spacing: 12) {
            if !icon.isEmpty {
                Image(systemName: icon).foregroundStyle(Paint.coral).font(.system(size: 16, weight: .medium)).frame(width: 22)
            }
            VStack(alignment: .leading, spacing: 3) {
                Text(title).font(.system(size: 14, weight: .semibold))
                if !note.isEmpty {
                    Text(note).foregroundStyle(Paint.muted).font(.system(size: 12)).lineSpacing(1.5)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
            Spacer(minLength: 4)
            control
        }
        .padding(.vertical, 12)
    }
}

struct Kicker: View {
    let title: String
    var body: some View {
        Text(title.uppercased()).font(.system(size: 11, weight: .bold)).tracking(1.3).foregroundStyle(Paint.muted)
    }
}

struct Rule: View {
    var body: some View { Rectangle().fill(Paint.line).frame(height: 1) }
}

extension View {
    func pagePadding() -> some View {
        self.frame(maxWidth: 1120, alignment: .topLeading).padding(.horizontal, 36)
            .padding(.top, 23).padding(.bottom, 28).frame(maxWidth: .infinity, alignment: .top)
    }
}
