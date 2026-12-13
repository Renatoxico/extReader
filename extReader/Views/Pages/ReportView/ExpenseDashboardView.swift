//
//  ExpenseDashboardView.swift
//  extReader
//
//  Created by Renato Dias on 22/11/25.
//

import SwiftUI

struct ExpenseDashboardView: View {
    let report: ExpenseResponse
    let columns = [
        GridItem(.flexible(), spacing: 12),
        GridItem(.flexible(), spacing: 12)
    ]

    private var busyDay: NotableDay? {
        report.NotableDays.sorted { $0.transactions > $1.transactions }.first
    }
    private var expensiveDay: NotableDay? {
        report.NotableDays.sorted { $0.total > $1.total }.first
    }
    private var commonExpense: GroupedExpense? {
        report.SmartGroupExpenselist.sorted { $0.instances > $1.instances }.first
    }

    var body: some View {
        guard let busyDay, let expensiveDay, let commonExpense,
              let biggestExpense = report.BiggestSingularExpense else {
            return AnyView(
                VStack(spacing: 16) {
                    Image(systemName: "chart.bar.xaxis")
                        .font(.system(size: 40))
                        .foregroundColor(.secondary)
                    Text("Dados insuficientes para exibir destaques")
                        .font(.headline)
                        .foregroundColor(.secondary)
                        .multilineTextAlignment(.center)
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            )
        }
        let topExpenses = Array(report.SmartGroupExpenselist.sorted { $0.total > $1.total }.prefix(3))
        let comprasRecorrentes = report.AllExpenses.filter { $0.expenseName == commonExpense.expenseName }
        let busyDayExpenses = report.AllExpenses.filter { $0.date == busyDay.date }
        let expensiveDayExpenses = report.AllExpenses.filter { $0.date == expensiveDay.date }

        return AnyView(ScrollView {
            VStack(alignment: .leading, spacing: 24) {
                VStack(alignment: .leading, spacing: 12) {
                    ReportSectionHeader(title: "Destaques do Extrato")

                    LazyVGrid(columns: columns, spacing: 12) {
                        NavigationLink(destination: ExpenseDetailView(expense: biggestExpense)) {
                            StatCard(
                                title: "Maior Compra",
                                mainValue: biggestExpense.value.brl,
                                subValue: biggestExpense.expenseName,
                                icon: "crown.fill",
                                accentColor: .orange
                            )
                        }
                        NavigationLink(destination: CategoryListView(category: "Compra Mais Recorrente", expenses: comprasRecorrentes, total: commonExpense.total)) {
                            StatCard(
                                title: "Compra Mais Recorrente",
                                mainValue: commonExpense.expenseName,
                                subValue: commonExpense.instances == 1 ? "1 compra" : "\(commonExpense.instances) compras",
                                icon: "arrow.triangle.2.circlepath",
                                accentColor: .blue
                            )
                        }
                        NavigationLink(destination: CategoryListView(category: "Dia Mais Movimentado", expenses: busyDayExpenses, total: busyDay.total)) {
                            StatCard(
                                title: "Dia Mais Movimentado",
                                mainValue: busyDay.date,
                                subValue: busyDay.transactions == 1 ? "1 transação" : "\(busyDay.transactions) transações",
                                icon: "calendar.badge.clock",
                                accentColor: .purple
                            )
                        }
                        NavigationLink(destination: CategoryListView(category: "Dia Mais Caro", expenses: expensiveDayExpenses, total: expensiveDay.total)) {
                            StatCard(
                                title: "Dia Mais Caro",
                                mainValue: expensiveDay.date,
                                subValue: expensiveDay.total.brl,
                                icon: "chart.bar.fill",
                                accentColor: .pink
                            )
                        }
                    }
                    .buttonStyle(.plain)
                }

                TopExpensesView(groupedList: topExpenses, allExpenses: report.AllExpenses)
            }
            .padding(.horizontal, ReportStyle.screenPadding)
            .padding(.top, 16)
            // Room for the page dots of the report TabView.
            .padding(.bottom, 48)
        })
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
