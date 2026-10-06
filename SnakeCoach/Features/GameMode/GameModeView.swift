import SwiftUI
import SwiftData

struct GameModeView: View {
    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss
    @Bindable var game: Game
    let rotation: Rotation

    private var period: GamePeriod { rotation.periods[game.currentPeriod - 1] }
    private var priorPlayers: [RotationPlayer] {
        guard game.currentPeriod > 1 else { return [] }
        return rotation.periods[game.currentPeriod - 2].players
    }
    private var incoming: [RotationPlayer] {
        period.players.filter { player in !priorPlayers.contains { $0.id == player.id } }
    }
    private var outgoing: [RotationPlayer] {
        priorPlayers.filter { player in !period.players.contains { $0.id == player.id } }
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 24) {
                    Text("PERIODE \(game.currentPeriod) VAN 8")
                        .font(.title.bold().monospacedDigit())
                        .accessibilityAddTraits(.isHeader)
                    VStack(alignment: .leading, spacing: 16) {
                        ForEach(period.players) { player in
                            PlayerLabel(name: player.name, jerseyNumber: player.jerseyNumber)
                                .font(.title3)
                                .frame(minHeight: 48)
                        }
                    }
                    .padding(24)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 20))

                    if game.currentPeriod > 1 {
                        HStack(alignment: .top, spacing: 16) {
                            changeCard("ERIN", players: incoming, symbol: "arrow.down.circle.fill")
                            changeCard("ERUIT", players: outgoing, symbol: "arrow.up.circle.fill")
                        }
                    }
                }
                .frame(maxWidth: 650)
                .frame(maxWidth: .infinity)
                .padding()
            }
            .safeAreaInset(edge: .bottom) {
                HStack(spacing: 12) {
                    Button("Vorige") { updatePeriod(game.currentPeriod - 1) }
                        .disabled(game.currentPeriod == 1)
                    Button(game.currentPeriod == 8 ? "Wedstrijd afronden" : "Volgende periode") {
                        if game.currentPeriod == 8 {
                            game.status = .finished
                            try? context.save()
                            dismiss()
                        } else { updatePeriod(game.currentPeriod + 1) }
                    }
                    .buttonStyle(.borderedProminent)
                }
                .font(.headline)
                .frame(maxWidth: .infinity, minHeight: 50)
                .padding()
                .background(.regularMaterial)
            }
            .navigationTitle("Wedstrijdmodus")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) { Button("Gereed") { dismiss() } }
            }
            .onAppear {
                if game.status == .planned { game.status = .active; try? context.save() }
            }
        }
    }

    private func changeCard(_ title: String, players: [RotationPlayer], symbol: String) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            Label(title, systemImage: symbol).font(.headline)
            if players.isEmpty { Text("Geen").foregroundStyle(.secondary) }
            ForEach(players) { Text($0.name).font(.title3.weight(.semibold)) }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(16)
        .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 16))
    }

    private func updatePeriod(_ number: Int) {
        guard (1...8).contains(number) else { return }
        game.currentPeriod = number
        try? context.save()
    }
}
