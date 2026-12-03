import SwiftUI
import SwiftData

struct HomeView: View {
    @Query(sort: \Team.createdAt) private var teams: [Team]
    @Query private var allPlayers: [Player]
    @Query(sort: \Game.createdAt, order: .reverse) private var allGames: [Game]
    @Environment(PremiumStore.self) private var premium
    @State private var showingCreateTeam = false
    @State private var premiumReason: PremiumReason?

    private var team: Team? { teams.first }

    var body: some View {
        NavigationStack {
            Group {
                if let team {
                    TeamDashboard(team: team,
                                  activeCount: allPlayers.filter { $0.teamID == team.id && $0.isActive }.count,
                                  games: allGames.filter { $0.teamID == team.id }
                                      .sorted { $0.displayDate > $1.displayDate },
                                  storedGames: allGames.count,
                                  premiumReason: $premiumReason)
                } else {
                    ContentUnavailableView {
                        Label { Text("home.empty.title") } icon: { BrandMark(size: 96) }
                    } description: {
                        Text("home.empty.detail")
                    } actions: {
                        Button("team.create") { showingCreateTeam = true }
                            .buttonStyle(.borderedProminent)
                    }
                }
            }
            .brandScreen()
            .navigationTitle(Text("app.name"))
            .toolbar(team == nil ? .hidden : .automatic, for: .navigationBar)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button { premiumReason = .info } label: {
                        Image(systemName: premium.isPremium ? "crown.fill" : "crown")
                    }
                    .accessibilityLabel(Text("premium.title"))
                }
            }
            .sheet(isPresented: $showingCreateTeam) {
                CreateTeamView()
            }
            .sheet(item: $premiumReason) { reason in
                PremiumView(reason: reason)
            }
            .onAppear { showingCreateTeam = teams.isEmpty }
        }
    }
}

private struct TeamDashboard: View {
    let team: Team
    let activeCount: Int
    let games: [Game]
    let storedGames: Int
    @Binding var premiumReason: PremiumReason?
    @Environment(PremiumStore.self) private var premium
    @State private var showingNewGame = false
    @State private var gameToDelete: Game?

    private static let recentCount = 5

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                HStack(spacing: 16) {
                    BrandMark(size: 68)
                    VStack(alignment: .leading, spacing: 4) {
                        Text(verbatim: team.name)
                            .font(.title.bold())
                            .accessibilityAddTraits(.isHeader)
                        Text(verbatim: String(format: NSLocalizedString("home.activePlayers", comment: ""), activeCount))
                            .font(.subheadline)
                            .opacity(0.8)
                    }
                    .foregroundStyle(.white)
                    Spacer(minLength: 0)
                }
                .padding(20)
                .background(Color.brandNight, in: RoundedRectangle(cornerRadius: 24, style: .continuous))

                Button {
                    if PremiumRules.canCreateGame(storedGames: storedGames, isPremium: premium.isPremium) {
                        showingNewGame = true
                    } else {
                        premiumReason = .gameLimit
                    }
                } label: {
                    Label("game.new", systemImage: "plus.circle.fill")
                        .font(.title3.bold())
                        .frame(maxWidth: .infinity, minHeight: 56)
                }
                .buttonStyle(.borderedProminent)
                .accessibilityIdentifier("home.newGame")

                NavigationLink {
                    TeamView(team: team)
                } label: {
                    Label("team.manage", systemImage: "person.3.sequence.fill")
                        .font(.headline)
                        .frame(maxWidth: .infinity, minHeight: 48)
                }
                .buttonStyle(.bordered)
                .accessibilityIdentifier("home.manageTeam")

                if !games.isEmpty {
                    VStack(alignment: .leading, spacing: 12) {
                        HStack(alignment: .firstTextBaseline) {
                            Text("games.previous")
                                .font(.headline)
                                .foregroundStyle(Color.brandInk)
                            Spacer()
                            if !premium.isPremium {
                                Text(verbatim: String(format: NSLocalizedString("home.freeCount", comment: ""),
                                                      min(storedGames, PremiumRules.freeGameLimit), PremiumRules.freeGameLimit))
                                    .font(.caption.weight(.semibold))
                                    .foregroundStyle(.secondary)
                            }
                        }
                        ForEach(games.prefix(Self.recentCount)) { game in
                            NavigationLink {
                                RotationView(game: game)
                            } label: {
                                GameRow(game: game)
                            }
                            .buttonStyle(.plain)
                            .contextMenu {
                                Button(role: .destructive) { gameToDelete = game } label: {
                                    Label("game.delete", systemImage: "trash")
                                }
                            }
                        }
                        if games.count > Self.recentCount {
                            NavigationLink {
                                GamesListView(teamID: team.id)
                            } label: {
                                Text(verbatim: String(format: NSLocalizedString("games.all", comment: ""), games.count))
                                    .font(.subheadline.weight(.semibold))
                                    .frame(maxWidth: .infinity, minHeight: 44)
                            }
                        }
                        Text("games.delete.hint")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                }
            }
            .frame(maxWidth: 650)
            .frame(maxWidth: .infinity)
            .padding()
        }
        .navigationDestination(isPresented: $showingNewGame) {
            NewGameView(team: team)
        }
        .deleteGameConfirmation(game: $gameToDelete)
    }
}

