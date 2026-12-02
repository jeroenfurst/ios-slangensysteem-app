import Foundation

/// The coach's own verdict on a line-up after the final period.
struct GameReview: Equatable, Sendable {
    static let starRange = 1...5
    static let maximumNoteLength = 500

    let stars: Int
    let note: String?

    /// Clamps stars to 1...5 and stores an empty or whitespace-only note as nil.
    init(stars: Int, note: String?) {
        self.stars = min(max(stars, Self.starRange.lowerBound), Self.starRange.upperBound)
        let trimmed = note?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        self.note = trimmed.isEmpty ? nil : String(trimmed.prefix(Self.maximumNoteLength))
    }
}
