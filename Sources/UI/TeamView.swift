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
            Section("team.name") {
                TextField("team.name", text: $team.name)
                    .onChange(of: team.name) { _, _ in team.updatedAt = .now }
            }
            Section {
                ForEach(players) { player in
                    Button { editingPlayer = player } label: {
                        HStack {
                            PlayerLabel(name: player.name, jerseyNumber: player.jerseyNumber)
                            if !player.isActive {
                                Text("player.inactive").font(.caption).foregroundStyle(.secondary)
                            }
                        }
                        .frame(minHeight: 44)
                        .opacity(player.isActive ? 1 : 0.5)
                    }
                }
                .onMove(perform: move)
                .onDelete(perform: delete)
                Button { showingAdd = true } label: {
                    Label("player.add", systemImage: "plus.circle.fill")
                        .frame(minHeight: 44)
                }
                .accessibilityIdentifier("player.add")
            } header: {
                Text(verbatim: String(format: NSLocalizedString("team.players.count", comment: ""), players.count))
            } footer: {
                Text("team.players.help")
            }
        }
        .brandList()
        .navigationTitle(Text("team.manage"))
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

    private var trimmedName: String { name.trimmingCharacters(in: .whitespacesAndNewlines) }

    var body: some View {
        NavigationStack {
            Form {
                TextField("player.name", text: $name)
                    .textInputAutocapitalization(.words)
                    .accessibilityIdentifier("player.name")
                TextField("player.jersey", text: $jerseyNumber)
                    .keyboardType(.numberPad)
                    .accessibilityIdentifier("player.jersey")
                if player != nil { Toggle("player.active", isOn: $isActive) }
            }
            .brandList()
            .navigationTitle(player == nil ? Text("player.add") : Text("player.edit"))
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("cancel") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) {
                    Button("save") { save() }
                        .disabled(trimmedName.isEmpty)
                        .accessibilityIdentifier("player.save")
                }
            }
        }
    }

    private func save() {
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
