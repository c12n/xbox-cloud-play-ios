import SwiftUI
import UIKit
import GameController

struct ContentView: View {
    @EnvironmentObject private var model: AppModel
    @Environment(\.horizontalSizeClass) private var sizeClass
    @AppStorage("controllerNav") private var controllerNav = true
    @State private var navMonitor: Any?
    @State private var navAttached: Set<ObjectIdentifier> = []

    var body: some View {
        Group {
            if UIDevice.current.userInterfaceIdiom == .pad {
                NavigationSplitView {
                    List(AppTab.allCases, selection: Binding(
                        get: { model.tab },
                        set: { if let value = $0 { model.tab = value } }
                    )) { tab in
                        Label(tab.title, systemImage: tab.symbol).tag(tab)
                    }
                    .navigationTitle("Xbox Cloud Play")
                } detail: {
                    page(for: model.tab)
                }
            } else {
                TabView(selection: $model.tab) {
                    // Five tabs on iPhone so nothing hides under More.
                    // Settings opens from the gear on Home; iPad sidebar shows all six.
                    ForEach(AppTab.allCases.filter { $0 != .settings }) { tab in
                        page(for: tab)
                            .tabItem { Label(tab.title, systemImage: tab.symbol) }
                            .tag(tab)
                    }
                }
            }
        }
        .onAppear { installControllerNav() }
    }

    /// iGreenLight-style controller navigation: LB and RB switch tabs
    /// everywhere except the Play tab, where the game owns the pad.
    private func installControllerNav() {
        guard navMonitor == nil else { return }
        navMonitor = NotificationCenter.default.addObserver(
            forName: .GCControllerDidConnect, object: nil, queue: .main) { _ in
            Task { @MainActor in attachNavHandlers() }
        }
        attachNavHandlers()
    }

    @MainActor
    private func attachNavHandlers() {
        for controller in GCController.controllers() {
            guard let pad = controller.extendedGamepad,
                  !navAttached.contains(ObjectIdentifier(controller)) else { continue }
            navAttached.insert(ObjectIdentifier(controller))
            pad.leftShoulder.pressedChangedHandler = { _, _, pressed in
                guard pressed else { return }
                Task { @MainActor in stepTab(by: -1) }
            }
            pad.rightShoulder.pressedChangedHandler = { _, _, pressed in
                guard pressed else { return }
                Task { @MainActor in stepTab(by: 1) }
            }
        }
    }

    @MainActor
    private func stepTab(by delta: Int) {
        guard controllerNav, model.tab != .play else { return }
        let tabs = AppTab.allCases.filter { $0 != .settings }
        guard let index = tabs.firstIndex(of: model.tab) else { return }
        let next = min(max(index + delta, 0), tabs.count - 1)
        model.tab = tabs[next]
    }

    @ViewBuilder
    private func page(for tab: AppTab) -> some View {
        switch tab {
        case .home: HomeView()
        case .play: PlayView()
        case .games: GamesView()
        case .controller: ControllerView()
        case .network: NetworkView()
        case .settings: SettingsView()
        }
    }
}

