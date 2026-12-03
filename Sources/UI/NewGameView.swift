import SwiftUI
import SwiftData

struct NewGameView: View {
    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss
    @Query private var allPlayers: [Player]
    let team: Team
    @State private var selectedIDs: Set<UUID> = []
    @State private var orderedIDs: [UUID] = []
    @State private var step = 0
    @State private var opponent = ""
    @State private var hasDate = false
    @State private var scheduledAt = Date.now
    @State private var generatedGame: Game?
    @State private var createdGame: Game?
    @State private var strategy: LineupStrategy = .custom
    @State private var isOptimizing = false
    @State private var showingPremium = false
    @Environment(PremiumStore.self) private var premium
    @State private var errorMessage: String?
    @State private var initialized = false

    private var activePlayers: [Player] {
        allPlayers.filter { $0.teamID == team.id && $0.isActive }
            .sorted { $0.defaultOrder < $1.defaultOrder }
    }
    private var orderedPlayers: [Player] {
        orderedIDs.compactMap { id in activePlayers.first { $0.id == id } }
    }
    private var countSupported: Bool { GameFormat.supportedPlayerCounts.contains(selectedIDs.count) }

    var body: some View {
        VStack(spacing: 0) {
            if step == 0 {
                List {
                    Section {
                        MatchDetailsFields(opponent: $opponent, hasDate: $hasDate, scheduledAt: $scheduledAt)
                    } header: {
                        Text("match.details")
                    } footer: {
                        Text("match.details.help")
                    }
                    Section {
                        if activePlayers.isEmpty {
                            Text("game.noPlayers").foregroundStyle(.secondary)
                        }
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
                    } header: {
                        Text("game.attendance")
                    } footer: {
                        Text("game.attendance.help")
                    }
                }
                .brandList()
            } else {
                List {
                    Section {
                        Picker(selection: strategyChoice) {
                            ForEach(LineupStrategy.allCases, id: \.self) { option in
                                HStack {
                                    StrategyName(strategy: option)
                                    if !PremiumRules.canUse(option, isPremium: premium.isPremium) {
                                        Image(systemName: "lock.fill")
                                    }
                                }
                                .tag(option)
                            }
                        } label: {
                            Text("strategy.title")
                        }
                        .pickerStyle(.menu)
                        .disabled(isOptimizing)
                        .accessibilityIdentifier("game.strategy")
                    } footer: {
                        StrategyHelp(strategy: strategy, isPremium: premium.isPremium)
                    }
                    Section {
                        if isOptimizing {
                            HStack(spacing: 10) {
                                ProgressView()
                                Text("strategy.working").foregroundStyle(.secondary)
                            }
                        }
                        ForEach(Array(orderedPlayers.enumerated()), id: \.element.id) { index, player in
                            HStack(spacing: 12) {
                                Text(verbatim: "\(index + 1)")
                                    .font(.subheadline.monospacedDigit())
                                    .foregroundStyle(.secondary)
                                    .frame(width: 22)
                                PlayerLabel(name: player.name, jerseyNumber: player.jerseyNumber)
                                if premium.isPremium, let skill = player.skill {
                                    SkillBadge(skill: skill)
                                }
                            }
                            .frame(minHeight: 44)
                        }
                        .onMove { source, destination in
                            orderedIDs.move(fromOffsets: source, toOffset: destination)
                            // Dragging by hand turns the chosen strategy into the coach's own order.
                            strategy = .custom
                        }
                    } footer: {
                        Text("game.order.help")
                    }
                }
                .brandList()
                .environment(\.editMode, .constant(.active))
            }

            VStack(spacing: 10) {
                Text(verbatim: String(format: NSLocalizedString("game.available", comment: ""), selectedIDs.count))
                    .font(.subheadline.weight(.medium))
                    .foregroundStyle(.secondary)
                Button {
                    if step == 0 {
                        orderedIDs = defaultOrder.map(\.id)
                        strategy = .custom
                        step = 1
                    } else { generate() }
                } label: {
                    (step == 0 ? Text("next") : Text("game.generate"))
                        .font(.headline)
                        .frame(maxWidth: .infinity, minHeight: 50)
                }
                .buttonStyle(.borderedProminent)
                .disabled(!countSupported || isOptimizing)
                .accessibilityIdentifier("game.primary")
                if !countSupported {
                    Text("game.supportedCounts")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }
            .padding()
            .background(.regularMaterial)
        }
        .navigationTitle(step == 0 ? Text("game.attendance.title") : Text("game.order.title"))
        .navigationBarTitleDisplayMode(.inline)
        .navigationBarBackButtonHidden(step == 1)
        .toolbar {
            if step == 1 {
                ToolbarItem(placement: .topBarLeading) {
                    Button("back") { step = 0 }
                }
            }
        }
        .onAppear {
            guard !initialized else { return }
            selectedIDs = Set(activePlayers.map(\.id))
            initialized = true
        }
        .sheet(isPresented: $showingPremium) { PremiumView(reason: .strategy) }
        // The new game was deleted from its schedule: go back home instead of to this wizard.
        .onChange(of: generatedGame) { _, current in
            guard current == nil, let createdGame, isGone(createdGame) else { return }
            self.createdGame = nil
            dismiss()
        }
        .navigationDestination(item: $generatedGame) { game in
            RotationView(game: game)
        }
        .alert(Text("game.error.title"), isPresented: Binding(
            get: { errorMessage != nil },
            set: { if !$0 { errorMessage = nil } }
        )) {
            Button("ok", role: .cancel) { errorMessage = nil }
        } message: {
            Text(verbatim: errorMessage ?? "")
        }
    }

    /// True when the game no longer exists in the store (deleted from its schedule screen).
    private func isGone(_ game: Game) -> Bool {
        let id = game.persistentModelID
        let remaining = (try? context.fetchCount(FetchDescriptor<Game>(predicate: #Predicate { $0.persistentModelID == id }))) ?? 0
        return remaining == 0
    }

    /// Present players in the team's default order: the base for every strategy.
    private var defaultOrder: [Player] { activePlayers.filter { selectedIDs.contains($0.id) } }

    /// Choosing a premium strategy without premium opens the premium sheet instead.
    private var strategyChoice: Binding<LineupStrategy> {
        Binding(get: { strategy }, set: { choice in
            guard choice != strategy else { return }
            guard PremiumRules.canUse(choice, isPremium: premium.isPremium) else {
                showingPremium = true
                return
            }
            strategy = choice
            apply(choice)
        })
    }

    private func apply(_ choice: LineupStrategy) {
        let players = defaultOrder.map(\.rotationPlayer)
        guard choice != .custom else {
            orderedIDs = players.map(\.id)
            return
        }
        isOptimizing = true
        Task {
            // Exact search over every arrangement; off the main thread to keep the UI responsive.
            let result = await Task.detached(priority: .userInitiated) {
                LineupOptimizer().order(players, strategy: choice)
            }.value
            if strategy == choice { orderedIDs = result.map(\.id) }
            isOptimizing = false
        }
    }

    private func toggle(_ id: UUID) {
        if selectedIDs.contains(id) { selectedIDs.remove(id) } else { selectedIDs.insert(id) }
    }

    private func generate() {
        do {
            let selected = activePlayers.filter { selectedIDs.contains($0.id) }.map(\.rotationPlayer)
            let ordered = orderedPlayers.map(\.rotationPlayer)
            let rotation = try SnakeRotationEngine().generate(players: ordered, periods: GameFormat.periodCount)
            let game = try Game(team: team,
                                snapshot: GameSnapshot(selectedPlayers: selected, orderedPlayers: ordered, rotation: rotation),
                                opponent: opponent, scheduledAt: hasDate ? scheduledAt : nil)
            game.strategy = strategy
            // Going back and creating again replaces the line-up made a moment ago instead of duplicating it.
            if let previous = createdGame, !isGone(previous), previous.status == .planned { context.delete(previous) }
            context.insert(game)
            try context.save()
            createdGame = game
            generatedGame = game
        } catch {
            errorMessage = error.localizedDescription
        }
    }
}

/// Optional opponent and match date/time. Used when creating and when editing a game.
struct MatchDetailsFields: View {
    @Binding var opponent: String
    @Binding var hasDate: Bool
    @Binding var scheduledAt: Date

    var body: some View {
        TextField("match.opponent", text: $opponent)
            .textInputAutocapitalization(.words)
            .accessibilityIdentifier("match.opponent")
        Toggle("match.hasDate", isOn: $hasDate.animation())
        if hasDate {
            DatePicker("match.date", selection: $scheduledAt)
        }
    }
}

struct MatchDetailsEditor: View {
    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss
    @Bindable var game: Game
    @State private var opponent: String
    @State private var hasDate: Bool
    @State private var scheduledAt: Date

    init(game: Game) {
        self.game = game
        _opponent = State(initialValue: game.opponent ?? "")
        _hasDate = State(initialValue: game.scheduledAt != nil)
        _scheduledAt = State(initialValue: game.scheduledAt ?? .now)
    }

    var body: some View {
        NavigationStack {
            Form {
                MatchDetailsFields(opponent: $opponent, hasDate: $hasDate, scheduledAt: $scheduledAt)
            }
            .brandList()
            .navigationTitle(Text("match.details"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("cancel") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) {
                    Button("save") {
                        game.opponent = Game.normalized(opponent)
                        game.scheduledAt = hasDate ? scheduledAt : nil
                        try? context.save()
                        dismiss()
                    }
                }
            }
        }
        .presentationDetents([.medium])
    }
}

struct StrategyName: View {
    let strategy: LineupStrategy

    var body: some View {
        switch strategy {
        case .custom: Text("strategy.custom")
        case .balanced: Text("strategy.balanced")
        case .strongStart: Text("strategy.strongStart")
        case .strongFinish: Text("strategy.strongFinish")
        }
    }
}

private struct StrategyHelp: View {
    let strategy: LineupStrategy
    let isPremium: Bool

    var body: some View {
        if !isPremium {
            Text("strategy.help.free")
        } else {
            switch strategy {
            case .custom: Text("strategy.help.custom")
            case .balanced: Text("strategy.help.balanced")
            case .strongStart: Text("strategy.help.strongStart")
            case .strongFinish: Text("strategy.help.strongFinish")
            }
        }
    }
}
