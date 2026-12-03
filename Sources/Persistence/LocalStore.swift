import Foundation
import SwiftData

/// All data stays on this device. There is no cloud, account or network access.
/// Named LocalStore, not AppStore, to avoid clashing with StoreKit.AppStore.
enum LocalStore {
    static var schema: Schema { Schema([Team.self, Player.self, Game.self]) }

    /// Simulator test runs (CI and Xcode) start with an empty in-memory store, so a UI test
    /// never depends on data from an earlier run. Release builds never take this path.
    static var usesLocalTestStore: Bool {
        #if DEBUG && targetEnvironment(simulator)
        let environment = ProcessInfo.processInfo.environment
        return environment["SLANGENWISSEL_LOCAL_TESTS"] == "1" || environment["XCTestConfigurationFilePath"] != nil
        #else
        return false
        #endif
    }

    static func makeContainer(inMemory: Bool = usesLocalTestStore) throws -> ModelContainer {
        let configuration = ModelConfiguration(schema: schema, isStoredInMemoryOnly: inMemory)
        return try ModelContainer(for: schema, configurations: configuration)
    }
}
