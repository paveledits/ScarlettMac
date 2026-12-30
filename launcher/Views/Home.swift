import SwiftUI

struct BayArt: View {
    private static let artwork = NSImage(contentsOf: Bundle.main.url(forResource: "bay", withExtension: "png", subdirectory: "assets/brand")!)!
    var body: some View {
        GeometryReader { proxy in
            Image(nsImage: Self.artwork).resizable().aspectRatio(contentMode: .fill)
                .frame(width: proxy.size.width, height: proxy.size.height, alignment: .center)
                .clipped().accessibilityHidden(true)
        }
    }
}

struct Home: View {
    @ObservedObject var app: Launcher

    private var statusColor: Color {
        if app.stopping || app.queued || app.memoryBlocked || app.diskBlocked { return Paint.flame }
        if app.ready || app.playing { return Paint.mint }
        return app.busy ? Paint.lilac : Paint.flame
    }

    private var hint: String {
        if app.stopping { return "Waiting for ScarlettMac to close safely." }
        if app.diskBlocked, !app.playing, let state = app.capacity, state.diskShortfall > 0 {
            return String(format: "Free %.1f GiB more on the startup disk. ScarlettMac will check again automatically.", state.diskShortfall)
        }
        if app.memoryBlocked && !app.playing {
            if let state = app.capacity {
                let reason = state.pressure != 1 ? "macOS memory pressure is high." : "\(state.free)% memory free. Launch needs \(state.minFree)%."
                return reason + " Close unused apps or queue a launch for three minutes."
            }
            return app.detail
        }
        if app.queued { return app.detail }
        if let n = app.cacheFiles, app.playing {
            return n > 0 ? "\(n.formatted()) Metal cache files loaded. More shaders can compile during play." : "Building your Metal cache as you play."
        }
        if app.ready && app.status == "Ready to play" && !app.detail.contains("standard counter") { return "" }
        return app.detail
    }

    var body: some View {
        GeometryReader { proxy in
            let compact = proxy.size.height < 545
            let typeSize = min(74, min(proxy.size.width * 0.063, proxy.size.height * 0.116))
            let inset: CGFloat = compact ? 34 : 43
            VStack(spacing: 0) {
                ZStack(alignment: .leading) {
                    Color.clear
                    VStack(alignment: .leading, spacing: 0) {
                        Spacer(minLength: 10)
                        HStack(spacing: 9) {
                            Circle().fill(statusColor).frame(width: 8, height: 8)
                                .shadow(color: statusColor.opacity(0.65), radius: 5)
                            Text(app.status.uppercased()).font(.system(size: 11, weight: .bold)).tracking(1.7)
                                .foregroundStyle(.white.opacity(0.88)).lineLimit(1)
                            if app.busy && (!app.runningGame || app.status == "Loading game" || app.status == "Starting session") { ProgressView().controlSize(.mini) }
                        }.padding(.bottom, compact ? 12 : 17)
                        VStack(alignment: .leading, spacing: -typeSize * 0.18) {
                            Text("Grand Theft")
                            HStack(spacing: typeSize * 0.20) {
                                Text("Auto")
                                Text("VI").foregroundStyle(Paint.sunset)
                            }
                        }
                        .font(.system(size: typeSize, weight: .heavy)).tracking(-typeSize * 0.023)
                        .accessibilityElement(children: .ignore).accessibilityLabel("Grand Theft Auto VI")
                        .shadow(color: .black.opacity(0.14), radius: 8, y: 3)
                        .padding(.bottom, compact ? 18 : 24)
                        GlassGroup {
                            HStack(spacing: 12) {
                                Button { app.act() } label: {
                                    Label(app.actionTitle, systemImage: app.actionIcon).frame(minWidth: 111, minHeight: 28)
                                }
                                .playerAction(primary: !app.playing, danger: app.playing, large: true)
                                .disabled(app.stopping || (app.busy && !app.playing) || app.installing)
                                .help(app.canStart ? "Play using the selected settings" : app.actionTitle)
                                if app.playing {
                                    Button { app.page = .sessions } label: { Label("Session", systemImage: "waveform.path.ecg").frame(minHeight: 28) }
                                        .playerAction(large: true)
                                } else if app.pathsVerified && (app.memoryBlocked || app.diskBlocked) {
                                    Button { app.page = .settings } label: { Label("System", systemImage: "macbook").frame(minHeight: 28) }
                                        .playerAction(large: true)
                                } else if app.paths.isEmpty || (!app.ready && !app.memoryBlocked && !app.diskBlocked && !app.busy) {
                                    Button { app.page = .library } label: { Label("Library", systemImage: "folder").frame(minHeight: 28) }
                                        .playerAction(large: true)
                                } else {
                                    Button { app.page = .graphics } label: { Label("Configure", systemImage: "slider.horizontal.3").frame(minHeight: 28) }
                                        .playerAction(large: true)
                                }
                            }
                        }
                        VStack(alignment: .leading, spacing: 6) {
                            if app.shaderStart != nil {
                                HStack {
                                    if let percent = app.shaderPercent {
                                        ProgressView(value: Double(percent), total: 100).progressViewStyle(.linear)
                                        Text("\(percent)%").monospacedDigit()
                                    } else {
                                        ProgressView().progressViewStyle(.linear)
                                    }
                                    if let start = app.shaderStart { Text(start, style: .timer).monospacedDigit().fixedSize() }
                                }
                            }
                            if !hint.isEmpty {
                                Text(hint).lineSpacing(1.5).font(.system(size: 13, weight: .medium))
                                    .foregroundStyle(.white.opacity(0.80)).lineLimit(3).help(app.detail)
                                    .fixedSize(horizontal: false, vertical: true)
                            }
                        }.frame(width: min(proxy.size.width * 0.395, 425), alignment: .leading)
                            .frame(minHeight: 44, alignment: .topLeading).padding(.top, 14)
                        Spacer(minLength: 6)
                    }.padding(.leading, inset)
                }
                GlassGroup {
                    HStack(spacing: 12) {
                        quickLink("display", "Display", app.currentOptions.resolution + "  ·  " + app.currentOptions.scale.capitalized, .graphics)
                        quickLink("gamecontroller", "Input", app.currentOptions.inputName, .controls)
                        quickLink("waveform.path.ecg", "Overlay", app.currentOptions.hud.capitalized, .settings)
                        quickLink("square.stack.3d.up", "Shader cache", app.shaderStart == nil ? "Manage" : "Preparing", .library)
                    }
                }
                .padding(.horizontal, 28).padding(.bottom, 7)
            }
        }
    }

    private func quickLink(_ icon: String, _ title: String, _ value: String, _ destination: Page) -> some View {
        Button { app.page = destination } label: {
            HStack(spacing: 12) {
                Image(systemName: icon).font(.system(size: 20, weight: .medium)).foregroundStyle(Paint.coral).frame(width: 25)
                VStack(alignment: .leading, spacing: 4) {
                    Text(title).foregroundStyle(.white.opacity(0.78)).font(.system(size: 12, weight: .medium))
                    Text(value).font(.system(size: 14, weight: .semibold)).lineLimit(1).minimumScaleFactor(0.86)
                }
                Spacer(minLength: 0)
                Image(systemName: "chevron.right").font(.system(size: 11, weight: .semibold)).foregroundStyle(Paint.muted)
            }
            .padding(.horizontal, 17).frame(maxWidth: .infinity, minHeight: 76, alignment: .leading)
        }
        .buttonStyle(.plain)
        .modifier(HomeShortcut())
        .accessibilityLabel("\(title), \(value)")
        .help("Open \(destination.rawValue)")
    }
}
