import SwiftUI

/// Brand palette, defined as color sets with light and dark variants by scripts/generate_assets.py.
/// See docs/DESIGN.md. Asset symbol generation is off, so these are the only accessors.
extension Color {
    /// Navy of the logo; text and badges. Turns light in dark mode.
    static let brandInk = Color("BrandInk")
    /// Fixed deep navy for the hero header and game mode, in both modes.
    static let brandNight = Color("BrandNight")
    /// Warm court-floor tone behind all screens.
    static let brandBackground = Color("BrandBackground")
    /// Cards on top of the background.
    static let brandSurface = Color("BrandSurface")
    /// Player comes on.
    static let brandIn = Color("BrandIn")
    /// Player goes off.
    static let brandOut = Color("BrandOut")
    /// Star rating.
    static let brandStar = Color("BrandStar")
}

private struct BrandCard: ViewModifier {
    let padding: CGFloat

    func body(content: Content) -> some View {
        content
            .padding(padding)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(Color.brandSurface, in: RoundedRectangle(cornerRadius: 20, style: .continuous))
            .shadow(color: Color.black.opacity(0.06), radius: 10, y: 4)
    }
}

extension View {
    func brandCard(padding: CGFloat = 20) -> some View { modifier(BrandCard(padding: padding)) }

    func brandScreen() -> some View {
        background(Color.brandBackground.ignoresSafeArea())
    }

    /// For List and Form: hide the system grouped background and show the brand background.
    func brandList() -> some View {
        scrollContentBackground(.hidden).background(Color.brandBackground.ignoresSafeArea())
    }
}

/// The logo: an orange basketball carrying the snake line of the rotation.
struct BrandMark: View {
    var size: CGFloat = 64

    var body: some View {
        Image("BrandMark")
            .resizable()
            .scaledToFit()
            .frame(width: size, height: size)
            .accessibilityHidden(true)
    }
}

/// Read-only or tappable 1-5 star row.
struct StarRating: View {
    @Binding var stars: Int
    var isEditable = true
    var size: Font = .title

    var body: some View {
        HStack(spacing: 6) {
            ForEach(GameReview.starRange, id: \.self) { value in
                let symbol = Image(systemName: value <= stars ? "star.fill" : "star")
                    .font(size)
                    .foregroundStyle(value <= stars ? Color.brandStar : Color.secondary)
                if isEditable {
                    Button { stars = value } label: { symbol.frame(minWidth: 44, minHeight: 44) }
                        .buttonStyle(.borderless)
                        .accessibilityLabel(Text(verbatim: String(format: NSLocalizedString("review.stars.a11y", comment: ""), value)))
                        .accessibilityAddTraits(value == stars ? .isSelected : [])
                        .accessibilityIdentifier("review.star.\(value)")
                } else {
                    symbol
                }
            }
        }
        .modifier(StarAccessibility(isEditable: isEditable, stars: stars))
    }
}

/// Editable: every star is its own button ("4 van 5 sterren"). Read-only: one combined label.
private struct StarAccessibility: ViewModifier {
    let isEditable: Bool
    let stars: Int

    func body(content: Content) -> some View {
        if isEditable {
            content.accessibilityElement(children: .contain)
        } else {
            content
                .accessibilityElement(children: .ignore)
                .accessibilityLabel(Text(verbatim: String(format: NSLocalizedString("review.stars.a11y", comment: ""), stars)))
        }
    }
}

/// Compact skill level next to a player name (premium).
struct SkillBadge: View {
    let skill: Int

    var body: some View {
        HStack(spacing: 2) {
            Image(systemName: "star.fill").foregroundStyle(Color.brandStar)
            Text(verbatim: "\(SkillLevel.value(skill))").monospacedDigit()
        }
        .font(.caption.weight(.semibold))
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text(verbatim: String(format: NSLocalizedString("player.skill.a11y", comment: ""), SkillLevel.value(skill))))
    }
}
