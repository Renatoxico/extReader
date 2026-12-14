//
//  ExpenseItemView.swift
//  extReader
//
//  Created by Renato Dias on 25/06/25.
//

import SwiftUI

/// One single expense row: icon, name and date on the left, value on the right.
struct ExpenseListItemView: View {
    let expense: DetailedExpense
    @EnvironmentObject private var state: ExpenseReportState

    var body: some View {
        let category = expense.category ?? ""
        HStack(spacing: 12) {
            CategoryIcon(category: category)

            VStack(alignment: .leading, spacing: 2) {
                HStack(spacing: 6) {
                    Text(expense.expenseName)
                        .font(.body.weight(.medium))
                        .foregroundStyle(.primary)
                        .lineLimit(1)
                    if state.needsReview(expense) {
                        ReviewBadge()
                    }
                }
                subtitle(category: category)
                    .font(.footnote)
                    .lineLimit(1)
            }

            Spacer(minLength: 8)

            Text(expense.value.brl)
                .moneyStyle()
                .layoutPriority(1)

            Image(systemName: "chevron.right")
                .font(.footnote.weight(.semibold))
                .foregroundStyle(.tertiary)
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 12)
        .categoryWash(category)
        .contentShape(Rectangle())
        .accessibilityElement(children: .combine)
    }

    private func subtitle(category: String) -> Text {
        let date = Text("\(expense.date) · ").foregroundColor(.secondary)
        if category.isUncategorized {
            return date + Text("Sem categoria – toque para classificar").foregroundColor(ReportStyle.brand)
        }
        return date + Text(category.categoryShortName).foregroundColor(.secondary)
    }
}

/// Small orange tag for rows the parser could not verify.
struct ReviewBadge: View {
    var body: some View {
        Text("Conferir")
            .font(.caption2.weight(.bold))
            .foregroundStyle(.orange)
            .padding(.horizontal, 6)
            .padding(.vertical, 2)
            .background(Color.orange.opacity(0.16), in: Capsule())
            .fixedSize()
            .accessibilityLabel("Valor para conferir")
    }
}

#Preview {
    ExpenseListItemView(expense: .mock)
        .reportCard()
        .padding()
        .environmentObject(ExpenseReportState())
        .preferredColorScheme(.dark)
}