/// Every game of the team, swipe to delete.
struct GamesListView: View {
    let teamID: UUID
    @Query(sort: \Game.createdAt, order: .reverse) private var allGames: [Game]
    @State private var gameToDelete: Game?

    // Own query, so the list updates right after a delete.
    private var games: [Game] {
        allGames.filter { $0.teamID == teamID }.sorted { $0.displayDate > $1.displayDate }
    }

    var body: some View {
        List {
            ForEach(games) { game in
                NavigationLink {
                    RotationView(game: game)
                } label: {
                    GameRow(game: game, card: false)
                }
                .swipeActions {
                    Button(role: .destructive) { gameToDelete = game } label: {
                        Label("game.delete", systemImage: "trash")
                    }
                }
            }
        }
        .brandList()
        .navigationTitle(Text("games.previous"))
        .deleteGameConfirmation(game: $gameToDelete)
    }
}

struct GameRow: View {
    let game: Game
    var card = true

    private var dateStyle: Date.FormatStyle {
        if game.scheduledAt == nil { return Date.FormatStyle.dateTime.day().month(.wide).year() }
        return Date.FormatStyle.dateTime.weekday(.abbreviated).day().month(.abbreviated).hour().minute()
    }

    var body: some View {
        let row = HStack(spacing: 14) {
            Image(systemName: game.isLocked ? "lock.fill" : "calendar")
                .font(.title3)
                .foregroundStyle(Color.accentColor)
                .frame(width: 32)
            VStack(alignment: .leading, spacing: 3) {
                Text(verbatim: MatchTitle.text(for: game))
                    .font(.body.weight(.semibold))
                    .foregroundStyle(Color.brandInk)
                Text(game.displayDate, format: dateStyle)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }
            Spacer()
            if let stars = game.reviewStars {
                HStack(spacing: 2) {
                    Image(systemName: "star.fill").foregroundStyle(Color.brandStar)
                    Text(verbatim: "\(stars)").monospacedDigit()
                }
                .font(.subheadline.weight(.semibold))
                .accessibilityElement(children: .ignore)
                .accessibilityLabel(Text(verbatim: String(format: NSLocalizedString("review.stars.a11y", comment: ""), stars)))
            }
            if card {
                Image(systemName: "chevron.right").font(.caption).foregroundStyle(.secondary)
            }
        }
        if card { row.brandCard(padding: 16) } else { row }
    }
}

extension View {
    /// Asks before deleting a game; deletion cannot be undone.
    func deleteGameConfirmation(game: Binding<Game?>) -> some View {
        modifier(DeleteGameConfirmation(game: game))
    }
}

private struct DeleteGameConfirmation: ViewModifier {
    @Environment(\.modelContext) private var context
    @Binding var game: Game?

    func body(content: Content) -> some View {
        content.confirmationDialog(Text("game.delete.title"), isPresented: Binding(
            get: { game != nil },
            set: { if !$0 { game = nil } }
        ), titleVisibility: .visible) {
            Button("game.delete", role: .destructive) {
                if let game { context.delete(game); try? context.save() }
                game = nil
            }
            Button("cancel", role: .cancel) { game = nil }
        } message: {
            Text("game.delete.message")
        }
    }
}

/// "Team – Opponent" when an opponent is known, otherwise the team name.
enum MatchTitle {
    static func text(for game: Game) -> String {
        guard let opponent = game.opponent else { return game.teamName }
        return String(format: NSLocalizedString("match.versus", comment: ""), game.teamName, opponent)
    }
}

private struct CreateTeamView: View {
    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss
    @State private var name = ""

    private var trimmed: String { name.trimmingCharacters(in: .whitespacesAndNewlines) }

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    HStack {
                        Spacer()
                        BrandMark(size: 88)
                        Spacer()
                    }
                    .listRowBackground(Color.clear)
                }
                Section("team.section") {
                    TextField("team.name", text: $name)
                        .textInputAutocapitalization(.words)
                        .submitLabel(.done)
                        .accessibilityIdentifier("team.name")
                }
                Section {
                    Text("team.create.help")
                        .foregroundStyle(.secondary)
                }
            }
            .brandList()
            .navigationTitle(Text("team.new"))
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("team.create") {
                        context.insert(Team(name: trimmed))
                        try? context.save()
                        dismiss()
                    }
                    .disabled(trimmed.isEmpty)
                    .accessibilityIdentifier("team.create")
                }
            }
        }
    }
}
