//
//  HistoryItemView.swift
//  extReader
//
//  Created by Renato Dias on 21/11/25.
//

import SwiftUI

/// One report row, laid out like the file rows on the upload screen:
/// icon tile, date and count on the left, total and chevron on the right.
/// One report row: a calendar-style date tile, the total in the rounded money font,
/// and the transaction count with the year underneath.
struct HistoryItemView: View {
    let report: ReportSummary
    let isLoading: Bool

    private var subtitle: String {
        guard let date = report.createdDate else { return report.formattedCount }
        return "\(report.formattedCount) · \(Noturno.date(date, "yyyy"))"
    }

    var body: some View {
        HStack(spacing: 14) {
            HistoryDateTile(date: report.createdDate)

            VStack(alignment: .leading, spacing: 3) {
                Text(report.formattedTotal)
                    .moneyFont(18)
                    .foregroundStyle(.primary)
                    .lineLimit(1)
                Text(subtitle)
                    .font(.footnote)
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
            }

            Spacer(minLength: 8)

            Group {
                if isLoading {
                    ProgressView()
                        .controlSize(.small)
                        .tint(ReportStyle.brand)
                } else {
                    Image(systemName: "chevron.right")
                        .font(.footnote.weight(.semibold))
                        .foregroundStyle(.tertiary)
                }
            }
            .frame(width: 16)
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 12)
        .frame(maxWidth: .infinity, alignment: .leading)
        .contentShape(Rectangle())
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Relatório de \(report.formattedCreatedAt), \(report.formattedTotal), \(report.formattedCount)")
        .accessibilityHint(isLoading ? "Carregando" : "Abre o relatório")
    }
}

/// Small calendar leaf: month on top in brand green, day number below.
private struct HistoryDateTile: View {
    let date: Date?
    @ScaledMetric(relativeTo: .body) private var width: CGFloat = 46

    var body: some View {
        VStack(spacing: 0) {
            Text(date.map { Noturno.date($0, "MMM").uppercased() } ?? "—")
                .font(.caption2.weight(.heavy))
                .tracking(0.6)
                .foregroundStyle(.secondary)
            Text(date.map { Noturno.date($0, "dd") } ?? "··")
                .font(.system(.title3, design: .rounded).weight(.heavy))
                .monospacedDigit()
                .foregroundStyle(.primary)
        }
        .frame(width: width, height: width + 4)
        .background(
            RoundedRectangle(cornerRadius: 12, style: .continuous)
                .fill(LinearGradient(colors: [.white.opacity(0.10), .white.opacity(0.04)], startPoint: .top, endPoint: .bottom))
        )
        .overlay(
            RoundedRectangle(cornerRadius: 12, style: .continuous)
                .strokeBorder(LinearGradient(colors: [.white.opacity(0.22), .white.opacity(0.04)], startPoint: .top, endPoint: .bottom), lineWidth: 1)
        )
        .accessibilityHidden(true)
    }
}
