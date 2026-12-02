import SwiftUI

struct PlayerLabel: View {
    let name: String
    let jerseyNumber: String?
    var font: Font = .body.weight(.medium)

    var body: some View {
        HStack(spacing: 12) {
            JerseyBadge(number: jerseyNumber)
            Text(verbatim: name)
                .font(font)
                .foregroundStyle(Color.brandInk)
            Spacer(minLength: 0)
        }
        .accessibilityElement(children: .combine)
        .accessibilityLabel(Text(verbatim: Self.accessibilityText(name: name, jerseyNumber: jerseyNumber)))
    }

    static func accessibilityText(name: String, jerseyNumber: String?) -> String {
        guard let jerseyNumber, !jerseyNumber.isEmpty else { return name }
        return String(format: NSLocalizedString("player.a11y.jersey", comment: ""), name, jerseyNumber)
    }
}

/// Shirt number on a navy jersey tile; an empty tile keeps names aligned.
struct JerseyBadge: View {
    let number: String?

    var body: some View {
        Text(verbatim: number ?? "")
            .font(.callout.weight(.heavy).monospacedDigit())
            .foregroundStyle(Color.brandBackground)
            .frame(width: 38, height: 38)
            .background(Color.brandInk.opacity(number == nil ? 0.15 : 1),
                        in: RoundedRectangle(cornerRadius: 10, style: .continuous))
            .accessibilityHidden(true)
    }
}
