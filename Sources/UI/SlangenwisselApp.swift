import SwiftUI
import SwiftData

@main
struct SlangenwisselApp: App {
    private let container: ModelContainer?

    init() {
        container = try? AppStore.makeContainer()
    }

    var body: some Scene {
        WindowGroup {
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
    }
}
