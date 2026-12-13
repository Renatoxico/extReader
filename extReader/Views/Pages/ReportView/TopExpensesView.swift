//
//  TopExpensesView.swift
//  extReader
//
//  Created by Renato Dias on 02/11/25.
//

import SwiftUI

struct TopExpensesView: View {
    let groupedList: [GroupedExpense]
    let allExpenses: [DetailedExpense]

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            ReportSectionHeader(title: "Maiores Despesas")
            GroupedExpenseRows(groupedList: groupedList, allExpenses: allExpenses)
        }
    }
}

/// Grouped expenses inside one card, separated by inset dividers.
struct GroupedExpenseRows: View {
    let groupedList: [GroupedExpense]
    let allExpenses: [DetailedExpense]

    var body: some View {
        VStack(spacing: 0) {
            ForEach(Array(groupedList.enumerated()), id: \.element.id) { index, expense in
                let expenses = allExpenses.filter { $0.expenseName == expense.expenseName }
                NavigationLink {
                    if expense.instances == 1, let single = expenses.first {
                        ExpenseDetailView(expense: single)
                    } else {
                        CategoryListView(category: expense.expenseName, expenses: expenses, total: expense.total)
                    }
                } label: {
                    GroupedExpenseListItemView(expense: expense)
                }
                .buttonStyle(.plain)

                if index < groupedList.count - 1 {
                    Divider().padding(.leading, 14 + ReportStyle.iconSize + 12)
                }
            }
        }
        .reportCard()
    }
}

#if DEBUG
#Preview {
    NavigationStack {
        ExpenseDashboardView(report: .preview)
    }
    .environmentObject(ExpenseReportState())
}
#endif
