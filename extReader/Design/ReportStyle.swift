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
    static let cardBackground = Color(.secondarySystemGroupedBackground)
    static let chipBackground = Color(.tertiarySystemFill)
    static let cardRadius: CGFloat = 16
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

extension View {
    /// The single card container used on the report screens.
    func reportCard(padding: CGFloat = 0) -> some View {
        self
            .padding(padding)
            .background(ReportStyle.cardBackground, in: RoundedRectangle(cornerRadius: ReportStyle.cardRadius, style: .continuous))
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
