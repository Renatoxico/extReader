//
//  ExpensesView.swift
//  extReader
//
//  Created by Renato Dias on 28/10/25.
//

import SwiftUI

enum ExpenseSortOption: String, CaseIterable {
    case total = "Valor"
    case frequency = "Frequência"
    case name = "Nome"
    case category = "Categoria"
}

struct ExpensesView: View {
    let groupedList: [GroupedExpense]
    let allExpenses: [DetailedExpense]

    @State private var sortOption: ExpenseSortOption = .total
    @State private var sortAscending = false
    @State private var selectedCategory: String? = nil

    private var categories: [String] {
        // Alphabetical, with "Sem categoria" last.
        Array(Set(groupedList.map(\.category))).sorted { a, b in
            if a.isUncategorized != b.isUncategorized { return !a.isUncategorized }
            return a.localizedCompare(b) == .orderedAscending
        }
    }

    private var filteredAndSorted: [GroupedExpense] {
        var list = groupedList

        if let cat = selectedCategory {
            list = list.filter { $0.category == cat }
        }

        switch sortOption {
        case .total:
            list.sort { sortAscending ? $0.total < $1.total : $0.total > $1.total }
        case .frequency:
            list.sort { sortAscending ? $0.instances < $1.instances : $0.instances > $1.instances }
        case .name:
            list.sort { sortAscending ? $0.expenseName.localizedCompare($1.expenseName) == .orderedAscending : $0.expenseName.localizedCompare($1.expenseName) == .orderedDescending }
        case .category:
            list.sort {
                let cmp = $0.category.localizedCompare($1.category)
                if cmp == .orderedSame {
                    return $0.total > $1.total
                }
                return sortAscending ? cmp == .orderedAscending : cmp == .orderedDescending
            }
        }

        return list
    }

    var body: some View {
        let sorted = filteredAndSorted
        let shownTotal = sorted.reduce(0) { $0 + $1.total }

        ScrollView {
            VStack(alignment: .leading, spacing: 12) {
                // Header
                HStack(alignment: .center, spacing: 12) {
                    ReportSectionHeader(
                        title: "Todas Despesas",
                        subtitle: "\(sorted.count) \(sorted.count == 1 ? "item" : "itens") · \(shownTotal.brl)"
                    )
                    // Sort direction toggle
                    Button {
                        withAnimation(.snappy(duration: 0.2)) {
                            sortAscending.toggle()
                        }
                    } label: {
                        Image(systemName: sortAscending ? "arrow.up" : "arrow.down")
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(.secondary)
                            .frame(width: 36, height: 36)
                            .background(ReportStyle.chipBackground, in: Circle())
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel(sortAscending ? "Ordem crescente" : "Ordem decrescente")
                }
                .padding(.horizontal, ReportStyle.screenPadding)

                // Sort pills (full width so chips scroll to the screen edge instead of being clipped)
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 8) {
                        ForEach(ExpenseSortOption.allCases, id: \.self) { option in
                            let isSelected = sortOption == option
                            Button {
                                withAnimation(.snappy(duration: 0.2)) {
                                    if isSelected {
                                        sortAscending.toggle()
                                    } else {
                                        sortOption = option
                                        sortAscending = false
                                    }
                                }
                            } label: {
                                FilterChip(
                                    title: option.rawValue,
                                    trailingIcon: isSelected ? (sortAscending ? "chevron.up" : "chevron.down") : nil,
                                    isSelected: isSelected
                                )
                            }
                            .buttonStyle(.plain)
                        }
                    }
                    .padding(.horizontal, ReportStyle.screenPadding)
                }

                // Category filter pills
                if categories.count > 1 {
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 8) {
                            Button {
                                withAnimation(.snappy(duration: 0.2)) {
                                    selectedCategory = nil
                                }
                            } label: {
                                FilterChip(title: "Todas", isSelected: selectedCategory == nil)
                            }
                            .buttonStyle(.plain)

                            ForEach(categories, id: \.self) { cat in
                                Button {
                                    withAnimation(.snappy(duration: 0.2)) {
                                        selectedCategory = selectedCategory == cat ? nil : cat
                                    }
                                } label: {
                                    FilterChip(
                                        title: cat.categoryShortName,
                                        icon: String.iconName(forCategory: cat),
                                        isSelected: selectedCategory == cat,
                                        tint: Color.forCategory(cat)
                                    )
                                }
                                .buttonStyle(.plain)
                                .accessibilityLabel(cat.categoryDisplayName)
                            }
                        }
                        .padding(.horizontal, ReportStyle.screenPadding)
                    }
                }

                // Expense list
                Group {
                    if sorted.isEmpty {
                        VStack(spacing: 12) {
                            Image(systemName: "magnifyingglass")
                                .font(.title)
                                .foregroundStyle(.secondary)
                            Text("Nenhuma despesa encontrada")
                                .font(.subheadline)
                                .foregroundStyle(.secondary)
                        }
                        .frame(maxWidth: .infinity)
                        .padding(.top, 40)
                    } else {
                        GroupedExpenseRows(groupedList: sorted, allExpenses: allExpenses)
                    }
                }
                .padding(.horizontal, ReportStyle.screenPadding)
                .padding(.top, 4)
            }
            .padding(.top, 16)
            // Room for the page dots of the report TabView.
            .padding(.bottom, 48)
        }
    }
}

#if DEBUG
#Preview {
    NavigationStack {
        ExpensesView(groupedList: ExpenseResponse.preview.SmartGroupExpenselist, allExpenses: ExpenseResponse.preview.AllExpenses)
    }
    .environmentObject(ExpenseReportState())
    .preferredColorScheme(.dark)
}
#endif
