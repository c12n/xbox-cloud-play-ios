import SwiftUI
import GameController

struct ControllerView: View {
    @ObservedObject private var manager = ControllerManager.shared
    @State private var guideBrand: ControllerBrand = .xbox

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 18) {
                    if let pad = manager.primary {
                        connectedCard(pad)
                        tester
                        Button {
                            manager.rumbleTest()
                        } label: {
                            Label("Test rumble", systemImage: "waveform.path")
                                .frame(maxWidth: .infinity)
                        }
                        .buttonStyle(.bordered)
                    } else {
                        noPadCard
                    }
                    pairingGuides
                    mappingCard
                    Text("Values shown are after any iOS Settings button remapping. Nintendo ZL and ZR are on/off buttons, not analog triggers, and Switch 2 controllers are not supported by iOS yet. DualSense touchpad, gyro and adaptive triggers are not read by this tester and do not reach cloud games. iOS supports Xbox Wireless, PlayStation DualShock 4 and DualSense, Nintendo Switch Pro and Joy-Con, and MFi or Backbone-style pads. The stream itself receives input through the Xbox web player; if a pad tests fine here but does nothing in a game, open the Play tab in Safari, which has the fullest gamepad support on iOS.")
                        .font(.caption).foregroundStyle(.secondary)
                }
                .padding(18)
            }
            .background(AppBackground())
            .navigationTitle("Controller")
            .onAppear { manager.setTesterActive(true) }
            .onDisappear { manager.setTesterActive(false) }
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        manager.refresh()
                    } label: { Image(systemName: "arrow.clockwise") }
                        .accessibilityLabel("Rescan controllers")
                }
            }
            .onAppear { manager.refresh() }
        }
    }

    private func connectedCard(_ pad: GCController) -> some View {
        let brand = ControllerManager.brand(of: pad)
        return VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 14) {
                IconBadge(symbol: brand.symbol, size: 56)
                VStack(alignment: .leading, spacing: 3) {
                    Text(pad.vendorName ?? "Controller").font(.title3.bold())
                    Text("\(brand.rawValue) | \(pad.productCategory)")
                        .font(.subheadline).foregroundStyle(.secondary)
                }
                Spacer()
                Label("Connected", systemImage: "checkmark.circle.fill")
                    .font(.caption.bold()).foregroundStyle(.green)
            }
            HStack(spacing: 12) {
                StatTile(symbol: "battery.75", label: "Battery",
                         value: batteryLabel(pad),
                         detail: pad.battery == nil ? "This pad does not report battery to iOS." : "Reported by the controller.")
                StatTile(symbol: "hand.tap.fill", label: "Last button",
                         value: manager.lastButton ?? "None yet",
                         detail: "Press buttons to test. Sticks and triggers move below.")
            }
            if manager.controllers.count > 1 {
                VStack(alignment: .leading, spacing: 6) {
                    Text("\(manager.controllers.count) controllers connected (up to 4 for local co-op where the game supports it). The tester follows the first one.")
                        .font(.caption).foregroundStyle(.secondary)
                    ForEach(Array(manager.controllers.enumerated()), id: \.offset) { index, extra in
                        Label("Player \(index + 1): \(extra.vendorName ?? "Controller")",
                              systemImage: ControllerManager.brand(of: extra).symbol)
                            .font(.callout)
                    }
                }
            }
        }
        .padding(16)
        .glassCard()
    }

    private func batteryLabel(_ pad: GCController) -> String {
        guard let battery = pad.battery else { return "Unknown" }
        return "\(Int((battery.batteryLevel * 100).rounded()))%"
    }

    private var noPadCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 14) {
                IconBadge(symbol: "gamecontroller.fill", tint: .gray, size: 56)
                VStack(alignment: .leading, spacing: 3) {
                    Text("No controller connected").font(.title3.bold())
                    Text("Touch games still work. Pair a pad for everything else.")
                        .font(.subheadline).foregroundStyle(.secondary)
                }
            }
            HStack(spacing: 10) {
                ForEach([ControllerBrand.xbox, .playStation, .nintendo, .mfi], id: \.rawValue) { brand in
                    VStack(spacing: 6) {
                        Image(systemName: brand.symbol).font(.title2)
                        Text(brand.rawValue).font(.caption2).multilineTextAlignment(.center)
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 10)
                    .glassCard(cornerRadius: 14)
                }
            }
            Button {
                if let url = URL(string: UIApplication.openSettingsURLString) {
                    UIApplication.shared.open(url)
                }
            } label: {
                Label("Open iOS Settings to pair", systemImage: "antenna.radiowaves.left.and.right")
                    .frame(maxWidth: .infinity)
            }
            .buttonStyle(.borderedProminent).tint(.xboxGreen)
        }
        .padding(16)
        .glassCard()
    }

    private var tester: some View {
        VStack(alignment: .leading, spacing: 14) {
            SectionHeader(title: "Live tester", symbol: "waveform.path.ecg")
            HStack(alignment: .top, spacing: 16) {
                StickView(title: "Left stick", point: manager.state.leftStick,
                          pressed: manager.state.buttons["LS"] == true)
                VStack(spacing: 10) {
                    HStack(spacing: 8) {
                        PadButton(label: "LB", on: manager.state.buttons["LB"] == true)
                        PadButton(label: "RB", on: manager.state.buttons["RB"] == true)
                    }
                    TriggerBar(label: "LT", value: manager.state.leftTrigger)
                    TriggerBar(label: "RT", value: manager.state.rightTrigger)
                    HStack(spacing: 8) {
                        PadButton(label: "View", on: manager.state.buttons["View"] == true)
                        PadButton(label: "Menu", on: manager.state.buttons["Menu"] == true)
                    }
                }
                StickView(title: "Right stick", point: manager.state.rightStick,
                          pressed: manager.state.buttons["RS"] == true)
            }
            HStack(spacing: 16) {
                VStack(spacing: 6) {
                    PadButton(label: "Up", on: manager.state.buttons["Up"] == true)
                    HStack(spacing: 6) {
                        PadButton(label: "Left", on: manager.state.buttons["Left"] == true)
                        PadButton(label: "Down", on: manager.state.buttons["Down"] == true)
                        PadButton(label: "Right", on: manager.state.buttons["Right"] == true)
                    }
                }
                Spacer()
                VStack(spacing: 6) {
                    PadButton(label: "Y", on: manager.state.buttons["Y"] == true, tint: .yellow)
                    HStack(spacing: 6) {
                        PadButton(label: "X", on: manager.state.buttons["X"] == true, tint: .blue)
                        PadButton(label: "B", on: manager.state.buttons["B"] == true, tint: .red)
                    }
                    PadButton(label: "A", on: manager.state.buttons["A"] == true, tint: .green)
                }
            }
            Text("Stick drift check: leave the sticks alone. The dots should sit in the centre circle.")
                .font(.caption).foregroundStyle(.secondary)
        }
        .padding(16)
        .glassCard()
    }

    private var pairingGuides: some View {
        VStack(alignment: .leading, spacing: 12) {
            SectionHeader(title: "Pairing guides", symbol: "antenna.radiowaves.left.and.right")
            Picker("Brand", selection: $guideBrand) {
                ForEach([ControllerBrand.xbox, .playStation, .nintendo, .mfi, .generic], id: \.rawValue) { brand in
                    Text(brand.rawValue).tag(brand)
                }
            }
            .pickerStyle(.menu)
            ForEach(Array(guideBrand.pairingSteps.enumerated()), id: \.offset) { index, step in
                HStack(alignment: .top, spacing: 10) {
                    Text("\(index + 1)")
                        .font(.caption.bold())
                        .frame(width: 22, height: 22)
                        .background(Color.xboxGreen, in: Circle())
                        .foregroundStyle(.white)
                    Text(step).font(.callout)
                    Spacer()
                }
            }
        }
        .padding(16)
        .glassCard()
    }

    private var mappingCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            SectionHeader(title: "Button map in Xbox games", symbol: "arrow.left.arrow.right")
            ForEach(mappingRows, id: \.0) { row in
                HStack {
                    Text(row.0).font(.callout)
                    Spacer()
                    Image(systemName: "arrow.right").foregroundStyle(.secondary)
                    Text(row.1).font(.callout.bold()).frame(width: 110, alignment: .trailing)
                }
                Divider().opacity(0.4)
            }
            Text("PlayStation and Nintendo pads are translated to the Xbox layout by iOS and the Xbox web player. On Nintendo pads the physical A and B positions are swapped versus Xbox labels, so trust position in menus until it feels natural.")
                .font(.caption).foregroundStyle(.secondary)
        }
        .padding(16)
        .glassCard()
    }

    private var mappingRows: [(String, String)] {
        [("PlayStation Cross / Nintendo B position", "Xbox A"),
         ("PlayStation Circle / Nintendo A position", "Xbox B"),
         ("PlayStation Square / Nintendo Y position", "Xbox X"),
         ("PlayStation Triangle / Nintendo X position", "Xbox Y"),
         ("L1 / L", "LB"),
         ("R1 / R", "RB"),
         ("L2 / ZL", "LT"),
         ("R2 / ZR", "RT"),
         ("Share / Create / Minus", "View"),
         ("Options / Plus", "Menu")]
    }
}

