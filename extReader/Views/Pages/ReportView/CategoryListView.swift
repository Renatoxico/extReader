//
//  CategoryListView.swift
//  extReader
//
//  Created by Renato Dias on 07/09/25.
//
import SwiftUI

struct CategoryListView: View {
    let category: String
    let expenses: [DetailedExpense]
    let total: Double

    var body: some View {
        ZStack {
            BackgroundView()
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    // Total
                    VStack(alignment: .leading, spacing: 4) {
                        Text("Total")
                            .font(.subheadline.weight(.medium))
                            .foregroundStyle(.secondary)
                        Text(total.brl)
                            .font(.system(size: 34, weight: .bold, design: .rounded))
                            .monospacedDigit()
                            .foregroundStyle(.primary)
                            .lineLimit(1)
                            .minimumScaleFactor(0.6)
                        Text("\(expenses.count) \(expenses.count == 1 ? "despesa" : "despesas")")
                            .font(.footnote)
                            .foregroundStyle(.secondary)
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)

                    // Expenses
                    VStack(spacing: 0) {
                        ForEach(Array(expenses.enumerated()), id: \.offset) { index, expense in
                            NavigationLink(destination: ExpenseDetailView(expense: expense)) {
                                ExpenseListItemView(expense: expense)
                            }
                            .buttonStyle(.plain)

                            if index < expenses.count - 1 {
                                Divider().padding(.leading, 14 + ReportStyle.iconSize + 12)
                            }
                        }
                    }
                    .reportCard()
                }
                .padding(.horizontal, ReportStyle.screenPadding)
                .padding(.vertical, 16)
            }
        }
        .navigationTitle(category)
        .navigationBarTitleDisplayMode(.inline)
    }
}

#Preview {
    let mocks: [DetailedExpense] = [.mock, .mock]
    NavigationStack {
        CategoryListView(category: "Outros", expenses: mocks, total: 100.00)
    }
    .environmentObject(ExpenseReportState())
    .preferredColorScheme(.dark)
}
