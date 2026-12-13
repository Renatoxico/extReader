//
//  ExpenseDetailView.swift
//  extReader
//
//  Created by Renato Dias on 10/09/25.
//
import SwiftUI

struct ExpenseDetailView: View {
    let detail: DetailedExpense
    @EnvironmentObject private var state: ExpenseReportState

    init(expense: DetailedExpense) {
        self.detail = expense
    }

    /// Reflects edits (e.g. a new category) made while this screen is open.
    private var expense: DetailedExpense {
        guard let id = detail.expenseId else { return detail }
        return state.report?.AllExpenses.first { $0.expenseId == id } ?? detail
    }

    var body: some View {
        ScrollView {
            VStack(spacing: 20) {
                // Icon + Category
                CategoryIcon(category: expense.category ?? "", size: 72)
                    .padding(.top, 12)
                
                VStack(alignment: .leading, spacing: 12) {
                    
                    // Expense Name
                    VStack(alignment: .leading, spacing: 4) {
                        Text("Nome da Despesa")
                            .font(.caption)
                            .foregroundColor(.secondary)
                        Text(expense.expenseName)
                            .font(.title3)
                            .fontWeight(.semibold)
                    }
                    
                    // Category
                    VStack(alignment: .leading, spacing: 4) {
                        Text("Categoria")
                            .font(.caption)
                            .foregroundColor(.secondary)
                        Text((expense.category ?? "").categoryDisplayName)
                            .font(.body)
                    }
                    
                    Divider()
                    
                    // Value + Date
                    HStack {
                        VStack(alignment: .leading, spacing: 4) {
                            Text("Valor")
                                .font(.caption)
                                .foregroundColor(.secondary)
                            Text(expense.value.brl)
                                .font(.system(.title2, design: .rounded).weight(.bold))
                                .monospacedDigit()
                                .foregroundStyle(.primary)
                        }
                        
                        Spacer()
                        
                        VStack(alignment: .trailing, spacing: 4) {
                            Text("Data")
                                .font(.caption)
                                .foregroundColor(.secondary)
                            Text(expense.date)
                                .font(.body)
                        }
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding()
            }
            .padding()
            .frame(maxWidth: .infinity)
            .reportCard()
            // Change category / delete (expense editing).
            .modifier(NightExpenseActions(detail: detail, showButtons: true))
        }
        .padding()
        .navigationTitle("Detalhes")
        .navigationBarTitleDisplayMode(.inline)
    }

}

#Preview {
    NavigationStack {
        ExpenseDetailView(expense: .mock)
    }
    .environmentObject(ExpenseReportState())
}
