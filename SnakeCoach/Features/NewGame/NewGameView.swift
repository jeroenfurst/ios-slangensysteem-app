import SwiftUI
import SwiftData

struct NewGameView: View {
    @Environment(\.modelContext) private var context
    @Query private var allPlayers: [Player]
    let team: Team
    @State private var selectedIDs: Set<UUID> = []
    @State private var orderedIDs: [UUID] = []
    @State private var step = 0
    @State private var generatedGame: Game?
    @State private var errorMessage: String?
    @State private var initialized = false

    private var activePlayers: [Player] {
        allPlayers.filter { $0.teamID == team.id && $0.isActive }
            .sorted { $0.defaultOrder < $1.defaultOrder }
    }
    private var orderedPlayers: [Player] {
        orderedIDs.compactMap { id in activePlayers.first { $0.id == id } }
    }

    var body: some View {
        VStack(spacing: 0) {
            if step == 0 {
                List {
                    Section {
                        ForEach(activePlayers) { player in
                            Button { toggle(player.id) } label: {
                                HStack {
                                    PlayerLabel(name: player.name, jerseyNumber: player.jerseyNumber)
                                    Image(systemName: selectedIDs.contains(player.id) ? "checkmark.circle.fill" : "circle")
                                        .font(.title2)
                                        .foregroundStyle(selectedIDs.contains(player.id) ? Color.accentColor : Color.secondary)
                                }
                                .frame(minHeight: 44)
                                .contentShape(Rectangle())
                            }
                            .buttonStyle(.plain)
                            .accessibilityAddTraits(selectedIDs.contains(player.id) ? .isSelected : [])
                        }
                    } footer: {
                        Text("Alle actieve spelers zijn standaard geselecteerd.")
                    }
                }
            } else {
                List {
                    Section {
                        ForEach(orderedPlayers) { player in
                            PlayerLabel(name: player.name, jerseyNumber: player.jerseyNumber)
                                .frame(minHeight: 44)
                        }
                        .onMove { source, destination in
                            orderedIDs.move(fromOffsets: source, toOffset: destination)
                        }
                    } footer: {
                        Text("De volgorde bepaalt welke speler op welke positie van het officiële NBB-schema staat. Alleen deze wedstrijd verandert.")
                    }
                }
                .environment(\.editMode, .constant(.active))
            }

            VStack(spacing: 12) {
                Text("\(selectedIDs.count) spelers beschikbaar")
                    .font(.subheadline.weight(.medium))
                    .foregroundStyle(.secondary)
                Button(step == 0 ? "Volgende" : "Maak slangenwissel") {
                    if step == 0 {
                        orderedIDs = activePlayers.filter { selectedIDs.contains($0.id) }.map(\.id)
                        step = 1
                    } else { generate() }
                }
                .buttonStyle(.borderedProminent)
                .font(.headline)
                .frame(maxWidth: .infinity, minHeight: 50)
                .disabled(!SnakePatterns.byPlayerCount.keys.contains(selectedIDs.count))
                if !SnakePatterns.byPlayerCount.keys.contains(selectedIDs.count) {
                    Text("Het officiële NBB-schema ondersteunt 6 t/m 12 spelers.")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }
            .padding()
            .background(.regularMaterial)
        }
        .navigationTitle(step == 0 ? "Wie zijn er vandaag?" : "Volgorde")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            if step == 1 {
                ToolbarItem(placement: .topBarLeading) {
                    Button("Terug") { step = 0 }
                }
            }
        }
        .onAppear {
            guard !initialized else { return }
            selectedIDs = Set(activePlayers.map(\.id))
            initialized = true
        }
        .sheet(item: $generatedGame) { game in
            NavigationStack { RotationView(game: game) }
        }
        .alert("Schema niet gemaakt", isPresented: Binding(
            get: { errorMessage != nil },
            set: { if !$0 { errorMessage = nil } }
        )) {
            Button("OK", role: .cancel) { errorMessage = nil }
        } message: {
            Text(errorMessage ?? "Onbekende fout")
        }
    }

    private func toggle(_ id: UUID) {
        if selectedIDs.contains(id) { selectedIDs.remove(id) }
        else { selectedIDs.insert(id) }
    }

    private func generate() {
        do {
            let selected = activePlayers.filter { selectedIDs.contains($0.id) }.map(\.rotationPlayer)
            let ordered = orderedPlayers.map(\.rotationPlayer)
            let rotation = try SnakeRotationEngine().generate(players: ordered, periods: 8)
            let game = try Game(team: team, snapshot: GameSnapshot(
                selectedPlayers: selected, orderedPlayers: ordered, rotation: rotation
            ))
            context.insert(game)
            try context.save()
            generatedGame = game
        } catch {
            errorMessage = error.localizedDescription
        }
    }
}
