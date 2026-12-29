import SwiftUI

@main
struct XboxCloudPlayApp: App {
    @StateObject private var model = AppModel()
    @AppStorage("appearance") private var appearance = "dark"

    var body: some Scene {
        WindowGroup {
            ContentView()
                .environmentObject(model)
                .preferredColorScheme(appearance == "light" ? .light : appearance == "dark" ? .dark : nil)
                .tint(Color.xboxGreen)
                .onOpenURL { url in
                    // xboxcloudplay://play | games | controller | network | settings | home
                    // xboxcloudplay://remote opens Remote Play.
                    switch url.host?.lowercased() {
                    case "play": model.launchPlay(mode: .cloud)
                    case "remote": model.launchPlay(mode: .remote)
                    case "games": model.tab = .games
                    case "controller": model.tab = .controller
                    case "network": model.tab = .network
                    case "settings": model.tab = .home; model.showSettings = true
                    default: model.tab = .home
                    }
                }
        }
        .commands {
            CommandMenu("Go") {
                Button("Home") { model.tab = .home }.keyboardShortcut("1", modifiers: .command)
                Button("Play") { model.tab = .play }.keyboardShortcut("2", modifiers: .command)
                Button("Games") { model.tab = .games }.keyboardShortcut("3", modifiers: .command)
                Button("Controller") { model.tab = .controller }.keyboardShortcut("4", modifiers: .command)
                Button("Network") { model.tab = .network }.keyboardShortcut("5", modifiers: .command)
            }
        }
    }
}

enum AppTab: String, CaseIterable, Identifiable {
    case home, play, games, controller, network, settings
    var id: String { rawValue }
    var title: String {
        switch self {
        case .home: return "Home"
        case .play: return "Play"
        case .games: return "Games"
        case .controller: return "Controller"
        case .network: return "Network"
        case .settings: return "Settings"
        }
    }
    var symbol: String {
        switch self {
        case .home: return "house.fill"
        case .play: return "play.circle.fill"
        case .games: return "gamecontroller.fill"
        case .controller: return "dpad.fill"
        case .network: return "wifi"
        case .settings: return "gearshape.fill"
        }
    }
}

enum PlayMode: String, CaseIterable, Identifiable {
    case cloud, remote
    var id: String { rawValue }
    var title: String { self == .cloud ? "Cloud Gaming" : "Remote Play" }
    var symbol: String { self == .cloud ? "cloud.fill" : "antenna.radiowaves.left.and.right" }
    var url: URL {
        URL(string: self == .cloud ? "https://www.xbox.com/play" : "https://www.xbox.com/remoteplay")!
    }
    var blurb: String {
        self == .cloud
            ? "Stream from Microsoft's servers. Needs Game Pass with cloud gaming, an eligible owned game, or a supported free-to-play title."
            : "Stream from your own Xbox console at home. Needs Remote features turned on in your console settings."
    }
}

@MainActor
final class AppModel: ObservableObject {
    static weak var shared: AppModel?
    @Published var tab: AppTab = .home
    @Published var showSettings = false
    @Published var playMode: PlayMode = .cloud
    @Published var pendingGameTitle: String?
    @Published var favorites: Set<String> {
        didSet { UserDefaults.standard.set(Array(favorites), forKey: "favorites") }
    }
    @Published var recents: [String] {
        didSet { UserDefaults.standard.set(recents, forKey: "recents") }
    }
    @Published var totalPlaySeconds: Int {
        didSet { UserDefaults.standard.set(totalPlaySeconds, forKey: "totalPlaySeconds") }
    }
    /// Estimated cloud time this calendar month, for tier caps
    /// (Essential 5 h, Premium 10 h, Ultimate 15 h per Microsoft).
    /// Only counts time in this app; Microsoft's count is official.
    @Published var monthPlaySeconds: Int {
        didSet { UserDefaults.standard.set(monthPlaySeconds, forKey: "monthPlaySeconds") }
    }

    init() {
        if let raw = UserDefaults.standard.string(forKey: "initialTab"),
           let initial = AppTab(rawValue: raw) {
            tab = initial
        }
        favorites = Set(UserDefaults.standard.stringArray(forKey: "favorites") ?? [])
        recents = UserDefaults.standard.stringArray(forKey: "recents") ?? []
        totalPlaySeconds = UserDefaults.standard.integer(forKey: "totalPlaySeconds")
        let monthKey = Self.currentMonthKey()
        if UserDefaults.standard.string(forKey: "monthPlayKey") == monthKey {
            monthPlaySeconds = UserDefaults.standard.integer(forKey: "monthPlaySeconds")
        } else {
            monthPlaySeconds = 0
            UserDefaults.standard.set(monthKey, forKey: "monthPlayKey")
            UserDefaults.standard.set(0, forKey: "monthPlaySeconds")
        }
        AppModel.shared = self
    }

    private static func currentMonthKey() -> String {
        let parts = Calendar.current.dateComponents([.year, .month], from: Date())
        return "\(parts.year ?? 0)-\(parts.month ?? 0)"
    }

    func addPlaySeconds(_ seconds: Int) {
        guard seconds > 0 else { return }
        totalPlaySeconds += seconds
        let monthKey = Self.currentMonthKey()
        if UserDefaults.standard.string(forKey: "monthPlayKey") != monthKey {
            UserDefaults.standard.set(monthKey, forKey: "monthPlayKey")
            monthPlaySeconds = 0
        }
        monthPlaySeconds += seconds
    }

    func toggleFavorite(_ game: Game) {
        if favorites.contains(game.title) { favorites.remove(game.title) }
        else { favorites.insert(game.title) }
    }

    func launch(_ game: Game) {
        pendingGameTitle = game.title
        recents.removeAll { $0 == game.title }
        recents.insert(game.title, at: 0)
        recents = Array(recents.prefix(12))
        playMode = .cloud
        tab = .play
    }

    func launchPlay(mode: PlayMode) {
        playMode = mode
        tab = .play
    }
}
