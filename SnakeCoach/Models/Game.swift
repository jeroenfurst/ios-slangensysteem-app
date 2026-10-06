import Foundation
import SwiftData

enum GameStatus: String, Codable {
    case planned, active, finished
}

struct GameSnapshot: Codable {
    let selectedPlayers: [RotationPlayer]
    let orderedPlayers: [RotationPlayer]
    let rotation: Rotation
}

@Model
final class Game {
    @Attribute(.unique) var id: UUID
    var teamID: UUID
    var teamName: String
    var createdAt: Date
    @Attribute(.externalStorage) var snapshotData: Data
    var currentPeriod: Int
    var statusRaw: String

    init(team: Team, snapshot: GameSnapshot) throws {
        self.id = UUID()
        self.teamID = team.id
        self.teamName = team.name
        self.createdAt = .now
        self.snapshotData = try JSONEncoder().encode(snapshot)
        self.currentPeriod = 1
        self.statusRaw = GameStatus.planned.rawValue
    }

    var snapshot: GameSnapshot? { try? JSONDecoder().decode(GameSnapshot.self, from: snapshotData) }
    var status: GameStatus {
        get { GameStatus(rawValue: statusRaw) ?? .planned }
        set { statusRaw = newValue.rawValue }
    }
}
