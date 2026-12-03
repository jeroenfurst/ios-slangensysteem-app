import SwiftUI

/// Why the premium sheet was opened; shown as the first line.
enum PremiumReason: String, Identifiable {
    case gameLimit, skills, strategy, info
    var id: String { rawValue }
}

struct PremiumView: View {
    @Environment(PremiumStore.self) private var premium
    @Environment(\.dismiss) private var dismiss
    let reason: PremiumReason

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 22) {
                    BrandMark(size: 96)
                    VStack(spacing: 6) {
                        Text("premium.title")
                            .font(.title.bold())
                            .foregroundStyle(Color.brandInk)
                        reasonText
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                            .multilineTextAlignment(.center)
                    }
                    VStack(alignment: .leading, spacing: 14) {
                        feature("infinity", Text("premium.feature.games"))
                        feature("star.leadinghalf.filled", Text("premium.feature.skills"))
                        feature("scalemass.fill", Text("premium.feature.strategies"))
                    }
                    .brandCard()

                    if premium.isPremium {
                        Label("premium.owned", systemImage: "checkmark.seal.fill")
                            .font(.headline)
                            .foregroundStyle(Color.brandIn)
                    } else {
                        Button {
                            Task { await premium.purchase() }
                        } label: {
                            Group {
                                if premium.isPurchasing {
                                    ProgressView()
                                } else if let product = premium.product {
                                    Text(verbatim: String(format: NSLocalizedString("premium.buy", comment: ""), product.displayPrice))
                                } else {
                                    Text("premium.unavailable")
                                }
                            }
                            .font(.headline)
                            .frame(maxWidth: .infinity, minHeight: 50)
                        }
                        .buttonStyle(.borderedProminent)
                        .disabled(premium.product == nil || premium.isPurchasing)
                        .accessibilityIdentifier("premium.buy")

                        Button("premium.restore") { Task { await premium.restore() } }
                            .font(.subheadline)
                    }
                    Text("premium.footnote")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .multilineTextAlignment(.center)
                }
                .frame(maxWidth: 520)
                .frame(maxWidth: .infinity)
                .padding()
            }
            .brandScreen()
            .toolbar {
                ToolbarItem(placement: .confirmationAction) { Button("close") { dismiss() } }
            }
            .task { if premium.product == nil { await premium.load() } }
            .onChange(of: premium.isPremium) { _, owned in if owned && reason != .info { dismiss() } }
            .alert(Text("error.title"), isPresented: Binding(
                get: { premium.errorMessage != nil },
                set: { if !$0 { premium.errorMessage = nil } }
            )) {
                Button("ok", role: .cancel) { premium.errorMessage = nil }
            } message: {
                Text(verbatim: premium.errorMessage ?? "")
            }
        }
    }

    @ViewBuilder
    private var reasonText: some View {
        switch reason {
        case .gameLimit:
            Text(verbatim: String(format: NSLocalizedString("premium.reason.gameLimit", comment: ""), PremiumRules.freeGameLimit))
        case .skills: Text("premium.reason.skills")
        case .strategy: Text("premium.reason.strategy")
        case .info: Text("premium.reason.info")
        }
    }

    private func feature(_ symbol: String, _ text: Text) -> some View {
        HStack(alignment: .top, spacing: 12) {
            Image(systemName: symbol)
                .font(.title3)
                .foregroundStyle(Color.accentColor)
                .frame(width: 28)
            text.foregroundStyle(Color.brandInk)
        }
    }
}

/// Small lock badge for premium-only controls.
struct PremiumBadge: View {
    var body: some View {
        Label("premium.badge", systemImage: "lock.fill")
            .font(.caption2.weight(.bold))
            .padding(.horizontal, 8)
            .padding(.vertical, 3)
            .background(Color.accentColor.opacity(0.15), in: Capsule())
            .foregroundStyle(Color.accentColor)
    }
}
