import Foundation
import SwiftData

enum GameStatus: String, Codable {
    case planned, active, finished
}

/// Names and rotation as they were when the game was created. Later team edits never change it.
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
    // Added after the first build: optional so SwiftData migrates existing stores lightweight.
    var reviewStars: Int? = nil
    var reviewNote: String? = nil
    var reviewedAt: Date? = nil
    var opponent: String? = nil
    var scheduledAt: Date? = nil
    var substitutionsData: Data? = nil
    var strategyRaw: String? = nil

    init(team: Team, snapshot: GameSnapshot, opponent: String? = nil, scheduledAt: Date? = nil) throws {
        self.id = UUID()
        self.teamID = team.id
        self.teamName = team.name
        self.createdAt = .now
        self.snapshotData = try JSONEncoder().encode(snapshot)
        self.currentPeriod = 1
        self.statusRaw = GameStatus.planned.rawValue
        self.opponent = Game.normalized(opponent)
        self.scheduledAt = scheduledAt
    }

    static func normalized(_ opponent: String?) -> String? {
        let trimmed = opponent?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        return trimmed.isEmpty ? nil : trimmed
    }

    /// Date shown in lists: the planned match time, or when the schedule was made.
    var displayDate: Date { scheduledAt ?? createdAt }

    var substitutions: [InjurySubstitution] {
        get { substitutionsData.flatMap { try? JSONDecoder().decode([InjurySubstitution].self, from: $0) } ?? [] }
        set { substitutionsData = newValue.isEmpty ? nil : try? JSONEncoder().encode(newValue) }
    }

    var snapshot: GameSnapshot? { try? JSONDecoder().decode(GameSnapshot.self, from: snapshotData) }

    var status: GameStatus {
        get { GameStatus(rawValue: statusRaw) ?? .planned }
        set { statusRaw = newValue.rawValue }
    }

    /// How the order was made; nil for games from before strategies existed.
    var strategy: LineupStrategy {
        get { strategyRaw.flatMap(LineupStrategy.init(rawValue:)) ?? .custom }
        set { strategyRaw = newValue.rawValue }
    }

    /// A finished game is read-only until the coach reopens it; the review is kept.
    var isLocked: Bool { status == .finished }

    func reopen() {
        status = .active
    }

    var review: GameReview? {
        guard let reviewStars else { return nil }
        return GameReview(stars: reviewStars, note: reviewNote)
    }

    func apply(_ review: GameReview, at date: Date = .now) {
        reviewStars = review.stars
        reviewNote = review.note
        reviewedAt = date
    }
}
