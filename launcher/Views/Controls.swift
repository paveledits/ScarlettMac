import SwiftUI
import GameController

struct Controls: View {
    @ObservedObject var app: Launcher
    @State private var devices: [GCController] = GCController.controllers()
    private let profiles = [("Auto", "auto"), ("Xbox", "xbox"), ("PS5", "ps5"), ("PS4", "ps4"), ("PS3", "ps3"), ("Keyboard", "keyboard")]
    private let mapping = [
        ["Move", "W A S D", "Left stick", "Left stick"],
        ["Camera", "I J K L", "Right stick", "Right stick"],
        ["Confirm / Back", "Return / Delete", "A / B", "Cross / Circle"],
        ["Navigate", "Arrow keys", "D-pad", "D-pad"],
        ["Actions", "X / Y", "X / Y", "Square / Triangle"],
        ["Shoulders", "Q / E", "LB / RB", "L1 / R1"],
        ["Triggers", "Z / C", "LT / RT", "L2 / R2"],
        ["Stick clicks", "F / H", "LS / RS", "L3 / R3"],
        ["Menu", "Escape", "Menu", "Options / Start"],
        ["View", "Tab", "View", "Share / Create"]
    ]

    private var note: String {
        switch app.options.controller {
        case "keyboard": "Use the keyboard and ignore connected controllers."
        case "ps3": "DualShock 3 over USB is experimental. This mode enables SDL in the runtime."
        case "ps4", "ps5": "Connect over USB or Bluetooth before launch. This profile can change the input driver in the runtime."
        case "xbox": "Connect your Xbox controller before launch to use Xbox button prompts."
        default: "Keep the current input driver. Choose a specific profile if the prompts look wrong."
        }
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 19) {
                ScreenHeader(title: "Controls", subtitle: app.playing ? "Profile changes apply to your next launch." : "Choose the input profile to use when you start the game.") {
                    Picker("Input profile", selection: $app.options.controller) {
                        ForEach(profiles, id: \.1) { entry in Text(entry.0).tag(entry.1) }
                    }.pickerStyle(.segmented).labelsHidden().frame(width: 389)
                }
                HStack(alignment: .top, spacing: 20) {
                    Panel {
                        keyRow(["Action", "Keyboard", "Xbox", "PlayStation"], title: true)
                        ForEach(mapping, id: \.self) { values in
                            Rule()
                            keyRow(values)
                        }
                    }
                    VStack(alignment: .leading, spacing: 15) {
                        Panel {
                            VStack(alignment: .leading, spacing: 11) {
                                HStack {
                                    Image(systemName: "gamecontroller.fill").font(.title2).foregroundStyle(Paint.coral)
                                    Text(app.options.inputName).font(.system(size: 17, weight: .semibold))
                                    Spacer()
                                }
                                Text(note).lineSpacing(2).foregroundStyle(Paint.muted).fixedSize(horizontal: false, vertical: true)
                                Rule()
                                if devices.isEmpty {
                                    Text("No controller detected by macOS").font(.system(size: 12, weight: .medium))
                                }
                                ForEach(devices, id: \.self) { device in
                                    VStack(alignment: .leading) {
                                        Label(device.vendorName ?? "Gamepad", systemImage: "checkmark.circle.fill")
                                            .foregroundStyle(Paint.mint)
                                        if let pad = device.extendedGamepad { PadMonitor(pad: pad) }
                                    }
                                }
                            }.padding(.vertical, 11)
                        }
                        Panel {
                            Row(title: "Auto Return", note: "Send seven confirmations during the first 146 seconds. Leave off to choose an account.") {
                                Toggle("Auto Return", isOn: $app.options.intro).labelsHidden().toggleStyle(.switch)
                            }
                        }
                        VStack(alignment: .leading, spacing: 7) {
                            Kicker(title: "Mouse capture")
                            Text("Click inside the game to capture. Press F6 to toggle or Option + Escape to release.")
                                .foregroundStyle(Paint.muted).lineSpacing(2).fixedSize(horizontal: false, vertical: true)
                        }.padding(.horizontal, 4)
                    }.frame(width: 274)
                }
            }.pagePadding()
        }
        .onReceive(NotificationCenter.default.publisher(for: .GCControllerDidConnect)) { _ in devices = GCController.controllers() }
        .onReceive(NotificationCenter.default.publisher(for: .GCControllerDidDisconnect)) { _ in devices = GCController.controllers() }
    }

    private func keyRow(_ values: [String], title: Bool = false) -> some View {
        let active = ["ps3", "ps4", "ps5"].contains(app.options.controller) ? 3 : app.options.controller == "xbox" ? 2 : 1
        return HStack(spacing: 5) {
            ForEach(values.indices, id: \.self) { index in
                Text(values[index]).font(.system(size: title ? 12 : 13, weight: title || index == 0 ? .semibold : .regular))
                    .foregroundStyle(index == active ? Paint.coral : title || index != 0 ? Paint.muted : .primary)
                    .frame(maxWidth: .infinity, alignment: .leading).lineLimit(1).minimumScaleFactor(0.82)
            }
        }.frame(height: title ? 41 : 36)
    }
}

private struct PadMonitor: View {
    let pad: GCExtendedGamepad
    var body: some View {
        TimelineView(.periodic(from: .now, by: 0.1)) { _ in
            HStack(spacing: 10) {
                stick(pad.leftThumbstick)
                stick(pad.rightThumbstick)
                ForEach([pad.buttonA, pad.buttonB, pad.buttonX, pad.buttonY], id: \.self) { button in
                    Circle().fill(button.isPressed ? Paint.mint : Color.primary.opacity(0.15)).frame(width: 12, height: 12)
                }
            }
        }.accessibilityLabel("Live macOS stick and face button input")
    }

    private func stick(_ input: GCControllerDirectionPad) -> some View {
        Circle().stroke(Paint.muted).frame(width: 30, height: 30)
            .overlay(Circle().fill(Paint.coral).frame(width: 6, height: 6)
                .offset(x: CGFloat(input.xAxis.value) * 12, y: -CGFloat(input.yAxis.value) * 12))
    }
}
