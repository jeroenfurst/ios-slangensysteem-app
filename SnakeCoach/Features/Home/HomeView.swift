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
                    ScrollView {
                        VStack(alignment: .leading, spacing: 24) {
                            VStack(alignment: .leading, spacing: 8) {
                                Text(team.name).font(.largeTitle.bold())
                                Label("\(allPlayers.filter { $0.teamID == team.id && $0.isActive }.count) actieve spelers", systemImage: "person.3")
                                    .foregroundStyle(.secondary)
                            }
                            NavigationLink {
                                NewGameView(team: team)
                            } label: {
                                Label("Nieuwe wedstrijd", systemImage: "plus.circle.fill")
                                    .font(.title3.bold())
                                    .frame(maxWidth: .infinity, minHeight: 56)
                            }
                            .buttonStyle(.borderedProminent)

                            NavigationLink {
                                TeamView(team: team)
                            } label: {
                                Label("Team beheren", systemImage: "person.3.sequence")
                                    .frame(maxWidth: .infinity, minHeight: 44)
                            }
                            .buttonStyle(.bordered)

                            let games = allGames.filter { $0.teamID == team.id }
                            if !games.isEmpty {
                                VStack(alignment: .leading, spacing: 12) {
                                    Text("Eerdere wedstrijden").font(.headline)
                                    ForEach(games.prefix(8)) { game in
                                        NavigationLink {
                                            RotationView(game: game)
                                        } label: {
                                            HStack {
                                                Image(systemName: "calendar")
                                                Text(game.createdAt, format: .dateTime.day().month(.wide).year())
                                                Spacer()
                                                Image(systemName: "chevron.right").font(.caption)
                                            }
                                            .padding()
                                            .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 14))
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
                } else {
                    ContentUnavailableView("Maak je team aan", systemImage: "person.3", description: Text("Voeg je spelers toe en maak daarna in een paar tikken een slangenwissel."))
                }
            }
            .navigationTitle("Slangenwissel")
            .sheet(isPresented: $showingCreateTeam) {
                CreateTeamView()
                    .interactiveDismissDisabled(teams.isEmpty)
            }
            .onAppear { showingCreateTeam = teams.isEmpty }
        }
    }
}

private struct CreateTeamView: View {
    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss
    @State private var name = ""

    var body: some View {
        NavigationStack {
            Form {
                Section("Team") {
                    TextField("Teamnaam", text: $name)
                        .textInputAutocapitalization(.words)
                        .submitLabel(.done)
                }
                Section {
                    Text("Je kunt straks spelers toevoegen en de volgorde instellen.")
                        .foregroundStyle(.secondary)
                }
            }
            .navigationTitle("Nieuw team")
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Maak team") {
                        context.insert(Team(name: name.trimmingCharacters(in: .whitespacesAndNewlines)))
                        try? context.save()
                        dismiss()
                    }
                    .disabled(name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                }
            }
        }
    }
}
