import SwiftUI

struct Game: Identifiable, Hashable {
    var title: String
    var genre: String
    var touch: Bool
    var blurb: String
    var id: String { title }

    var symbol: String {
        switch genre {
        case "Action": return "bolt.fill"
        case "Adventure": return "map.fill"
        case "RPG": return "wand.and.stars"
        case "Strategy": return "crown.fill"
        case "Racing": return "car.fill"
        case "Sports": return "trophy.fill"
        case "Puzzle": return "puzzlepiece.fill"
        case "Horror": return "moon.fill"
        case "Family": return "person.3.fill"
        case "Shooter": return "scope"
        case "Platformer": return "figure.run"
        case "Story": return "book.fill"
        default: return "gamecontroller.fill"
        }
    }

    var tint: Color {
        let palette: [Color] = [.green, .teal, .blue, .purple, .orange, .pink, .indigo, .mint]
        let sum = title.unicodeScalars.reduce(0) { $0 + Int($1.value) }
        return palette[sum % palette.count]
    }
}

/// Curated starter catalog. Cloud availability and touch-control support
/// change by region, plan and date, so the live catalog at xbox.com/play
/// is always the final word. Titles below are ones Microsoft has listed
/// with Xbox touch controls, plus popular controller-first cloud games.
enum Catalog {
    static let games: [Game] = [
        // Touch controls: no controller needed
        Game(title: "Fortnite", genre: "Shooter", touch: true, blurb: "Free to play in the cloud with a Microsoft account, touch controls included."),
        Game(title: "Among Us", genre: "Family", touch: true, blurb: "Social deduction that plays perfectly with taps."),
        Game(title: "Celeste", genre: "Platformer", touch: true, blurb: "Precision platforming with a custom touch layout."),
        Game(title: "Dead Cells", genre: "Action", touch: true, blurb: "Fast roguelite action, designed touch controls."),
        Game(title: "Slay the Spire", genre: "Strategy", touch: true, blurb: "Deck-building runs made for touch."),
        Game(title: "Streets of Rage 4", genre: "Action", touch: true, blurb: "Beat 'em up with a proper touch pad layout."),
        Game(title: "Hellblade: Senua's Sacrifice", genre: "Story", touch: true, blurb: "Cinematic action with touch controls."),
        Game(title: "Tell Me Why", genre: "Story", touch: true, blurb: "Episodic story adventure, tap to explore."),
        Game(title: "Killer Instinct", genre: "Action", touch: true, blurb: "Fighting game with touch combo controls."),
        Game(title: "Guacamelee! 2", genre: "Platformer", touch: true, blurb: "Metroidvania brawling on touch."),
        Game(title: "Hotshot Racing", genre: "Racing", touch: true, blurb: "Arcade racing with a touch throttle."),
        Game(title: "New Super Lucky's Tale", genre: "Family", touch: true, blurb: "3D platformer for all ages."),
        Game(title: "UnderMine", genre: "Action", touch: true, blurb: "Roguelike dungeon crawling."),
        Game(title: "A Little to the Left", genre: "Puzzle", touch: true, blurb: "Cozy tidying puzzles, ideal on a phone."),
        Game(title: "Age of Empires II: Definitive Edition", genre: "Strategy", touch: true, blurb: "Classic RTS with touch commands."),
        Game(title: "As Dusk Falls", genre: "Story", touch: true, blurb: "Interactive crime drama."),
        Game(title: "Assassin's Creed Odyssey", genre: "RPG", touch: true, blurb: "Huge open-world RPG with touch controls."),
        Game(title: "Assassin's Creed Origins", genre: "RPG", touch: true, blurb: "Explore Egypt from your phone."),
        Game(title: "Banjo-Kazooie", genre: "Platformer", touch: true, blurb: "Rare classic, touch friendly."),
        Game(title: "Banjo-Tooie", genre: "Platformer", touch: true, blurb: "The bigger sequel, also touch ready."),
        Game(title: "Brotato", genre: "Action", touch: true, blurb: "Arena survival in short bursts."),
        Game(title: "Bugsnax", genre: "Adventure", touch: true, blurb: "Catch snack creatures on Snaktooth Island."),
        Game(title: "Cities: Skylines", genre: "Strategy", touch: true, blurb: "Build a city with touch planning tools."),
        Game(title: "Cocoon", genre: "Puzzle", touch: true, blurb: "Worlds-within-worlds puzzle adventure."),
        Game(title: "Donut County", genre: "Puzzle", touch: true, blurb: "Swallow a town with a growing hole."),
        Game(title: "Firewatch", genre: "Story", touch: true, blurb: "A summer in the Wyoming wilderness."),
        Game(title: "Frostpunk: Console Edition", genre: "Strategy", touch: true, blurb: "Survival city building in the cold."),
        Game(title: "Gears 5", genre: "Shooter", touch: true, blurb: "Flagship shooter with custom touch controls."),
        Game(title: "Human Fall Flat", genre: "Puzzle", touch: true, blurb: "Wobbly physics puzzles, solo or co-op."),
        Game(title: "Life is Strange: True Colors", genre: "Story", touch: true, blurb: "Empathy-powered mystery in Haven Springs."),
        Game(title: "OCTOPATH TRAVELER", genre: "RPG", touch: true, blurb: "Eight intertwining JRPG journeys."),
        Game(title: "Sea of Thieves", genre: "Adventure", touch: true, blurb: "Pirate sandbox with touch sailing controls."),
        Game(title: "Spelunky 2", genre: "Platformer", touch: true, blurb: "Brutal, brilliant roguelike platforming."),
        Game(title: "Unravel Two", genre: "Family", touch: true, blurb: "Yarn co-op platforming."),
        Game(title: "What Remains of Edith Finch", genre: "Story", touch: true, blurb: "A short, unforgettable family story."),
        Game(title: "Hades II", genre: "Action", touch: true, blurb: "God-like roguelike sequel."),
        Game(title: "BALL x PIT", genre: "Action", touch: true, blurb: "Base-building meets ball-fusing survival."),
        Game(title: "Bluey: The Videogame", genre: "Family", touch: true, blurb: "A gentle adventure for younger players."),
        Game(title: "Darkest Dungeon", genre: "RPG", touch: true, blurb: "Gothic party management under pressure."),
        Game(title: "The Artful Escape", genre: "Adventure", touch: true, blurb: "A psychedelic musical journey."),
        Game(title: "A Memoir Blue", genre: "Story", touch: true, blurb: "A poetic story about a swimmer and her mother."),
        Game(title: "Chinatown Detective Agency", genre: "Adventure", touch: true, blurb: "Point-and-click noir investigation."),
        Game(title: "FINAL FANTASY", genre: "RPG", touch: true, blurb: "The pixel remaster that started it all."),
        Game(title: "SOMA", genre: "Horror", touch: true, blurb: "Underwater sci-fi horror."),
        Game(title: "Telling Lies", genre: "Story", touch: true, blurb: "Search video calls to piece together a lie."),
        Game(title: "My Friend Peppa Pig", genre: "Family", touch: true, blurb: "First game for little kids."),
        Game(title: "Keeper", genre: "Adventure", touch: true, blurb: "A lighthouse walks in this Double Fine tale."),
        Game(title: "The Outer Worlds 2", genre: "RPG", touch: true, blurb: "Satirical space RPG sequel."),
        Game(title: "Dragon Age: Inquisition", genre: "RPG", touch: true, blurb: "Lead the Inquisition across Thedas."),
        Game(title: "Mass Effect Legendary Edition", genre: "RPG", touch: true, blurb: "The full Shepard trilogy remastered."),
        Game(title: "Dead Space", genre: "Horror", touch: true, blurb: "The Ishimura remake, if you dare on touch."),
        Game(title: "Plants vs. Zombies Garden Warfare 2", genre: "Shooter", touch: true, blurb: "Silly team shooter for everyone."),
        // Controller-first favourites
        Game(title: "Halo Infinite", genre: "Shooter", touch: false, blurb: "Best with a controller. Campaign and multiplayer."),
        Game(title: "Forza Horizon 6", genre: "Racing", touch: false, blurb: "Open-world festival racing. Controller recommended."),
        Game(title: "Starfield", genre: "RPG", touch: false, blurb: "Bethesda's space epic. Controller recommended."),
        Game(title: "Microsoft Flight Simulator", genre: "Adventure", touch: false, blurb: "Fly anywhere on Earth. Controller recommended."),
        Game(title: "Call of Duty: Black Ops 6", genre: "Shooter", touch: false, blurb: "Campaign, multiplayer and Zombies."),
        Game(title: "Indiana Jones and the Great Circle", genre: "Adventure", touch: false, blurb: "First-person globe-trotting adventure."),
        Game(title: "Avowed", genre: "RPG", touch: false, blurb: "Obsidian's first-person fantasy RPG."),
        Game(title: "DOOM: The Dark Ages", genre: "Shooter", touch: false, blurb: "Medieval DOOM with a shield saw."),
        Game(title: "Fable", genre: "RPG", touch: false, blurb: "Return to Albion."),
        Game(title: "Gears of War: Reloaded", genre: "Shooter", touch: false, blurb: "The original Gears, rebuilt."),
        Game(title: "EA Sports FC 26", genre: "Sports", touch: false, blurb: "Football with a controller in hand."),
        Game(title: "Madden NFL 26", genre: "Sports", touch: false, blurb: "American football, controller first."),
        Game(title: "NBA 2K26", genre: "Sports", touch: false, blurb: "Basketball, controller first."),
        Game(title: "Diablo IV", genre: "RPG", touch: false, blurb: "Sanctuary's darkest chapter."),
        Game(title: "The Elder Scrolls IV: Oblivion Remastered", genre: "RPG", touch: false, blurb: "Cyrodiil rebuilt in Unreal Engine 5."),
        Game(title: "Clair Obscur: Expedition 33", genre: "RPG", touch: false, blurb: "Turn-based RPG with real-time flair."),
        Game(title: "Persona 3 Reload", genre: "RPG", touch: false, blurb: "Stylish JRPG remake."),
        Game(title: "Vampire Survivors", genre: "Action", touch: false, blurb: "One stick, endless hordes."),
        Game(title: "Stardew Valley", genre: "Family", touch: false, blurb: "Farming, fishing and small-town life."),
        Game(title: "Minecraft", genre: "Family", touch: false, blurb: "Build anything, anywhere."),
    ]

    static var touchGames: [Game] { games.filter(\.touch) }
    static var genres: [String] { Array(Set(games.map(\.genre))).sorted() }
    static func game(titled title: String) -> Game? { games.first { $0.title == title } }
}
