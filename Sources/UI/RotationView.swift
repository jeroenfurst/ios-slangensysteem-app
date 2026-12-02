import SwiftUI

struct RotationView: View {
    @Bindable var game: Game
    @State private var selection = 0
    @State private var showingGameMode = false
    @State private var showingDetails = false
    @State private var showingReview = false

    var body: some View {
        Group {
            if let snapshot = game.snapshot {
                ScrollView {
                    VStack(alignment: .leading, spacing: 20) {
                        MatchHeader(game: game) { showingDetails = true }

                        if let review = game.review {
                            ReviewSummary(review: review) { showingReview = true }
                        }

                        Picker(selection: $selection) {
                            Text("rotation.grid").tag(0)
                            Text("rotation.perPeriod").tag(1)
                        } label: {
                            Text("rotation.view")
                        }
                        .pickerStyle(.segmented)

                        if selection == 0 {
                            RotationMatrix(rotation: snapshot.rotation, orderedPlayers: snapshot.orderedPlayers,
                                           substitutions: game.substitutions)
                        } else {
                            ForEach(snapshot.rotation.periods, id: \.number) { period in
                                VStack(alignment: .leading, spacing: 10) {
                                    PeriodTitle(period: period)
                                    ForEach(snapshot.rotation.lineup(for: period.number, applying: game.substitutions)) { player in
                                        PlayerLabel(name: player.name, jerseyNumber: player.jerseyNumber)
                                    }
                                }
                                .brandCard()
                            }
                        }
                        ParticipationView(statistics: snapshot.rotation.playerStatistics)
                    }
                    .frame(maxWidth: 800)
                    .frame(maxWidth: .infinity)
                    .padding()
                }
                .safeAreaInset(edge: .bottom) {
                    Button { showingGameMode = true } label: {
                        Label(startTitle, systemImage: game.status == .finished ? "eye.fill" : "play.fill")
                            .font(.title3.bold())
                            .frame(maxWidth: .infinity, minHeight: 56)
                    }
                    .buttonStyle(.borderedProminent)
                    .accessibilityIdentifier("game.start")
                    .padding()
                    .background(.regularMaterial)
                }
                .fullScreenCover(isPresented: $showingGameMode) {
                    GameModeView(game: game, snapshot: snapshot)
                }
            } else {
                ContentUnavailableView("rotation.unreadable", systemImage: "exclamationmark.triangle")
            }
        }
        .brandScreen()
        .navigationTitle(Text("rotation.title"))
        .navigationBarTitleDisplayMode(.inline)
        .sheet(isPresented: $showingDetails) { MatchDetailsEditor(game: game) }
        .sheet(isPresented: $showingReview) { GameReviewView(game: game) }
    }

    private var startTitle: LocalizedStringKey {
        switch game.status {
        case .planned: return "game.start"
        case .active: return "game.resume"
        case .finished: return "game.view"
        }
    }
}

private struct MatchHeader: View {
    let game: Game
    let edit: () -> Void

    var body: some View {
        HStack(alignment: .top) {
            VStack(alignment: .leading, spacing: 4) {
                Text(verbatim: MatchTitle.text(for: game))
                    .font(.title2.bold())
                    .foregroundStyle(Color.brandInk)
                if let date = game.scheduledAt {
                    Label {
                        Text(date, format: .dateTime.weekday(.wide).day().month(.wide).hour().minute())
                    } icon: {
                        Image(systemName: "calendar")
                    }
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                }
            }
            Spacer()
            Button(action: edit) {
                Image(systemName: "square.and.pencil")
                    .font(.title3)
                    .frame(minWidth: 44, minHeight: 44)
            }
            .accessibilityLabel(Text("match.details.edit"))
        }
    }
}

private struct ReviewSummary: View {
    let review: GameReview
    let edit: () -> Void

    var body: some View {
        Button(action: edit) {
            VStack(alignment: .leading, spacing: 8) {
                HStack {
                    Text("review.title").font(.headline).foregroundStyle(Color.brandInk)
                    Spacer()
                    StarRating(stars: .constant(review.stars), isEditable: false, size: .body)
                }
                if let note = review.note {
                    Text(verbatim: note)
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                        .multilineTextAlignment(.leading)
                }
            }
            .brandCard(padding: 16)
        }
        .buttonStyle(.plain)
    }
}

