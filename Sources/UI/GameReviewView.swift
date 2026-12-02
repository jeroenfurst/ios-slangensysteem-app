import SwiftUI
import SwiftData

/// After the final eighth: how did this line-up work? 1-5 stars and an optional note.
/// Skipping still finishes the game; the review can be added or changed later from the schedule.
struct GameReviewView: View {
    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss
    @Bindable var game: Game
    /// Called after the game was finished from this sheet (saved or skipped), not on cancel.
    var onFinished: () -> Void = {}
    @State private var stars: Int
    @State private var note: String

    init(game: Game, onFinished: @escaping () -> Void = {}) {
        self.game = game
        self.onFinished = onFinished
        _stars = State(initialValue: game.reviewStars ?? 0)
        _note = State(initialValue: game.reviewNote ?? "")
    }

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    VStack(spacing: 12) {
                        Text("review.question")
                            .font(.headline)
                            .multilineTextAlignment(.center)
                        StarRating(stars: $stars)
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 8)
                }
                Section {
                    TextField("review.note.placeholder", text: $note, axis: .vertical)
                        .lineLimit(3...8)
                        .accessibilityIdentifier("review.note")
                } header: {
                    Text("review.note")
                } footer: {
                    Text("review.note.help")
                }
            }
            .brandList()
            .navigationTitle(Text("review.title"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    // Reopened finished game: cancel only closes this sheet, it does not end game mode.
                    Button { if game.status == .finished { dismiss() } else { finish(saving: false) } } label: {
                        game.status == .finished ? Text("cancel") : Text("review.skip")
                    }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("save") { finish(saving: true) }
                        .disabled(stars == 0)
                        .accessibilityIdentifier("review.save")
                }
            }
        }
        .presentationDetents([.medium, .large])
    }

    private func finish(saving: Bool) {
        if saving { game.apply(GameReview(stars: stars, note: note)) }
        game.status = .finished
        try? context.save()
        onFinished()
        dismiss()
    }
}
