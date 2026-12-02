import SwiftUI
import SwiftData

struct HomeView: View {
    @Query(sort: \Team.createdAt) private var teams: [Team]
    @Query private var allPlayers: [Player]
    @Query(sort: \Game.createdAt, order: .reverse) private var allGames: [Game]
    @State private var showingCreateTeam = false

    private var team: Team? { teams.first }

    var body: some View {
        NavigationStack {
            Group {
                if let team {
                    TeamDashboard(team: team,
                                  activeCount: allPlayers.filter { $0.teamID == team.id && $0.isActive }.count,
                                  games: allGames.filter { $0.teamID == team.id }
                                      .sorted { $0.displayDate > $1.displayDate })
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
            .sheet(isPresented: $showingCreateTeam) {
                CreateTeamView()
            }
            .onAppear { showingCreateTeam = teams.isEmpty }
        }
    }
}

private struct TeamDashboard: View {
    let team: Team
    let activeCount: Int
    let games: [Game]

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

                NavigationLink {
                    NewGameView(team: team)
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
                        Text("games.previous")
                            .font(.headline)
                            .foregroundStyle(Color.brandInk)
                        ForEach(games.prefix(12)) { game in
                            NavigationLink {
                                RotationView(game: game)
                            } label: {
                                GameRow(game: game)
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }
            }
            .frame(maxWidth: 650)
            .frame(maxWidth: .infinity)
            .padding()
        }
    }
}

private struct GameRow: View {
    let game: Game

    private var dateStyle: Date.FormatStyle {
        if game.scheduledAt == nil { return Date.FormatStyle.dateTime.day().month(.wide).year() }
        return Date.FormatStyle.dateTime.weekday(.abbreviated).day().month(.abbreviated).hour().minute()
    }

    var body: some View {
        HStack(spacing: 14) {
            Image(systemName: game.status == .finished ? "flag.checkered" : "calendar")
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
                .accessibilityLabel(Text(verbatim: String(format: NSLocalizedString("review.stars.a11y", comment: ""), stars)))
            }
            Image(systemName: "chevron.right").font(.caption).foregroundStyle(.secondary)
        }
        .brandCard(padding: 16)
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
