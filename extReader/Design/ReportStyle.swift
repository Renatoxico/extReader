//
//  ReportStyle.swift
//  extReader
//
//  Shared look for the report screens: one card style, one icon size,
//  one money style and short category labels, so every list lines up.
//

import SwiftUI

enum ReportStyle {
    /// Brand green, used for actions and highlights (never for money spent).
    static let brand = Color(red: 16/255, green: 185/255, blue: 129/255)
    /// Neutral graphite glass; a card picks up color only from its category tint.
    static let cardBackground = Color(red: 19/255, green: 20/255, blue: 23/255)
    static let chipBackground = Color(.tertiarySystemFill)
    static let cardRadius: CGFloat = 20
    static let screenPadding: CGFloat = 16
    static let iconSize: CGFloat = 36
}

// MARK: - Category labels

extension String {
    /// True for the empty / missing category coming from the API.
    var isUncategorized: Bool {
        trimmingCharacters(in: .whitespaces).isEmpty || self == "?"
    }

    /// Full category name for display ("Sem categoria" instead of an empty string).
    var categoryDisplayName: String {
        isUncategorized ? "Sem categoria" : self
    }

    /// Short category label for chips, legends and subtitles:
    /// "Transporte / Auto" -> "Transporte", "" -> "Sem categoria".
    var categoryShortName: String {
        guard !isUncategorized else { return "Sem categoria" }
        return components(separatedBy: " / ").first?.trimmingCharacters(in: .whitespaces) ?? self
    }
}

// MARK: - Shared views

/// A small glossy tile: a color gradient, a symbol on top and a light top edge,
/// so icons read like app icons rather than bare symbols.
struct GlossyTile: View {
    let symbol: String
    let color: Color
    var size: CGFloat = ReportStyle.iconSize
    var glyph: Color = .white

    var body: some View {
        let shape = RoundedRectangle(cornerRadius: size * 0.3, style: .continuous)
        Image(systemName: symbol)
            .font(.system(size: size * 0.44, weight: .semibold))
            .symbolRenderingMode(.hierarchical)
            .foregroundStyle(glyph)
            .frame(width: size, height: size)
            .background(
                shape.fill(LinearGradient(colors: [color.mix(with: .white, by: 0.18), color.mix(with: .black, by: 0.28)],
                                          startPoint: .top, endPoint: .bottom))
            )
            .overlay(
                shape.strokeBorder(
                    LinearGradient(colors: [.white.opacity(0.45), .white.opacity(0.05)], startPoint: .top, endPoint: .bottom),
                    lineWidth: 0.75
                )
            )
            .shadow(color: color.opacity(0.35), radius: size * 0.12, y: size * 0.06)
            .accessibilityHidden(true)
    }
}

/// Category icon: a glossy tile in the category's color. Fixed frame, so rows align.
struct CategoryIcon: View {
    let category: String
    var size: CGFloat = ReportStyle.iconSize

    var body: some View {
        GlossyTile(symbol: .iconName(forCategory: category), color: .forCategory(category),
                   size: size, glyph: .categoryGlyph(category))
    }
}

extension Color {
    /// Glyph color on a category tile: dark on the light colors (yellow, mint), white elsewhere.
    static func categoryGlyph(_ category: String) -> Color {
        switch category {
        case "Lazer / Entretenimento / Pets", "Moradia / Contas":
            return .black.opacity(0.72)
        default:
            return .white
        }
    }

    /// Blends toward another color; a small stand-in for `Color.mix`, which needs iOS 18.
    func mix(with other: Color, by amount: Double) -> Color {
        let a = UIColor(self), b = UIColor(other)
        var (r1, g1, b1, a1): (CGFloat, CGFloat, CGFloat, CGFloat) = (0, 0, 0, 0)
        var (r2, g2, b2, a2): (CGFloat, CGFloat, CGFloat, CGFloat) = (0, 0, 0, 0)
        a.getRed(&r1, green: &g1, blue: &b1, alpha: &a1)
        b.getRed(&r2, green: &g2, blue: &b2, alpha: &a2)
        let t = CGFloat(amount)
        return Color(red: Double(r1 + (r2 - r1) * t), green: Double(g1 + (g2 - g1) * t),
                     blue: Double(b1 + (b2 - b1) * t), opacity: Double(a1 + (a2 - a1) * t))
    }
}

