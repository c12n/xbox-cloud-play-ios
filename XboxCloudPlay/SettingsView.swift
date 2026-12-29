import SwiftUI
import WebKit

struct SettingsView: View {
    @EnvironmentObject private var model: AppModel
    @AppStorage("appearance") private var appearance = "dark"
    @AppStorage("keepAwake") private var keepAwake = true
    @AppStorage("autoLandscape") private var autoLandscape = true
    @AppStorage("desktopUA") private var desktopUA = false
    @AppStorage("betterXCloud") private var betterXCloud = true
    @AppStorage("gamePassTier") private var gamePassTier = "ultimate"
    @AppStorage("controllerNav") private var controllerNav = true
    @State private var confirmClear = false
    @State private var cleared = false
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    Picker(selection: $appearance) {
                        Label("Dark", systemImage: "moon.fill").tag("dark")
                        Label("Light", systemImage: "sun.max.fill").tag("light")
                        Label("System", systemImage: "iphone").tag("system")
                    } label: {
                        Label("Appearance", systemImage: "paintpalette.fill")
                    }
                } header: {
                    Label("Look", systemImage: "eye.fill")
                }

                Section {
                    Toggle(isOn: $keepAwake) {
                        Label("Keep screen awake while playing", systemImage: "sun.max.fill")
                    }
                    Toggle(isOn: $autoLandscape) {
                        Label("Rotate to landscape on start", systemImage: "rectangle.landscape.rotate")
                    }
                    Toggle(isOn: $desktopUA) {
                        Label("Desktop browser identity", systemImage: "desktopcomputer")
                    }
                    Toggle(isOn: $betterXCloud) {
                        Label("Better xCloud enhancements", systemImage: "wand.and.stars")
                    }
                    Text("Bundled Better xCloud userscript by redphx (MIT): 1080p and HQ stream options, touch controls for all games, stream stats, screenshots and volume boost inside the player. Applies next time the Play tab loads; turn it off if Microsoft's player changes and breaks.")
                        .font(.caption).foregroundStyle(.secondary)
                    Toggle(isOn: $controllerNav) {
                        Label("Controller switches tabs (LB and RB)", systemImage: "gamecontroller.fill")
                    }
                    Text("Desktop identity can unlock the full-size player layout on iPad. It applies the next time the Play tab loads. If sign-in misbehaves, turn it off.")
                        .font(.caption).foregroundStyle(.secondary)
                } header: {
                    Label("Player", systemImage: "play.rectangle.fill")
                }

                Section {
                    Picker(selection: $gamePassTier) {
                        Label("Essential (5 h cloud)", systemImage: "1.circle").tag("essential")
                        Label("Premium (10 h cloud)", systemImage: "2.circle").tag("premium")
                        Label("Ultimate (15 h cloud)", systemImage: "3.circle").tag("ultimate")
                        Label("Owned games or free to play", systemImage: "infinity.circle").tag("none")
                    } label: {
                        Label("Game Pass tier", systemImage: "crown.fill")
                    }
                    Text("Used only for the cloud-hours estimate on Home. Microsoft's own count is the official one, and play on other devices is not included.")
                        .font(.caption).foregroundStyle(.secondary)
                } header: {
                    Label("Subscription", systemImage: "creditcard.fill")
                }

                Section {
                    ShareLink(item: DiagnosticsReport.make()) {
                        Label("Share diagnostics report", systemImage: "stethoscope")
                    }
                    Text("Device, network, controller and settings summary for troubleshooting. No passwords, tokens or account details.")
                        .font(.caption).foregroundStyle(.secondary)
                    Button(role: .destructive) {
                        confirmClear = true
                    } label: {
                        Label("Sign out and clear web data", systemImage: "person.crop.circle.badge.xmark")
                    }
                    if cleared {
                        Label("Web data cleared. Next play will ask you to sign in again.",
                              systemImage: "checkmark.circle.fill")
                            .font(.caption).foregroundStyle(.green)
                    }
                    Button {
                        model.recents = []
                    } label: {
                        Label("Clear Jump back in list", systemImage: "clock.badge.xmark")
                    }
                    Button {
                        NetworkManager.shared.clearHistory()
                    } label: {
                        Label("Clear speed history", systemImage: "chart.line.downtrend.xyaxis")
                    }
                } header: {
                    Label("Data", systemImage: "externaldrive.fill")
                } footer: {
                    Text("Favorites, recents and speed history live only on this device. Microsoft sign-in cookies live in the web view's own storage until you clear them here.")
                }

                Section {
                    LabeledContent {
                        Text("1.0.0")
                    } label: {
                        Label("Version", systemImage: "number.circle.fill")
                    }
                    Link(destination: URL(string: "https://github.com/c12n/xbox-cloud-play-ios")!) {
                        Label("Source code on GitHub", systemImage: "chevron.left.forwardslash.chevron.right")
                    }
                    Link(destination: URL(string: "https://www.xbox.com/play")!) {
                        Label("Xbox Cloud Gaming in Safari", systemImage: "safari")
                    }
                    Link(destination: URL(string: "https://github.com/redphx/better-xcloud")!) {
                        Label("Better xCloud by redphx (MIT)", systemImage: "wand.and.stars")
                    }
                    Link(destination: URL(string: "https://github.com/andreencar/iGreenLight")!) {
                        Label("iGreenLight native client (feature inspiration)", systemImage: "bolt.fill")
                    }
                    NavigationLink {
                        ScrollView {
                            Text(Self.acknowledgements)
                                .font(.caption.monospaced())
                                .frame(maxWidth: .infinity, alignment: .leading)
                                .padding()
                        }
                        .navigationTitle("Acknowledgements")
                    } label: {
                        Label("Acknowledgements and licenses", systemImage: "doc.text.fill")
                    }
                    Link(destination: URL(string: "https://www.xbox.com/cloud-gaming")!) {
                        Label("About cloud gaming and plans", systemImage: "cloud.fill")
                    }
                } header: {
                    Label("About", systemImage: "info.circle.fill")
                } footer: {
                    Text("Unofficial companion app. Not affiliated with or endorsed by Microsoft. Xbox, Xbox Cloud Gaming and game titles are trademarks of Microsoft and their respective owners. Streaming requires an eligible Microsoft account, plan or owned game, and a supported region.")
                }
            }
            .scrollContentBackground(.hidden)
            .background(AppBackground())
            .navigationTitle("Settings")
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { dismiss() }
                }
            }
            .confirmationDialog("Sign out and clear web data?",
                                isPresented: $confirmClear, titleVisibility: .visible) {
                Button("Clear everything", role: .destructive) {
                    Task {
                        await WebController.shared.clearSignIn()
                        cleared = true
                    }
                }
                Button("Cancel", role: .cancel) {}
            } message: {
                Text("This removes Microsoft sign-in cookies and cached player data from this app. Your favorites and settings stay.")
            }
        }
    }
    static let acknowledgements = """
    Better xCloud userscript v6.7.13 by redphx, bundled unmodified.
    MIT License. Copyright (c) 2023 redphx, Copyright (c) 2023 Advanced
    Micro Devices, Inc., Copyright (c) 2020 Phosphor Icons.

    Permission is hereby granted, free of charge, to any person obtaining
    a copy of this software and associated documentation files, to deal in
    the Software without restriction, including without limitation the
    rights to use, copy, modify, merge, publish, distribute, sublicense,
    and/or sell copies of the Software, subject to including the above
    copyright notice and this permission notice in all copies or
    substantial portions of the Software. The Software is provided "as is",
    without warranty of any kind.

    Feature inspiration: Better-xCloud-iOS by defa1lt (no code used) and
    iGreenLight by andreencar, MIT (no code used). Full credits in the
    repository CREDITS.md.
    """
}

