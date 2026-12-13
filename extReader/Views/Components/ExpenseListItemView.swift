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

    var body: some View {
        let category = expense.category ?? ""
        HStack(spacing: 12) {
            CategoryIcon(category: category)

            VStack(alignment: .leading, spacing: 2) {
                Text(expense.expenseName)
                    .font(.body.weight(.medium))
                    .foregroundStyle(.primary)
                    .lineLimit(1)
                Text("\(expense.date) · \(category.categoryShortName)")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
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
        .contentShape(Rectangle())
        .accessibilityElement(children: .combine)
    }
}

#Preview {
    ExpenseListItemView(expense: .mock)
        .reportCard()
        .padding()
        .preferredColorScheme(.dark)
}
