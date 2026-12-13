//
//  StatCard.swift
//  extReader
//
//  Created by Renato Dias on 22/11/25.
//
import SwiftUI

struct StatCard: View {
    let title: String
    let mainValue: String
    let subValue: String
    let icon: String
    let accentColor: Color

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack(alignment: .top) {
                Image(systemName: icon)
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundStyle(accentColor)
                    .frame(width: 34, height: 34)
                    .background(accentColor.opacity(0.16), in: Circle())
                Spacer()
                Image(systemName: "chevron.right")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(.tertiary)
            }

            Spacer(minLength: 12)

            Text(title)
                .font(.caption.weight(.medium))
                .foregroundStyle(.secondary)
                .lineLimit(1)
                .minimumScaleFactor(0.85)

            Text(mainValue)
                .font(.system(.title3, design: .rounded).weight(.bold))
                .monospacedDigit()
                .foregroundStyle(.primary)
                .lineLimit(1)
                .minimumScaleFactor(0.7)
                .padding(.top, 2)

            Text(subValue)
                .font(.caption)
                .foregroundStyle(.secondary)
                .lineLimit(1)
                .padding(.top, 1)
        }
        .padding(14)
        .frame(maxWidth: .infinity, minHeight: 140, alignment: .topLeading)
        .background(ReportStyle.cardBackground, in: RoundedRectangle(cornerRadius: ReportStyle.cardRadius, style: .continuous))
        .contentShape(RoundedRectangle(cornerRadius: ReportStyle.cardRadius, style: .continuous))
        .accessibilityElement(children: .combine)
    }
}

#Preview {
    StatCard(
        title: "Maior Compra",
        mainValue: "R$ 2.499,00",
        subValue: "Apple Store",
        icon: "crown.fill",
        accentColor: .orange
    )
    .frame(width: 180)
    .preferredColorScheme(.dark)
}