struct PadButton: View {
    var label: String
    var on: Bool
    var tint: Color = .xboxGreen
    var body: some View {
        Text(label)
            .font(.caption.bold())
            .padding(.horizontal, 10).padding(.vertical, 7)
            .background(on ? tint : Color.gray.opacity(0.25), in: Capsule())
            .foregroundStyle(on ? .white : .primary)
            .scaleEffect(on ? 1.08 : 1)
            .animation(.easeOut(duration: 0.08), value: on)
            .accessibilityLabel("\(label) \(on ? "pressed" : "released")")
    }
}

struct TriggerBar: View {
    var label: String
    var value: Float
    var body: some View {
        HStack(spacing: 8) {
            Text(label).font(.caption.bold()).frame(width: 26)
            ProgressView(value: Double(min(max(value, 0), 1)))
                .tint(.xboxBright)
            Text("\(Int(value * 100))%").font(.caption2.monospacedDigit()).frame(width: 38, alignment: .trailing)
        }
        .accessibilityElement(children: .combine)
        .accessibilityLabel("\(label) trigger \(Int(value * 100)) percent")
    }
}

struct StickView: View {
    var title: String
    var point: CGPoint
    var pressed: Bool
    var body: some View {
        VStack(spacing: 6) {
            ZStack {
                Circle().strokeBorder(Color.secondary.opacity(0.5), lineWidth: 2)
                Circle().strokeBorder(Color.secondary.opacity(0.3), lineWidth: 1)
                    .frame(width: 26, height: 26)
                Circle()
                    .fill(pressed ? Color.xboxBright : Color.xboxGreen)
                    .frame(width: 26, height: 26)
                    .offset(x: point.x * 34, y: -point.y * 34)
            }
            .frame(width: 92, height: 92)
            Text(title).font(.caption.bold())
            Text(String(format: "x %.2f  y %.2f", point.x, point.y))
                .font(.caption2.monospacedDigit()).foregroundStyle(.secondary)
        }
        .accessibilityElement(children: .combine)
        .accessibilityLabel("\(title), x \(String(format: "%.2f", point.x)), y \(String(format: "%.2f", point.y))\(pressed ? ", clicked" : "")")
    }
}
