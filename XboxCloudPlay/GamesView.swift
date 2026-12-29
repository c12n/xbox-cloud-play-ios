import SwiftUI

struct GamesView: View {
    @EnvironmentObject private var model: AppModel
    @State private var search = ""
    @State private var filter: Filter = .touch
    @State private var genre = "All"
    @State private var sort: Sort = .name
    @State private var selected: Game?

    enum Filter: String, CaseIterable, Identifiable {
        case touch = "No controller"
        case all = "All games"
        case controller = "Controller"
        case favorites = "Favorites"
        var id: String { rawValue }
        var symbol: String {
            switch self {
            case .touch: return "hand.tap.fill"
            case .all: return "square.grid.2x2.fill"
            case .controller: return "gamecontroller.fill"
            case .favorites: return "star.fill"
            }
        }
    }

    enum Sort: String, CaseIterable, Identifiable {
        case name = "Name"
        case genre = "Genre"
        var id: String { rawValue }
    }

    private var results: [Game] {
        var list = Catalog.games
        switch filter {
        case .touch: list = list.filter(\.touch)
        case .controller: list = list.filter { !$0.touch }
        case .favorites: list = list.filter { model.favorites.contains($0.title) }
        case .all: break
        }
        if genre != "All" { list = list.filter { $0.genre == genre } }
        if !search.isEmpty {
            list = list.filter {
                $0.title.localizedCaseInsensitiveContains(search) ||
                $0.genre.localizedCaseInsensitiveContains(search)
            }
        }
        switch sort {
        case .name: list.sort { $0.title < $1.title }
        case .genre: list.sort { ($0.genre, $0.title) < ($1.genre, $1.title) }
        }
        return list
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    header
                    filterChips
                    HStack {
                        Menu {
                            Picker("Genre", selection: $genre) {
                                Text("All genres").tag("All")
                                ForEach(Catalog.genres, id: \.self) { Text($0).tag($0) }
                            }
                        } label: {
                            Label(genre == "All" ? "All genres" : genre, systemImage: "line.3.horizontal.decrease.circle")
                        }
                        .buttonStyle(.bordered)
                        Menu {
                            Picker("Sort", selection: $sort) {
                                ForEach(Sort.allCases) { Text($0.rawValue).tag($0) }
                            }
                        } label: {
                            Label("Sort: \(sort.rawValue)", systemImage: "arrow.up.arrow.down")
                        }
                        .buttonStyle(.bordered)
                        Spacer()
                        Text("\(results.count) games").font(.caption).foregroundStyle(.secondary)
                    }
                    if results.isEmpty {
                        ContentUnavailableView("No games match", systemImage: "magnifyingglass",
                                               description: Text("Try another search, genre or filter."))
                            .padding(.top, 40)
                    } else {
                        LazyVGrid(columns: [GridItem(.adaptive(minimum: 160), spacing: 14)], spacing: 14) {
                            ForEach(results) { game in
                                GameCard(game: game,
                                         isFavorite: model.favorites.contains(game.title)) {
                                    model.toggleFavorite(game)
                                } onTap: { selected = game }
                            }
                        }
                    }
                    Text("Curated starter catalog, last updated December 28, 2026. Cloud availability and touch support change by region, plan and date. The live catalog at xbox.com/play after sign-in is the final word.")
                        .font(.caption).foregroundStyle(.secondary)
                }
                .padding(18)
            }
            .background(AppBackground())
            .navigationTitle("Games")
            .searchable(text: $search, prompt: "Search games or genres")
            .sheet(item: $selected) { game in
                GameDetail(game: game)
                    .environmentObject(model)
            }
        }
    }

    private var header: some View {
        VStack(alignment: .leading, spacing: 6) {
            Label("Play without a controller", systemImage: "hand.tap.fill")
                .font(.title2.bold())
            Text("\(Catalog.touchGames.count) games here have Xbox touch controls. Tap one, sign in, and play with on-screen controls.")
                .foregroundStyle(.secondary)
        }
    }

    private var filterChips: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 10) {
                ForEach(Filter.allCases) { item in
                    Button {
                        filter = item
                    } label: {
                        Label(item.rawValue, systemImage: item.symbol)
                            .padding(.horizontal, 12).padding(.vertical, 8)
                    }
                    .buttonStyle(.borderedProminent)
                    .tint(filter == item ? .xboxGreen : .gray.opacity(0.35))
                }
            }
        }
    }
}

