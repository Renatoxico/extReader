//
//  GroupedExpenseView.swift
//  extReader
//
//  Created by Renato Dias on 29/06/25.
//

import SwiftUI

/// One grouped expense row: icon, name and category on the left, total and count on the right.
struct GroupedExpenseListItemView: View {
    let expense: GroupedExpense
    var showsChevron = true

    var body: some View {
        HStack(spacing: 12) {
            CategoryIcon(category: expense.category)

            VStack(alignment: .leading, spacing: 2) {
                Text(expense.expenseName)
                    .font(.body.weight(.medium))
                    .foregroundStyle(.primary)
                    .lineLimit(1)
                Text(expense.category.isUncategorized ? "Sem categoria – toque para classificar" : expense.category.categoryShortName)
                    .font(.footnote)
                    .foregroundStyle(expense.category.isUncategorized ? ReportStyle.brand : Color.secondary)
                    .lineLimit(1)
            }

            Spacer(minLength: 8)

            VStack(alignment: .trailing, spacing: 2) {
                Text(expense.total.brl)
                    .moneyStyle()
                Text(expense.instances == 1 ? "1 compra" : "\(expense.instances) compras")
                    .font(.footnote)
                    .monospacedDigit()
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
            }
            .layoutPriority(1)

            if showsChevron {
                Image(systemName: "chevron.right")
                    .font(.footnote.weight(.semibold))
                    .foregroundStyle(.tertiary)
            }
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 12)
        .categoryWash(expense.category)
        .contentShape(Rectangle())
        .accessibilityElement(children: .combine)
    }
}

#if DEBUG
#Preview {
    VStack(spacing: 0) {
        GroupedExpenseListItemView(expense: GroupedExpense(expenseName: "Mercado Central", total: 248.90, instances: 2, category: "Supermercado"))
        Divider().padding(.leading, 62)
        GroupedExpenseListItemView(expense: GroupedExpense(expenseName: "PIX Enviado", total: 120, instances: 1, category: ""))
    }
    .reportCard()
    .padding()
    .preferredColorScheme(.dark)
}
#endif
