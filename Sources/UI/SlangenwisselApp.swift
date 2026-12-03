import SwiftUI
import SwiftData

@main
struct SlangenwisselApp: App {
    private let container: ModelContainer?
    @State private var premium = PremiumStore()

    init() {
        container = try? LocalStore.makeContainer()
    }

    var body: some Scene {
        WindowGroup {
            Group {
                if let container {
                    HomeView()
                        .modelContainer(container)
                } else {
                    ContentUnavailableView {
                        Label("storage.failed", systemImage: "externaldrive.badge.exclamationmark")
                    } description: {
                        Text("storage.retry")
                    }
                    .brandScreen()
                }
            }
            .environment(premium)
            .task { await premium.load() }
        }
    }
}