struct GameCard: View {
    var game: Game
    var isFavorite: Bool
    var onFavorite: () -> Void
    var onTap: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(alignment: .top) {
                IconBadge(symbol: game.symbol, tint: game.tint, size: 46)
                Spacer()
                Button(action: onFavorite) {
                    Image(systemName: isFavorite ? "star.fill" : "star")
                        .foregroundStyle(isFavorite ? .yellow : .secondary)
                }
                .accessibilityLabel(isFavorite ? "Remove \(game.title) from favorites" : "Add \(game.title) to favorites")
            }
            Text(game.title).font(.headline).lineLimit(2).minimumScaleFactor(0.85)
            Text(game.blurb).font(.caption).foregroundStyle(.secondary).lineLimit(3)
            HStack(spacing: 6) {
                Label(game.genre, systemImage: "tag.fill")
                Spacer()
                if game.touch {
                    Label("Touch", systemImage: "hand.tap.fill").foregroundStyle(.green)
                } else {
                    Label("Pad", systemImage: "gamecontroller.fill").foregroundStyle(.orange)
                }
            }
            .font(.caption2.bold())
        }
        .padding(14)
        .frame(maxWidth: .infinity, minHeight: 178, alignment: .topLeading)
        .glassCard(cornerRadius: 20)
        .contentShape(Rectangle())
        .onTapGesture(perform: onTap)
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(.isButton)
        .accessibilityHint("Opens game details and play options")
    }
}

struct GameDetail: View {
    @EnvironmentObject private var model: AppModel
    @Environment(\.dismiss) private var dismiss
    var game: Game

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 18) {
                    HStack(spacing: 14) {
                        IconBadge(symbol: game.symbol, tint: game.tint, size: 68)
                        VStack(alignment: .leading, spacing: 4) {
                            Text(game.title).font(.title2.bold())
                            Label(game.genre, systemImage: "tag.fill")
                                .font(.subheadline).foregroundStyle(.secondary)
                        }
                    }
                    Text(game.blurb).foregroundStyle(.secondary)
                    HStack(spacing: 12) {
                        StatTile(symbol: game.touch ? "hand.tap.fill" : "gamecontroller.fill",
                                 label: "Controls",
                                 value: game.touch ? "Touch ready" : "Controller",
                                 detail: game.touch ? "No controller needed. On-screen Xbox touch controls."
                                                    : "Pair a pad in the Controller tab first.")
                        StatTile(symbol: "cloud.fill", label: "Where it runs",
                                 value: "Xbox servers",
                                 detail: "Streamed video. Nothing installs on this device.")
                    }
                    Button {
                        dismiss()
                        model.launch(game)
                    } label: {
                        Label("Play in Cloud Gaming", systemImage: "play.fill")
                            .font(.headline).frame(maxWidth: .infinity).padding(.vertical, 6)
                    }
                    .buttonStyle(.borderedProminent).tint(.xboxGreen)
                    Button {
                        model.toggleFavorite(game)
                    } label: {
                        Label(model.favorites.contains(game.title) ? "Remove from favorites" : "Add to favorites",
                              systemImage: model.favorites.contains(game.title) ? "star.slash" : "star")
                            .frame(maxWidth: .infinity)
                    }
                    .buttonStyle(.bordered)
                    Text("After sign-in, search the cloud catalog for \(game.title). Availability depends on your region, plan and whether you own the game.")
                        .font(.caption).foregroundStyle(.secondary)
                }
                .padding(20)
            }
            .background(AppBackground())
            .navigationTitle("Game")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Done") { dismiss() }
                }
            }
        }
    }
}
