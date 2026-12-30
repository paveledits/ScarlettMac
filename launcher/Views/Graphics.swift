import SwiftUI

struct Graphics: View {
    @ObservedObject var app: Launcher
    @State private var advanced = false
    @AppStorage("graphicsProfiles") private var saved = Data()
    @State private var naming = false
    @State private var name = ""
    @State private var deletion: String?

    private var profiles: [String: GraphicsProfile] { GraphicsProfile.decode(saved) }
    private var cleanName: String { name.trimmingCharacters(in: .whitespacesAndNewlines) }
    private var existingName: String? {
        profiles.keys.first { $0.localizedCaseInsensitiveCompare(cleanName) == .orderedSame }
    }

    private func store(_ profile: GraphicsProfile?, as name: String) {
        var items = profiles
        items[name] = profile
        do {
            saved = try JSONEncoder().encode(items)
            app.notify(profile == nil ? "Profile removed" : "Graphics profile saved")
        } catch { app.notify("Could not save your graphics profiles.") }
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 22) {
                ScreenHeader(title: "Graphics", subtitle: app.playing ? "Changes apply to your next launch." : "Choose the image quality and timing for your next launch.") {
                    Button("Restore defaults") { app.options.resetGraphics() }.playerAction()
                }
                HStack(alignment: .top, spacing: 20) {
                    VStack(alignment: .leading, spacing: 16) {
                        Panel {
                            Row(title: "Render preset", icon: "square.3.layers.3d") {
                                Picker("Render preset", selection: $app.options.scale) {
                                    Text("Balanced").tag("balanced")
                                    Text("Quality").tag("quality")
                                }.labelsHidden().pickerStyle(.segmented).frame(width: 191)
                            }
                            Rule()
                            Row(title: "Output size", icon: "rectangle.expand.vertical") {
                                Picker("Output size", selection: $app.options.resolution) {
                                    ForEach(["720p", "936p", "1080p"], id: \.self) { Text($0) }
                                }.labelsHidden().pickerStyle(.segmented).frame(width: 211)
                            }
                            Rule()
                            Row(title: "MetalFX", icon: "square.on.square") {
                                Picker("MetalFX upscaling", selection: $app.options.upscaler) {
                                    Text("Temporal").tag("temporal")
                                    Text("Spatial").tag("spatial")
                                }.labelsHidden().pickerStyle(.segmented).frame(width: 191)
                            }
                            Rule()
                            Row(title: "Frame clock", note: "Controls the renderer’s timing.", icon: "timer") {
                                Picker("Frame clock", selection: $app.options.clock) {
                                    ForEach(["30", "40", "60"], id: \.self) { Text("\($0) Hz").tag($0) }
                                }.labelsHidden().pickerStyle(.segmented).frame(width: 190)
                            }
                            Rule()
                            Row(title: "Sharpness", icon: "circle.lefthalf.filled") {
                                HStack(spacing: 10) {
                                    Slider(value: Binding(get: { Double(app.options.sharpness ?? 40) },
                                                          set: { app.options.sharpness = Int($0) }),
                                           in: 0...100, step: 5)
                                        .frame(width: 107).accessibilityLabel("MetalFX sharpness")
                                    Text(app.options.sharpness.map { "\($0)%" } ?? "Auto")
                                        .font(.system(size: 12, weight: .semibold, design: .monospaced)).frame(width: 38)
                                    Button { app.options.sharpness = nil } label: { Image(systemName: "arrow.counterclockwise") }
                                        .buttonStyle(.plain).help("Use preset sharpness").disabled(app.options.sharpness == nil)
                                }
                            }
                        }
                        Panel {
                            DisclosureGroup(isExpanded: $advanced) {
                                Rule()
                                Row(title: "Lighter textures", note: app.options.scale == "quality" ? "Skip one level of detail to lower memory use." : "Balanced already skips two levels.") {
                                    Toggle("Lighter textures", isOn: Binding(get: { app.options.scale == "quality" && app.options.lighterTextures },
                                                                            set: { app.options.lighterTextures = $0 }))
                                        .toggleStyle(.switch).labelsHidden().disabled(app.options.scale != "quality")
                                }
                                Rule()
                                Row(title: "Native sampling", note: "Changing the compute sampler can rebuild shaders.") {
                                    Toggle("Native sampling", isOn: $app.options.nativeSampling).toggleStyle(.switch).labelsHidden()
                                }
                                Rule()
                                Row(title: "Lighting", note: "Compute lighting is experimental and can reduce speed.") {
                                    Picker("Lighting", selection: $app.options.lighting) {
                                        Text("Default").tag("default")
                                        Text("Compute").tag("compute")
                                    }.labelsHidden().tint(Paint.coral).frame(width: 111)
                                }
                            } label: {
                                Label("Advanced graphics", systemImage: "slider.horizontal.3")
                                    .font(.system(size: 14, weight: .semibold)).padding(.vertical, 11)
                            }
                        }
                    }
                    VStack(alignment: .leading, spacing: 16) {
                        ZStack(alignment: .bottomLeading) {
                            BayArt()
                            LinearGradient(colors: [.clear, .black.opacity(0.82)], startPoint: .center, endPoint: .bottom)
                            VStack(alignment: .leading, spacing: 3) {
                                Text(app.options.displaySize).font(.system(size: 25, weight: .bold)).monospacedDigit()
                                Text("16:9  ·  \(app.options.upscaler.capitalized) MetalFX").font(.system(size: 12, weight: .medium))
                            }.foregroundStyle(.white).padding(17)
                        }.aspectRatio(16/9, contentMode: .fit).clipShape(RoundedRectangle(cornerRadius: 16))
                        VStack(alignment: .leading, spacing: 9) {
                            Kicker(title: app.options.scale == "balanced" ? "Balanced rendering" : "Quality rendering")
                            Text(app.options.scale == "balanced" ? "Uses a lower internal resolution and smaller textures. Start here for smoother movement." : "Keeps more texture detail and renders at full scale. Higher resolutions use more memory.")
                            Text(app.options.upscaler == "temporal" ? "Temporal uses previous frames to smooth edges. Try Spatial if moving objects leave trails." : "Spatial scales each frame on its own. Fine edges may shimmer in motion.")
                            Label("Frame generation is off", systemImage: "checkmark.circle")
                                .foregroundStyle(Paint.mint).fontWeight(.medium)
                        }.font(.system(size: 13)).lineSpacing(3).foregroundStyle(Paint.muted).padding(.horizontal, 4)
                            .fixedSize(horizontal: false, vertical: true)
                        savedProfiles
                    }.frame(width: 305)
                }
            }.pagePadding()
        }
        .alert("Save graphics profile", isPresented: $naming) {
            TextField("Profile name", text: $name)
            Button("Cancel", role: .cancel) {}
            Button(existingName == nil ? "Save" : "Replace") {
                store(GraphicsProfile(app.options), as: existingName ?? cleanName)
            }.disabled(!(1...32).contains(cleanName.count) || cleanName.contains(where: \.isNewline))
        } message: {
            Text("Save the current graphics settings on this Mac. Use up to 32 characters.")
        }
        .alert("Remove graphics profile?", isPresented: Binding(get: { deletion != nil }, set: { if !$0 { deletion = nil } }),
               presenting: deletion) { key in
            Button("Cancel", role: .cancel) {}
            Button("Remove", role: .destructive) { store(nil, as: key) }
        } message: { key in
            Text("Removing “\(key)” keeps your current graphics settings.")
        }
    }

    private var savedProfiles: some View {
        let items = profiles
        let names = items.keys.sorted { $0.localizedStandardCompare($1) == .orderedAscending }
        let match = names.first { items[$0] == GraphicsProfile(app.options) }
        return Panel {
            VStack(alignment: .leading, spacing: 10) {
                Kicker(title: "Graphics profiles")
                HStack(spacing: 10) {
                    if items.isEmpty {
                        Text("No saved profiles").font(.callout).foregroundStyle(Paint.muted)
                        Spacer(minLength: 0)
                    } else {
                        Menu {
                            ForEach(names, id: \.self) { key in
                                Button(key) { items[key]?.apply(to: &app.options) }
                            }
                            Divider()
                            Menu("Remove profile") {
                                ForEach(names, id: \.self) { key in Button(key) { deletion = key } }
                            }
                        } label: {
                            Text(match ?? "Load profile").lineLimit(1)
                        }
                        .tint(Paint.coral)
                        .accessibilityLabel("Load graphics profile")
                    }
                    Button { name = ""; naming = true } label: { Label("Save", systemImage: "plus") }
                        .playerAction().help("Save the current graphics settings")
                }
            }.padding(.vertical, 13)
        }
    }
}
