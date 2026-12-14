//
//  HistoryItemView.swift
//  extReader
//
//  Created by Renato Dias on 21/11/25.
//

import SwiftUI

/// One report row, laid out like the file rows on the upload screen:
/// icon tile, date and count on the left, total and chevron on the right.
struct HistoryItemView: View {
    let report: ReportSummary
    let isLoading: Bool

    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: "doc.text.fill")
                .font(.system(size: 16, weight: .semibold))
                .foregroundStyle(ReportStyle.brand)
                .frame(width: ReportStyle.iconSize, height: ReportStyle.iconSize)
                .background(ReportStyle.brand.opacity(0.14), in: RoundedRectangle(cornerRadius: 9, style: .continuous))
                .accessibilityHidden(true)

            VStack(alignment: .leading, spacing: 2) {
                Text(report.formattedCreatedAt)
                    .font(.body.weight(.medium))
                    .foregroundStyle(.primary)
                    .lineLimit(1)
                Text(report.formattedCount)
                    .font(.footnote)
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
            }

            Spacer(minLength: 8)

            Text(report.formattedTotal)
                .moneyStyle(.body.weight(.semibold))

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
        .accessibilityElement(children: .combine)
        .accessibilityHint(isLoading ? "Carregando" : "Abre o relatório")
    }
}
