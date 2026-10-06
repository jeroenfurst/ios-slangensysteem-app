import SwiftUI

struct PlayerLabel: View {
    let name: String
    let jerseyNumber: String?

    var body: some View {
        HStack(spacing: 10) {
            if let jerseyNumber, !jerseyNumber.isEmpty {
                Text(jerseyNumber)
                    .font(.caption.weight(.bold).monospacedDigit())
                    .foregroundStyle(.white)
                    .frame(minWidth: 34, minHeight: 34)
                    .background(.tint, in: RoundedRectangle(cornerRadius: 9))
                    .accessibilityHidden(true)
            }
            Text(name)
                .font(.body.weight(.medium))
            Spacer(minLength: 0)
        }
        .accessibilityElement(children: .combine)
        .accessibilityLabel(jerseyNumber.map { "\(name), rugnummer \($0)" } ?? name)
    }
}