/// "Achtste 3 · Kwart 2" with the half in a smaller caption, like the NBB form.
struct PeriodTitle: View {
    let period: GamePeriod

    var body: some View {
        HStack(alignment: .firstTextBaseline) {
            Text(verbatim: String(format: NSLocalizedString("period.short", comment: ""), period.number))
                .font(.title3.bold())
                .foregroundStyle(Color.brandInk)
            Spacer()
            Text(verbatim: String(format: NSLocalizedString("period.quarterHalf", comment: ""), period.quarter, period.half))
                .font(.caption.weight(.semibold))
                .foregroundStyle(.secondary)
        }
    }
}

private struct RotationMatrix: View {
    let rotation: Rotation
    let orderedPlayers: [RotationPlayer]
    let substitutions: [InjurySubstitution]

    private let cell: CGFloat = 30

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("rotation.format").font(.headline).foregroundStyle(Color.brandInk)
            ScrollView(.horizontal) {
                Grid(alignment: .leading, horizontalSpacing: 6, verticalSpacing: 8) {
                    GridRow {
                        Color.clear.frame(width: 120, height: 1)
                        ForEach(1...4, id: \.self) { quarter in
                            Text(verbatim: String(format: NSLocalizedString("quarter.short", comment: ""), quarter))
                                .font(.caption2.weight(.bold))
                                .foregroundStyle(.white)
                                .frame(width: cell * 2 + 6, height: 20)
                                .background(Color.brandNight, in: Capsule())
                                .gridCellColumns(2)
                        }
                    }
                    GridRow {
                        Text("rotation.player").font(.caption.bold()).frame(width: 120, alignment: .leading)
                        ForEach(1...GameFormat.periodCount, id: \.self) { number in
                            Text(verbatim: "\(number)").font(.caption.bold()).frame(width: cell)
                        }
                    }
                    ForEach(orderedPlayers) { player in
                        GridRow {
                            Text(verbatim: player.name)
                                .lineLimit(1)
                                .frame(width: 120, alignment: .leading)
                            ForEach(1...GameFormat.periodCount, id: \.self) { number in
                                mark(for: player, in: number)
                            }
                        }
                    }
                }
                .padding(16)
            }
            .background(Color.brandSurface, in: RoundedRectangle(cornerRadius: 20, style: .continuous))
        }
    }

    @ViewBuilder
    private func mark(for player: RotationPlayer, in number: Int) -> some View {
        let scheduled = rotation.periods[number - 1].players.contains { $0.id == player.id }
        let playing = rotation.lineup(for: number, applying: substitutions).contains { $0.id == player.id }
        let symbol = playing ? (scheduled ? "circle.fill" : "cross.circle.fill") : (scheduled ? "bandage.fill" : "minus")
        let status = playing ? NSLocalizedString("rotation.plays", comment: "") : NSLocalizedString("rotation.rests", comment: "")
        Image(systemName: symbol)
            .font(.caption)
            .foregroundStyle(playing ? Color.accentColor : Color.secondary.opacity(scheduled ? 1 : 0.5))
            .frame(width: cell, height: cell)
            .accessibilityLabel(Text(verbatim: String(format: NSLocalizedString("rotation.cell.a11y", comment: ""),
                                                      player.name, number, status)))
    }
}

private struct ParticipationView: View {
    let statistics: [PlayerParticipation]

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("rotation.playingTime").font(.title3.bold()).foregroundStyle(Color.brandInk)
            ForEach(statistics, id: \.player.id) { item in
                HStack {
                    Text(verbatim: item.player.name)
                    Spacer()
                    Text(verbatim: String(format: NSLocalizedString("rotation.turns", comment: ""),
                                          item.periodsPlayed, item.minutesPlayed))
                        .monospacedDigit()
                        .foregroundStyle(.secondary)
                }
                .font(.subheadline)
            }
            Text("rotation.playingTime.help")
                .font(.caption)
                .foregroundStyle(.secondary)
        }
        .brandCard()
    }
}
