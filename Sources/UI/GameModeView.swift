import SwiftUI
import SwiftData

/// Sideline view: one page per eighth, swipe left/right through all eight line-ups.
/// Always dark (navy) for contrast in a sports hall.
struct GameModeView: View {
    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss
    @Bindable var game: Game
    let snapshot: GameSnapshot
    @State private var showingReview = false
    @State private var showingInjury = false
    @State private var closeAfterReview = false

    private var rotation: Rotation { snapshot.rotation }
    private var isLast: Bool { game.currentPeriod == GameFormat.periodCount }

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                TabView(selection: $game.currentPeriod) {
                    ForEach(rotation.periods, id: \.number) { period in
                        PeriodPage(period: period, rotation: rotation, substitutions: game.substitutions,
                                   isLocked: game.isLocked, undo: { undo($0) })
                            .tag(period.number)
                    }
                }
                .tabViewStyle(.page(indexDisplayMode: .never))

                PeriodProgress(current: game.currentPeriod) { number in
                    withAnimation { game.currentPeriod = number }
                }
                .padding(.vertical, 8)

                HStack(spacing: 12) {
                    Button {
                        withAnimation { game.currentPeriod = max(1, game.currentPeriod - 1) }
                    } label: {
                        Label("period.previous", systemImage: "chevron.left")
                            .labelStyle(.iconOnly)
                            .frame(width: 56, height: 50)
                    }
                    .buttonStyle(.bordered)
                    .disabled(game.currentPeriod == 1)
                    .accessibilityLabel(Text("period.previous"))

                    // A finished game is read-only: browse the eighths, but finishing again needs a reopen.
                    Button {
                        if isLast { showingReview = true } else {
                            withAnimation { game.currentPeriod = min(GameFormat.periodCount, game.currentPeriod + 1) }
                        }
                    } label: {
                        Group {
                            if isLast && game.isLocked {
                                Label("game.locked", systemImage: "lock.fill")
                            } else if isLast {
                                Text("game.finish")
                            } else {
                                Text("period.next")
                            }
                        }
                        .font(.headline)
                        .frame(maxWidth: .infinity, minHeight: 50)
                    }
                    .buttonStyle(.borderedProminent)
                    .disabled(isLast && game.isLocked)
                    .accessibilityIdentifier("period.next")
                }
                .padding(.horizontal)
                .padding(.bottom, 8)
            }
            .background(Color.brandNight.ignoresSafeArea())
            .navigationTitle(Text(verbatim: MatchTitle.text(for: game)))
            .navigationBarTitleDisplayMode(.inline)
            .toolbarBackground(Color.brandNight, for: .navigationBar)
            .toolbarColorScheme(.dark, for: .navigationBar)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    // Rare event, so a quiet icon instead of a prominent button.
                    Button { showingInjury = true } label: {
                        Image(systemName: "cross.case")
                    }
                    .accessibilityLabel(Text("injury.button"))
                    .disabled(game.isLocked)
                }
                ToolbarItem(placement: .topBarTrailing) { Button("close") { dismiss() } }
            }
            .onChange(of: game.currentPeriod) { _, _ in try? context.save() }
            .onAppear {
                if game.status == .planned { game.status = .active; try? context.save() }
            }
            .sheet(isPresented: $showingInjury) {
                InjurySheet(game: game, rotation: rotation, order: snapshot.orderedPlayers)
            }
            .sheet(isPresented: $showingReview, onDismiss: {
                if closeAfterReview { dismiss() }
            }) {
                GameReviewView(game: game) { closeAfterReview = true }
            }
        }
        .environment(\.colorScheme, .dark)
    }

    private func undo(_ substitution: InjurySubstitution) {
        game.substitutions.removeAll { $0 == substitution }
        try? context.save()
    }
}

private struct PeriodPage: View {
    let period: GamePeriod
    let rotation: Rotation
    let substitutions: [InjurySubstitution]
    let isLocked: Bool
    let undo: (InjurySubstitution) -> Void