struct HomeView: View {
    @AppStorage("gamePassTier") private var gamePassTier = "ultimate"
    @EnvironmentObject private var model: AppModel
    @ObservedObject private var controllers = ControllerManager.shared
    @ObservedObject private var network = NetworkManager.shared
    @State private var batteryLevel: Float = -1
    @State private var thermal = "Nominal"

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 18) {
                    hero
                    readiness
                    cloudHours
                    quickActions
                    if !model.recents.isEmpty { recents }
                    touchPicks
                    favoritesRow
                    aboutCard
                }
                .padding(18)
            }
            .background(AppBackground())
            .navigationTitle("Xbox Cloud Play")
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button { model.showSettings = true } label: {
                        Image(systemName: "gearshape.fill")
                    }
                    .accessibilityLabel("Settings")
                }
            }
            .sheet(isPresented: $model.showSettings) { SettingsView() }
            .onAppear {
                UIDevice.current.isBatteryMonitoringEnabled = true
                batteryLevel = UIDevice.current.batteryLevel
                thermal = thermalLabel(ProcessInfo.processInfo.thermalState)
            }
        }
    }

    private func thermalLabel(_ state: ProcessInfo.ThermalState) -> String {
        switch state {
        case .nominal: return "Cool"
        case .fair: return "Warm"
        case .serious: return "Hot"
        case .critical: return "Very hot"
        @unknown default: return "Unknown"
        }
    }

    private var hero: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 14) {
                IconBadge(symbol: "cloud.fill", size: 60)
                VStack(alignment: .leading, spacing: 3) {
                    Text("Play Xbox anywhere").font(.title2.bold())
                    Text("Cloud Gaming and Remote Play for iPhone and iPad")
                        .font(.subheadline).foregroundStyle(.secondary)
                }
            }
            HStack(spacing: 12) {
                Button {
                    model.launchPlay(mode: .cloud)
                } label: {
                    Label("Cloud Gaming", systemImage: "cloud.fill")
                        .font(.headline).frame(maxWidth: .infinity).padding(.vertical, 6)
                }
                .buttonStyle(.borderedProminent).tint(.xboxGreen)
                Button {
                    model.launchPlay(mode: .remote)
                } label: {
                    Label("Remote Play", systemImage: "antenna.radiowaves.left.and.right")
                        .font(.headline).frame(maxWidth: .infinity).padding(.vertical, 6)
                }
                .buttonStyle(.bordered)
            }
        }
        .padding(18)
        .glassCard(cornerRadius: 26)
    }

    private var readiness: some View {
        VStack(alignment: .leading, spacing: 12) {
            SectionHeader(title: "Ready check", symbol: "checkmark.seal.fill")
            LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 12) {
                Button { model.tab = .network } label: {
                    StatTile(symbol: network.isOnline ? "wifi" : "wifi.slash",
                             label: "Network",
                             value: network.downloadMbps.map { String(format: "%.0f Mbps", $0) } ?? network.connectionLabel,
                             detail: network.verdict.title)
                }
                .buttonStyle(.plain)
                Button { model.tab = .controller } label: {
                    StatTile(symbol: "gamecontroller.fill",
                             label: "Controller",
                             value: controllers.primary?.vendorName ?? "Touch only",
                             detail: controllers.primary == nil
                                ? "\(Catalog.touchGames.count) touch games ready"
                                : "\(ControllerManager.brand(of: controllers.primary!).rawValue) pad connected")
                }
                .buttonStyle(.plain)
                StatTile(symbol: "battery.75", label: "Device battery",
                         value: batteryLevel >= 0 ? "\(Int(batteryLevel * 100))%" : "Unknown",
                         detail: batteryLevel >= 0 && batteryLevel < 0.2 ? "Plug in before a long session." : "Streaming drains fast. A cable helps.")
                StatTile(symbol: "thermometer.medium", label: "Device heat",
                         value: thermal,
                         detail: "Hot devices throttle and stutter.")
            }
        }
    }

    private var cloudHours: some View {
        let tier = gamePassTier
        let capHours: Double? = tier == "essential" ? 5 : tier == "premium" ? 10 : tier == "ultimate" ? 15 : nil
        let usedHours = Double(model.monthPlaySeconds) / 3600
        return VStack(alignment: .leading, spacing: 8) {
            HStack {
                SectionHeader(title: "Cloud hours this month", symbol: "hourglass")
                Text(String(format: "%.1f h", usedHours)).font(.headline).monospacedDigit()
            }
            if let capHours {
                ProgressView(value: min(usedHours, capHours), total: capHours)
                    .tint(usedHours >= capHours ? .red : .xboxBright)
                Text(String(format: "Estimate for this app only, against the %.0f h %@ cap. Microsoft's count is official and includes other devices.",
                            capHours, tier.capitalized))
                    .font(.caption).foregroundStyle(.secondary)
            } else {
                Text("Estimate for this app only. Owned and free-to-play cloud time follows Microsoft's own rules.")
                    .font(.caption).foregroundStyle(.secondary)
            }
        }
        .padding(16)
        .glassCard()
    }

    private var quickActions: some View {
        VStack(alignment: .leading, spacing: 12) {
            SectionHeader(title: "Quick actions", symbol: "bolt.fill")
            LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 12) {
                quickButton("No-controller games", "hand.tap.fill") { model.tab = .games }
                quickButton("Test my controller", "dpad.fill") { model.tab = .controller }
                quickButton("Run speed test", "speedometer") { model.tab = .network }
                quickButton("Open in Safari", "safari") {
                    UIApplication.shared.open(model.playMode.url)
                }
            }
        }
    }

    private func quickButton(_ title: String, _ symbol: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            HStack(spacing: 10) {
                Image(systemName: symbol).foregroundStyle(Color.xboxBright)
                Text(title).font(.callout.bold()).multilineTextAlignment(.leading)
                Spacer()
            }
            .padding(14)
            .glassCard(cornerRadius: 16)
        }
        .buttonStyle(.plain)
    }

    private var recents: some View {
        VStack(alignment: .leading, spacing: 12) {
            SectionHeader(title: "Jump back in", symbol: "clock.arrow.circlepath")
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 12) {
                    ForEach(model.recents, id: \.self) { title in
                        if let game = Catalog.game(titled: title) {
                            Button { model.launch(game) } label: {
                                VStack(alignment: .leading, spacing: 8) {
                                    IconBadge(symbol: game.symbol, tint: game.tint, size: 42)
                                    Text(game.title).font(.callout.bold()).lineLimit(2)
                                    Label(game.touch ? "Touch" : "Controller",
                                          systemImage: game.touch ? "hand.tap.fill" : "gamecontroller.fill")
                                        .font(.caption2).foregroundStyle(.secondary)
                                }
                                .frame(width: 150, alignment: .leading)
                                .padding(14)
                                .glassCard(cornerRadius: 18)
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }
            }
        }
    }

    private var touchPicks: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                SectionHeader(title: "Touch picks", symbol: "hand.tap.fill")
                Button("See all") { model.tab = .games }.font(.callout.bold())
            }
            ForEach(Array(Catalog.touchGames.prefix(4))) { game in
                gameRow(game)
            }
        }
    }

    private var favoritesRow: some View {
        Group {
            if !model.favorites.isEmpty {
                VStack(alignment: .leading, spacing: 12) {
                    SectionHeader(title: "Favorites", symbol: "star.fill")
                    ForEach(Catalog.games.filter { model.favorites.contains($0.title) }) { game in
                        gameRow(game)
                    }
                }
            }
        }
    }

    private func gameRow(_ game: Game) -> some View {
        HStack(spacing: 12) {
            IconBadge(symbol: game.symbol, tint: game.tint, size: 46)
            VStack(alignment: .leading, spacing: 2) {
                Text(game.title).font(.headline).lineLimit(1)
                Text(game.blurb).font(.caption).foregroundStyle(.secondary).lineLimit(2)
            }
            Spacer()
            Button {
                model.launch(game)
            } label: {
                Image(systemName: "play.circle.fill").font(.title2).foregroundStyle(Color.xboxBright)
            }
            .accessibilityLabel("Play \(game.title)")
        }
        .padding(12)
        .glassCard(cornerRadius: 18)
    }

    private var aboutCard: some View {
        VStack(alignment: .leading, spacing: 8) {
            SectionHeader(title: "How this works", symbol: "info.circle.fill")
            Text("Microsoft runs cloud games on Xbox servers and streams video to you at xbox.com/play. This unofficial companion wraps that official player in a native Liquid Glass app with a touch-games catalog, controller tester and network tools. Sign-in is Microsoft's own page; this app never sees your password. A Game Pass plan with cloud gaming, an eligible owned game, or a supported free-to-play title is required.")
                .font(.callout).foregroundStyle(.secondary)
            if model.totalPlaySeconds > 0 {
                Label("Time in the player so far: \(playTimeLabel)", systemImage: "timer")
                    .font(.caption.bold())
            }
        }
        .padding(16)
        .glassCard()
    }

    private var playTimeLabel: String {
        let hours = model.totalPlaySeconds / 3600
        let minutes = (model.totalPlaySeconds % 3600) / 60
        return hours > 0 ? "\(hours) h \(minutes) m" : "\(minutes) m"
    }
}
