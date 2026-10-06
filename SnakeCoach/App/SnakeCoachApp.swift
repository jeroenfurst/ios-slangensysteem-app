import SwiftUI
import SwiftData

@main
struct SnakeCoachApp: App {
    var body: some Scene {
        WindowGroup {
            HomeView()
        }
        .modelContainer(for: [Team.self, Player.self, Game.self])
    }
}
