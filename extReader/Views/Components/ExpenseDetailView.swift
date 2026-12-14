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
            VStack(spacing: 16) {
                if state.needsReview(expense) {
                    ReviewNotice { withAnimation(.snappy) { state.acknowledge(expense) } }
                        .transition(.opacity.combined(with: .move(edge: .top)))
                }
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
                .reportCard(tint: (expense.category ?? "").isUncategorized ? nil : Color.forCategory(expense.category ?? ""))
                // Change category / delete (expense editing).
                .modifier(NightExpenseActions(detail: detail, showButtons: true))
            }
        }
        .padding()
        .navigationTitle("Detalhes")
        .navigationBarTitleDisplayMode(.inline)
    }

}

/// Shown on an expense the parser could not verify against the document.
private struct ReviewNotice: View {
    var onConfirm: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Label("Confira este valor", systemImage: "exclamationmark.circle.fill")
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(.orange)
            Text("Não conseguimos confirmar este lançamento com o total do documento. Compare com o app do banco: se estiver errado, exclua e adicione o valor certo.")
                .font(.footnote)
                .foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)
            Button(action: onConfirm) {
                Label("Está certo", systemImage: "checkmark")
                    .font(.footnote.weight(.semibold))
                    .foregroundStyle(ReportStyle.brand)
                    .padding(.horizontal, 12)
                    .frame(height: 30)
                    .background(ReportStyle.brand.opacity(0.14), in: Capsule())
            }
            .buttonStyle(.plain)
        }
        .padding(14)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color.orange.opacity(0.1), in: RoundedRectangle(cornerRadius: ReportStyle.cardRadius, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: ReportStyle.cardRadius, style: .continuous)
                .strokeBorder(Color.orange.opacity(0.25), lineWidth: 1)
        )
    }
}

#Preview {
    NavigationStack {
        ExpenseDetailView(expense: .mock)
    }
    .environmentObject(ExpenseReportState())
}
