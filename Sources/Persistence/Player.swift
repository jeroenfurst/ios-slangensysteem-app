import Foundation
import SwiftData

@Model
final class Player {
    @Attribute(.unique) var id: UUID
    var teamID: UUID
    var name: String
    var jerseyNumber: String?
    var defaultOrder: Int
    var isActive: Bool
    /// Premium: 1-5 stars, nil = not set (counts as average). Added after the first release.
    var skill: Int? = nil

    init(teamID: UUID, name: String, jerseyNumber: String? = nil, defaultOrder: Int) {
        self.id = UUID()
        self.teamID = teamID
        self.name = name
        self.jerseyNumber = jerseyNumber
        self.defaultOrder = defaultOrder
        self.isActive = true
    }

    var rotationPlayer: RotationPlayer {
        RotationPlayer(id: id, name: name, jerseyNumber: jerseyNumber, skill: skill)
    }
}
