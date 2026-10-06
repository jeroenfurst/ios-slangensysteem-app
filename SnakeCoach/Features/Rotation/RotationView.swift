import SwiftUI

struct RotationView: View {
    let game: Game
    @State private var selection = 0
    @State private var showingGameMode = false

    private var snapshot: GameSnapshot? { game.snapshot }

    var body: some View {
        Group {
            if let snapshot {
                ScrollView {
                    VStack(alignment: .leading, spacing: 24) {
                        Text(game.teamName)
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                        Picker("Weergave", selection: $selection) {
                            Text("Schema").tag(0)
                            Text("Per periode").tag(1)
                        }
                        .pickerStyle(.segmented)

                        if selection == 0 {
                            RotationMatrix(rotation: snapshot.rotation, orderedPlayers: snapshot.orderedPlayers)
                            ParticipationView(statistics: snapshot.rotation.playerStatistics)
                        } else {
                            ForEach(snapshot.rotation.periods, id: \.number) { period in
                                VStack(alignment: .leading, spacing: 12) {
                                    Text("Periode \(period.number)")
                                        .font(.title2.bold())
                                    ForEach(period.players) { player in
                                        PlayerLabel(name: player.name, jerseyNumber: player.jerseyNumber)
                                            .padding(.vertical, 3)
                                    }
                                }
                                .padding(20)
                                .frame(maxWidth: .infinity, alignment: .leading)
                                .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 18))
                            }
                            ParticipationView(statistics: snapshot.rotation.playerStatistics)
                        }
                    }
                    .frame(maxWidth: 800)
                    .frame(maxWidth: .infinity)
                    .padding()
                }
                .safeAreaInset(edge: .bottom) {
                    Button { showingGameMode = true } label: {
                        Label("Wedstrijdmodus", systemImage: "play.fill")
                            .font(.headline)
                            .frame(maxWidth: .infinity, minHeight: 52)
                    }
                    .buttonStyle(.borderedProminent)
                    .padding()
                    .background(.regularMaterial)
                }
                .sheet(isPresented: $showingGameMode) {
                    GameModeView(game: game, rotation: snapshot.rotation)
                }
            } else {
                ContentUnavailableView("Wedstrijd kan niet worden gelezen", systemImage: "exclamationmark.triangle")
            }
        }
        .navigationTitle("Slangenwissel")
        .navigationBarTitleDisplayMode(.inline)
    }
}

private struct RotationMatrix: View {
    let rotation: Rotation
    let orderedPlayers: [RotationPlayer]

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("8 periodes · 4 minuten").font(.headline)
            ScrollView(.horizontal) {
                Grid(alignment: .leading, horizontalSpacing: 8, verticalSpacing: 10) {
                    GridRow {
                        Text("Speler").frame(width: 115, alignment: .leading)
                        ForEach(1...8, id: \.self) { number in
                            Text("\(number)").font(.caption.bold()).frame(width: 29)
                        }
                    }
                    ForEach(orderedPlayers) { player in
                        GridRow {
                            Text(player.name)
                                .lineLimit(1)
                                .frame(width: 115, alignment: .leading)
                            ForEach(1...8, id: \.self) { number in
                                let playing = rotation.periods[number - 1].players.contains { $0.id == player.id }
                                Image(systemName: playing ? "circle.fill" : "minus")
                                    .font(.caption)
                                    .foregroundStyle(playing ? Color.accentColor : Color.secondary)
                                    .frame(width: 29, height: 30)
                                    .accessibilityLabel("\(player.name), periode \(number): \(playing ? "speelt" : "rust")")
                            }
                        }
                    }
                }
                .padding(16)
            }
            .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 18))
        }
    }
}

private struct ParticipationView: View {
    let statistics: [PlayerParticipation]

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Speeltijd").font(.title2.bold())
            ForEach(statistics, id: \.player.id) { item in
                HStack {
                    Text(item.player.name)
                    Spacer()
                    Text("\(item.periodsPlayed) periodes · \(item.minutesPlayed) min")
                        .foregroundStyle(.secondary)
                }
                .font(.subheadline)
            }
        }
        .padding(20)
        .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 18))
    }
}