    private var lineup: [RotationPlayer] { rotation.lineup(for: period.number, applying: substitutions) }
    private var change: PeriodChange { rotation.change(into: period.number, applying: substitutions) }
    private var ownSubstitutions: [InjurySubstitution] { substitutions.filter { $0.period == period.number } }
    private var everyone: [UUID: RotationPlayer] {
        Dictionary(rotation.playerStatistics.map { ($0.player.id, $0.player) }, uniquingKeysWith: { first, _ in first })
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                VStack(alignment: .leading, spacing: 2) {
                    Text(verbatim: String(format: NSLocalizedString("period.ofEight", comment: ""), period.number))
                        .font(.largeTitle.bold().monospacedDigit())
                        .foregroundStyle(.white)
                        .accessibilityAddTraits(.isHeader)
                    Text(verbatim: String(format: NSLocalizedString("period.quarterHalf", comment: ""), period.quarter, period.half))
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(Color.accentColor)
                }

                VStack(alignment: .leading, spacing: 4) {
                    ForEach(lineup) { player in
                        let incoming = change.incoming.contains { $0.id == player.id }
                        HStack {
                            PlayerLabel(name: player.name, jerseyNumber: player.jerseyNumber, font: .title2.weight(.semibold))
                            if incoming {
                                Image(systemName: "arrow.right.circle.fill")
                                    .foregroundStyle(Color.brandIn)
                                    .accessibilityLabel(Text("change.in"))
                            }
                        }
                        .frame(minHeight: 52)
                    }
                }
                .brandCard()

                ForEach(ownSubstitutions, id: \.injuredID) { substitution in
                    HStack(spacing: 10) {
                        Image(systemName: "bandage.fill").foregroundStyle(Color.brandOut)
                        Text(verbatim: String(format: NSLocalizedString("injury.applied", comment: ""),
                                              everyone[substitution.replacementID]?.name ?? "?",
                                              everyone[substitution.injuredID]?.name ?? "?"))
                            .font(.footnote)
                            .foregroundStyle(.white.opacity(0.85))
                        Spacer()
                        if !isLocked {
                            Button("injury.undo") { undo(substitution) }
                                .font(.footnote)
                        }
                    }
                }

                if period.number == 1 {
                    Label("change.start", systemImage: "flag.fill")
                        .font(.headline)
                        .foregroundStyle(.white.opacity(0.8))
                } else {
                    HStack(alignment: .top, spacing: 12) {
                        ChangeCard(title: "change.in", symbol: "arrow.right.circle.fill", color: .brandIn, players: change.incoming)
                        ChangeCard(title: "change.out", symbol: "arrow.left.circle.fill", color: .brandOut, players: change.outgoing)
                    }
                }
            }
            .frame(maxWidth: 650)
            .frame(maxWidth: .infinity)
            .padding()
        }
    }
}

private struct ChangeCard: View {
    let title: LocalizedStringKey
    let symbol: String
    let color: Color
    let players: [RotationPlayer]

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Label(title, systemImage: symbol)
                .font(.headline)
                .foregroundStyle(color)
            if players.isEmpty { Text("change.none").foregroundStyle(.secondary) }
            ForEach(players) { player in
                Text(verbatim: player.name).font(.title3.weight(.semibold)).foregroundStyle(Color.brandInk)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(14)
        .background(color.opacity(0.14), in: RoundedRectangle(cornerRadius: 16, style: .continuous))
    }
}

/// Eight dots in four quarter pairs; tap a dot to jump.
private struct PeriodProgress: View {
    let current: Int
    let select: (Int) -> Void

    var body: some View {
        HStack(spacing: 14) {
            ForEach(1...4, id: \.self) { quarter in
                HStack(spacing: 6) {
                    ForEach([quarter * 2 - 1, quarter * 2], id: \.self) { number in
                        Button { select(number) } label: {
                            Circle()
                                .fill(number == current ? Color.accentColor : Color.white.opacity(number < current ? 0.6 : 0.25))
                                .frame(width: number == current ? 14 : 10, height: number == current ? 14 : 10)
                                .frame(width: 24, height: 32)
                        }
                        .buttonStyle(.plain)
                        .accessibilityLabel(Text(verbatim: String(format: NSLocalizedString("period.ofEight", comment: ""), number)))
                        .accessibilityAddTraits(number == current ? .isSelected : [])
                    }
                }
            }
        }
    }
}

/// Replace an injured player for the rest of the current eighth.
private struct InjurySheet: View {
    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss
    @Bindable var game: Game
    let rotation: Rotation
    let order: [RotationPlayer]
    @State private var injuredID: UUID?
    @State private var replacementID: UUID?

    private var period: Int { game.currentPeriod }
    private var lineup: [RotationPlayer] { rotation.lineup(for: period, applying: game.substitutions) }
    private var candidates: [RotationPlayer] {
        rotation.replacementCandidates(in: period, applying: game.substitutions, order: order)
    }

    var body: some View {
        NavigationStack {
            Form {
                Section("injury.who") {
                    Picker(selection: $injuredID) {
                        ForEach(lineup) { player in
                            Text(verbatim: player.name).tag(Optional(player.id))
                        }
                    } label: {
                        EmptyView()
                    }
                    .pickerStyle(.inline)
                    .labelsHidden()
                }
                Section {
                    if candidates.isEmpty { Text("injury.noBench").foregroundStyle(.secondary) }
                    Picker(selection: $replacementID) {
                        ForEach(Array(candidates.enumerated()), id: \.element.id) { index, player in
                            HStack {
                                Text(verbatim: player.name)
                                if index == 0 {
                                    Text("injury.next")
                                        .font(.caption.weight(.semibold))
                                        .foregroundStyle(Color.accentColor)
                                }
                            }
                            .tag(Optional(player.id))
                        }
                    } label: {
                        EmptyView()
                    }
                    .pickerStyle(.inline)
                    .labelsHidden()
                } header: {
                    Text("injury.replacement")
                } footer: {
                    Text("injury.help")
                }
            }
            .navigationTitle(Text(verbatim: String(format: NSLocalizedString("injury.title", comment: ""), period)))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("cancel") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) {
                    Button("injury.confirm") { confirm() }
                        .disabled(injuredID == nil || replacementID == nil)
                }
            }
            .onAppear { replacementID = candidates.first?.id }
        }
        .presentationDetents([.large])
    }

    private func confirm() {
        guard let injuredID, let replacementID else { return }
        game.substitutions.append(InjurySubstitution(period: period, injuredID: injuredID, replacementID: replacementID))
        try? context.save()
        dismiss()
    }
}
