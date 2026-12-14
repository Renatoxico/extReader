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
    /// Deep green-tinted surface, so cards read as Somai rather than stock grey boxes.
    static let cardBackground = Color(red: 14/255, green: 23/255, blue: 19/255)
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

/// Round category icon with a fixed frame, so rows align no matter the symbol.
struct CategoryIcon: View {
    let category: String
    var size: CGFloat = ReportStyle.iconSize

    var body: some View {
        let color = Color.forCategory(category)
        Image(systemName: .iconName(forCategory: category))
            .font(.system(size: size * 0.42, weight: .semibold))
            .foregroundStyle(color)
            .frame(width: size, height: size)
            .background(color.opacity(0.16), in: Circle())
            .accessibilityHidden(true)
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

/// The Somai card surface: green-tinted fill, a soft glow from the top-leading corner
/// and a lit top edge that fades out, instead of a flat box with a uniform border.
struct SomaiSurface: View {
    var radius: CGFloat = ReportStyle.cardRadius

    var body: some View {
        let shape = RoundedRectangle(cornerRadius: radius, style: .continuous)
        shape
            .fill(ReportStyle.cardBackground)
            .overlay(
                shape.fill(
                    RadialGradient(
                        colors: [ReportStyle.brand.opacity(0.10), .clear],
                        center: .topLeading, startRadius: 0, endRadius: 260
                    )
                )
            )
            .overlay(
                shape.strokeBorder(
                    LinearGradient(
                        colors: [Color.white.opacity(0.14), Color.white.opacity(0.03), .clear],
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
    func reportCard(padding: CGFloat = 0) -> some View {
        self
            .padding(padding)
            .background(SomaiSurface())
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
