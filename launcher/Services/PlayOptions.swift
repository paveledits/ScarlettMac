import Foundation

struct PlayOptions: Equatable {
    var controller = "auto"
    var hud = "graph"
    var scale = "balanced"
    var resolution = "720p"
    var upscaler = "temporal"
    var clock = "60"
    var intro = false
    var compatible = false
    var nativeSampling = false
    var lighterTextures = false
    var lighting = "default"
    var grace = 10
    var sharpness: Int?
    var discord = false
    var discordID = ""

    init() {}

    init(_ defaults: UserDefaults) {
        func selection(_ key: String, _ allowed: [String], _ fallback: String) -> String {
            guard let value = defaults.string(forKey: key), allowed.contains(value) else { return fallback }
            return value
        }
        controller = selection("controller", ["auto", "ps5", "ps4", "ps3", "xbox", "keyboard"], "auto")
        hud = selection("hud", ["graph", "compact", "original", "off"], "graph")
        scale = selection("renderScale", ["quality", "balanced"], "balanced")
        resolution = selection("resolution", ["720p", "936p", "1080p"], scale == "quality" ? "936p" : "720p")
        clock = selection("frameClock", ["30", "40", "60"], "60")
        lighting = selection("lighting", ["default", "compute"], "default")
        upscaler = selection("upscaler", ["temporal", "spatial"], "temporal")
        intro = defaults.bool(forKey: "autoReturn")
        compatible = defaults.bool(forKey: "compatQueue")
        nativeSampling = defaults.bool(forKey: "nativeSampling")
        lighterTextures = defaults.bool(forKey: "lighterTextures")
        grace = min(30, max(0, defaults.object(forKey: "warningGrace") as? Int ?? 10))
        if let n = defaults.object(forKey: "sharpness") as? Int, (0...100).contains(n) { sharpness = n }
        discordID = defaults.string(forKey: "discordApplicationID") ?? ""
        discord = defaults.object(forKey: "discordEnabled") as? Bool ?? !discordID.isEmpty
    }

    var validDiscordID: Bool {
        discordID.isEmpty || ((17...20).contains(discordID.count) && discordID.first != "0"
            && discordID.allSatisfy { $0.isASCII && $0.isNumber } && UInt64(discordID) != nil)
    }

    func save(to defaults: UserDefaults) {
        let values: [String: Any] = [
            "controller": controller, "hud": hud, "renderScale": scale, "resolution": resolution,
            "frameClock": clock, "lighting": lighting, "upscaler": upscaler, "autoReturn": intro,
            "compatQueue": compatible, "nativeSampling": nativeSampling, "lighterTextures": lighterTextures,
            "warningGrace": grace, "discordEnabled": discord && validDiscordID
        ]
        for (key, value) in values { defaults.set(value, forKey: key) }
        defaults.set(sharpness, forKey: "sharpness")
        if validDiscordID { defaults.set(discordID, forKey: "discordApplicationID") }
    }

    mutating func resetGraphics() {
        scale = "balanced"
        resolution = "720p"
        upscaler = "temporal"
        clock = "60"
        lighting = "default"
        nativeSampling = false
        lighterTextures = false
        sharpness = nil
    }

    var arguments: [String] {
        var result = ["--controller", controller, "--resolution", resolution, "--render-scale", scale,
                      "--hud", hud, "--frame-hz", clock, "--upscaler", upscaler, "--lighting", lighting,
                      "--warning-grace", String(grace)]
        if compatible { result.append("--compat-queue") }
        if nativeSampling { result.append("--native-sampling") }
        if lighterTextures && scale == "quality" { result.append("--lighter-textures") }
        if let sharpness { result += ["--sharpness", String(Double(sharpness) / 100)] }
        return result
    }

    var interactiveArguments: [String] {
        var result = intro ? ["--intro"] : []
        if discord && validDiscordID {
            result += discordID.isEmpty ? ["--discord"] : ["--discord-id", discordID]
        }
        return result
    }

    var inputName: String {
        switch controller {
        case "ps5", "ps4", "ps3": return controller.uppercased()
        case "xbox": return "Xbox"
        default: return controller == "auto" ? "Automatic" : "Keyboard"
        }
    }

    var displaySize: String {
        switch resolution {
        case "936p": return "1664 × 936"
        case "1080p": return "1920 × 1080"
        default: return "1280 × 720"
        }
    }
}

struct GraphicsProfile: Codable, Equatable {
    let scale: String
    let resolution: String
    let upscaler: String
    let clock: String
    let sharpness: Int?
    let nativeSampling: Bool
    let lighterTextures: Bool
    let lighting: String

    init(_ options: PlayOptions) {
        scale = options.scale
        resolution = options.resolution
        upscaler = options.upscaler
        clock = options.clock
        sharpness = options.sharpness
        nativeSampling = options.nativeSampling
        lighterTextures = options.lighterTextures && options.scale == "quality"
        lighting = options.lighting
    }

    func apply(to options: inout PlayOptions) {
        options.scale = scale
        options.resolution = resolution
        options.upscaler = upscaler
        options.clock = clock
        options.sharpness = sharpness
        options.nativeSampling = nativeSampling
        options.lighterTextures = lighterTextures
        options.lighting = lighting
    }

    static func decode(_ data: Data) -> [String: Self] {
        let saved = (try? JSONDecoder().decode([String: Self].self, from: data)) ?? [:]
        return saved.filter { name, item in
            (1...32).contains(name.count) && !name.contains(where: \.isNewline)
                && ["quality", "balanced"].contains(item.scale)
                && ["720p", "936p", "1080p"].contains(item.resolution)
                && ["spatial", "temporal"].contains(item.upscaler)
                && ["default", "compute"].contains(item.lighting)
                && ["30", "40", "60"].contains(item.clock)
                && (0...100).contains(item.sharpness ?? 0)
        }
    }
}