/// Plain-text troubleshooting summary, inspired by iGreenLight's
/// diagnostics recorder. Contains no credentials or account data.
enum DiagnosticsReport {
    @MainActor
    static func make() -> String {
        let network = NetworkManager.shared
        let pads = ControllerManager.shared.controllers
        var lines: [String] = []
        lines.append("Xbox Cloud Play diagnostics")
        lines.append("App: 1.0.0 (com.c12n.xboxcloudplay)")
        lines.append("Device: \(UIDevice.current.model), \(UIDevice.current.systemName) \(UIDevice.current.systemVersion)")
        lines.append("Network: \(network.connectionLabel), online=\(network.isOnline), expensive=\(network.isExpensive), constrained=\(network.isConstrained)")
        if let mbps = network.downloadMbps { lines.append(String(format: "Download: %.1f Mbps", mbps)) }
        if let ping = network.pingMs { lines.append("Response: \(Int(ping.rounded())) ms, jitter \(Int((network.jitterMs ?? 0).rounded())) ms") }
        if pads.isEmpty {
            lines.append("Controllers: none connected")
        } else {
            for pad in pads {
                let battery = pad.battery.map { "\(Int(($0.batteryLevel * 100).rounded()))%" } ?? "unknown"
                lines.append("Controller: \(pad.vendorName ?? "unknown") (\(ControllerManager.brand(of: pad).rawValue)), battery \(battery)")
            }
        }
        lines.append("Better xCloud: \(UserDefaults.standard.object(forKey: "betterXCloud") as? Bool ?? true)")
        lines.append("Desktop UA: \(UserDefaults.standard.bool(forKey: "desktopUA"))")
        lines.append("Low Power Mode: \(ProcessInfo.processInfo.isLowPowerModeEnabled)")
        lines.append("Thermal: \(ProcessInfo.processInfo.thermalState.rawValue)")
        return lines.joined(separator: "\n")
    }
}
