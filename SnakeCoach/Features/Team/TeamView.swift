import SwiftUI
import SwiftData

struct TeamView: View {
    @Environment(\.modelContext) private var context
    @Query private var allPlayers: [Player]
    @Bindable var team: Team
    @State private var editingPlayer: Player?
    @State private var showingAdd = false

    private var players: [Player] {
        allPlayers.filter { $0.teamID == team.id }
            .sorted { $0.defaultOrder < $1.defaultOrder }
    }

    var body: some View {
        List {
            Section("Teamnaam") {
                TextField("Teamnaam", text: $team.name)
                    .onChange(of: team.name) { _, _ in team.updatedAt = .now }
            }
            Section {
                ForEach(players) { player in
                    Button { editingPlayer = player } label: {
                        HStack {
                            PlayerLabel(name: player.name, jerseyNumber: player.jerseyNumber)
                            if !player.isActive {
                                Text("Inactief").font(.caption).foregroundStyle(.secondary)
                            }
                        }
                        .frame(minHeight: 44)
                    }
                    .foregroundStyle(player.isActive ? Color.primary : Color.secondary)
                }
                .onMove(perform: move)
                .onDelete(perform: delete)
                Button { showingAdd = true } label: {
                    Label("Speler toevoegen", systemImage: "plus")
                        .frame(minHeight: 44)
                }
            } header: {
                Text("Spelers")
            } footer: {
                Text("Sleep spelers in de gewenste standaardvolgorde. Tik op een speler om deze te wijzigen of inactief te maken.")
            }
        }
        .navigationTitle("Team beheren")
        .toolbar { EditButton() }
        .sheet(isPresented: $showingAdd) {
            PlayerEditor(team: team, player: nil, nextOrder: players.count)
        }
        .sheet(item: $editingPlayer) { player in
            PlayerEditor(team: team, player: player, nextOrder: players.count)
        }
    }

    private func move(from source: IndexSet, to destination: Int) {
        var reordered = players
        reordered.move(fromOffsets: source, toOffset: destination)
        for (index, player) in reordered.enumerated() { player.defaultOrder = index }
        team.updatedAt = .now
        try? context.save()
    }

    private func delete(at offsets: IndexSet) {
        let current = players
        for index in offsets { context.delete(current[index]) }
        let survivors = current.enumerated().compactMap { offsets.contains($0.offset) ? nil : $0.element }
        for (index, player) in survivors.enumerated() { player.defaultOrder = index }
        team.updatedAt = .now
        try? context.save()
    }
}

private struct PlayerEditor: View {
    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss
    let team: Team
    let player: Player?
    let nextOrder: Int
    @State private var name: String
    @State private var jerseyNumber: String
    @State private var isActive: Bool

    init(team: Team, player: Player?, nextOrder: Int) {
        self.team = team
        self.player = player
        self.nextOrder = nextOrder
        _name = State(initialValue: player?.name ?? "")
        _jerseyNumber = State(initialValue: player?.jerseyNumber ?? "")
        _isActive = State(initialValue: player?.isActive ?? true)
    }

    var body: some View {
        NavigationStack {
            Form {
                TextField("Naam", text: $name)
                    .textInputAutocapitalization(.words)
                TextField("Rugnummer (optioneel)", text: $jerseyNumber)
                    .keyboardType(.numberPad)
                if player != nil { Toggle("Actief", isOn: $isActive) }
            }
            .navigationTitle(player == nil ? "Speler toevoegen" : "Speler wijzigen")
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Annuleer") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Bewaar") { save() }
                        .disabled(name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                }
            }
        }
    }

    private func save() {
        let trimmedName = name.trimmingCharacters(in: .whitespacesAndNewlines)
        let number = jerseyNumber.trimmingCharacters(in: .whitespacesAndNewlines)
        if let player {
            player.name = trimmedName
            player.jerseyNumber = number.isEmpty ? nil : number
            player.isActive = isActive
        } else {
            context.insert(Player(teamID: team.id, name: trimmedName,
                                  jerseyNumber: number.isEmpty ? nil : number,
                                  defaultOrder: nextOrder))
        }
        team.updatedAt = .now
        try? context.save()
        dismiss()
    }
}