/// Section title used by every report page.
struct ReportSectionHeader: View {
    let title: String
    var subtitle: String? = nil

    var body: some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(title)
                .font(.title3.bold())
                .foregroundStyle(.primary)
            if let subtitle {
                Text(subtitle)
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

/// Selectable capsule used for sort and category filters.
struct FilterChip: View {
    let title: String
    var icon: String? = nil
    var trailingIcon: String? = nil
    let isSelected: Bool
    var tint: Color = ReportStyle.brand

    var body: some View {
        HStack(spacing: 5) {
            if let icon {
                Image(systemName: icon)
                    .font(.caption.weight(.semibold))
            }
            Text(title)
                .font(.subheadline.weight(isSelected ? .semibold : .regular))
                .lineLimit(1)
                .fixedSize()
            if let trailingIcon {
                Image(systemName: trailingIcon)
                    .font(.caption2.weight(.bold))
            }
        }
        .padding(.horizontal, 12)
        .frame(height: 32)
        .foregroundStyle(isSelected ? tint : Color.secondary)
        .background(
            Capsule().fill(isSelected ? tint.opacity(0.16) : ReportStyle.chipBackground)
        )
        .overlay(
            Capsule().strokeBorder(isSelected ? tint.opacity(0.35) : .clear, lineWidth: 1)
        )
        .contentShape(Capsule())
    }
}

/// The Somai card surface: a graphite glass fill, a soft glow from the top-leading corner
/// and a lit top edge that fades out. Pass a category color as `tint` to light the card
/// in that category's color; without one the light is neutral.
struct SomaiSurface: View {
    var radius: CGFloat = ReportStyle.cardRadius
    var tint: Color? = nil
    var emphasized = false

    var body: some View {
        let shape = RoundedRectangle(cornerRadius: radius, style: .continuous)
        let glow = tint ?? .white
        shape
            .fill(ReportStyle.cardBackground)
            .overlay(
                shape.fill(
                    RadialGradient(
                        colors: [glow.opacity(tint == nil ? 0.05 : (emphasized ? 0.30 : 0.16)), .clear],
                        center: .topLeading, startRadius: 0, endRadius: 260
                    )
                )
            )
            .overlay(
                shape.strokeBorder(
                    LinearGradient(
                        colors: [
                            (tint ?? .white).opacity(tint == nil ? 0.14 : (emphasized ? 0.65 : 0.38)),
                            Color.white.opacity(0.03),
                            .clear
                        ],
                        startPoint: .top, endPoint: .bottom
                    ),
                    lineWidth: 1
                )
            )
            .shadow(color: .black.opacity(0.35), radius: 14, y: 8)
    }
}

extension View {
    /// The single card container used across the app.
    func reportCard(padding: CGFloat = 0, tint: Color? = nil) -> some View {
        self
            .padding(padding)
            .background(SomaiSurface(tint: tint))
    }

    /// Money as shown in lists: tabular digits, never green.
    func moneyStyle(_ font: Font = .body.weight(.semibold)) -> some View {
        self
            .font(font)
            .monospacedDigit()
            .foregroundStyle(.primary)
            .lineLimit(1)
    }
}

// MARK: - Category wash

extension View {
    /// A wash of the category color behind a row's icon, fading out to the right.
    /// Rows without a real category get none.
    func categoryWash(_ category: String?, emphasized: Bool = false) -> some View {
        modifier(CategoryWash(category: category, emphasized: emphasized))
    }
}

private struct CategoryWash: ViewModifier {
    let category: String?
    let emphasized: Bool

    func body(content: Content) -> some View {
        if let category, !category.isUncategorized {
            let color = Color.forCategory(category)
            content.background(
                LinearGradient(
                    stops: [
                        .init(color: color.opacity(emphasized ? 0.30 : 0.16), location: 0),
                        .init(color: color.opacity(emphasized ? 0.10 : 0.04), location: 0.45),
                        .init(color: .clear, location: 0.8)
                    ],
                    startPoint: .leading, endPoint: .trailing
                )
            )
        } else {
            content
        }
    }
}
