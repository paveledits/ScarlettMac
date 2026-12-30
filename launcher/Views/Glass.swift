import SwiftUI

struct GlassGroup<Content: View>: View {
    @ViewBuilder var content: Content

    var body: some View {
        #if compiler(>=6.2)
        if #available(macOS 26, *) {
            GlassEffectContainer(spacing: 6) { content }
        } else {
            content
        }
        #else
        content
        #endif
    }
}

enum HomeGlass: String, CaseIterable {
    case clear = "Clear"
    case regular = "Regular"
}

struct GlassPreference: View {
    @AppStorage("homeGlass") private var choice = HomeGlass.clear
    @Environment(\.accessibilityReduceTransparency) private var opaque
    @Environment(\.colorSchemeContrast) private var contrast

    private var explanation: String {
        if opaque { return "Reduce Transparency keeps Home shortcuts opaque." }
        if contrast == .increased { return "Increase Contrast keeps Home shortcuts on Regular." }
        return "Choose how much artwork shows through the Home shortcuts."
    }

    var body: some View {
        #if compiler(>=6.2)
        if #available(macOS 26, *) {
            Panel {
                Row(title: "Liquid Glass", note: explanation, icon: "circle.lefthalf.filled") {
                    Picker("Home shortcut glass", selection: contrast == .increased ? .constant(.regular) : $choice) {
                        ForEach(HomeGlass.allCases, id: \.self) { style in
                            Text(style.rawValue).tag(style)
                        }
                    }.labelsHidden().pickerStyle(.segmented).frame(width: 166)
                        .disabled(opaque || contrast == .increased)
                }
            }
        }
        #else
        EmptyView()
        #endif
    }
}

struct HomeShortcut: ViewModifier {
    @AppStorage("homeGlass") private var choice = HomeGlass.clear
    @Environment(\.accessibilityReduceTransparency) private var opaque
    @Environment(\.colorSchemeContrast) private var contrast
    private let shape = RoundedRectangle(cornerRadius: 25, style: .continuous)

    func body(content: Content) -> some View {
        let button = content.contentShape(shape)
        if opaque {
            button.background(Paint.layer, in: shape)
        } else {
            #if compiler(>=6.2)
            if #available(macOS 26, *) {
                let clear = choice == .clear && contrast != .increased
                button.glassEffect((clear ? Glass.clear : Glass.regular).interactive(), in: shape)
            } else {
                button.background(.regularMaterial, in: shape)
            }
            #else
            button.background(.regularMaterial, in: shape)
            #endif
        }
    }
}

extension View {
    @ViewBuilder func playerAction(primary: Bool = false, danger: Bool = false, large: Bool = false) -> some View {
        let button = self
            .font(.system(size: large ? 15 : 13, weight: primary ? .bold : .semibold))
            .buttonBorderShape(.capsule)
            .controlSize(large ? .extraLarge : .large)
        #if compiler(>=6.2)
        if #available(macOS 26, *) {
            if primary {
                button.buttonStyle(.glassProminent).tint(Paint.accent)
            } else {
                button.buttonStyle(.glass).tint(danger ? Paint.coral : nil)
            }
        } else {
            button.classicAction(primary: primary, danger: danger)
        }
        #else
        button.classicAction(primary: primary, danger: danger)
        #endif
    }

    @ViewBuilder private func classicAction(primary: Bool, danger: Bool) -> some View {
        if primary {
            buttonStyle(.borderedProminent).tint(Paint.accent)
        } else {
            buttonStyle(.bordered).tint(danger ? Paint.coral : nil)
        }
    }
}

struct PlayerBackdrop: View {
    let home: Bool
    @Environment(\.colorScheme) private var scheme
    @Environment(\.accessibilityReduceTransparency) private var opaque

    var body: some View {
        ZStack {
            Paint.base
            if home {
                BayArt()
                LinearGradient(stops: [
                    .init(color: Paint.base.opacity(0.90), location: 0),
                    .init(color: Paint.base.opacity(0.60), location: 0.30),
                    .init(color: .clear, location: 0.64)
                ], startPoint: .leading, endPoint: .trailing)
                LinearGradient(stops: [
                    .init(color: Paint.base.opacity(0.35), location: 0),
                    .init(color: .clear, location: 0.29),
                    .init(color: .clear, location: 0.63),
                    .init(color: Paint.base.opacity(0.62), location: 0.90),
                    .init(color: Paint.base.opacity(0.94), location: 1)
                ], startPoint: .top, endPoint: .bottom)
            } else if !opaque {
                BayArt().blur(radius: 23, opaque: true).opacity(scheme == .dark ? 0.42 : 0.20)
                LinearGradient(colors: [Paint.base.opacity(0.12), Paint.base.opacity(0.78)],
                               startPoint: .topTrailing, endPoint: .bottomLeading)
            }
        }
        .clipped().allowsHitTesting(false).accessibilityHidden(true)
    }
}
