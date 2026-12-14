//
//  CategoryChartViewDG.swift
//  extReader
//
//  Created by Renato Dias on 01/04/26.
//
//  The category page of a report: a glass hero card with the total and a bar split
//  by category, then every category ranked with its own share bar. It replaced a
//  DGCharts donut, where one dominant category turned the ring into a single color
//  and the small ones into slivers.
//

import SwiftUI

struct CategoryChartViewDG: View {
    let report: ExpenseResponse

    @State private var selected: String?

    var body: some View {
        let categories = Self.categoryTotals(report.AllExpenses)
        let total = report.AllExpenses.reduce(0) { $0 + $1.value }
        let count = report.AllExpenses.count

        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                ReportSectionHeader(
                    title: "Despesas por Categoria",
                    subtitle: "\(count) \(count == 1 ? "despesa" : "despesas") em \(categories.count) \(categories.count == 1 ? "categoria" : "categorias")"
                )

                CategorySpectrumCard(categories: categories, total: total, selected: $selected)

                VStack(spacing: 0) {
                    ForEach(Array(categories.enumerated()), id: \.element.category) { index, item in
                        let expenses = report.AllExpenses.filter { Self.categoryKey($0.category) == item.category }
                        NavigationLink {
                            CategoryListView(category: item.category.categoryDisplayName, expenses: expenses, total: item.value)
                        } label: {
                            CategoryShareRow(
                                category: item.category,
                                value: item.value,
                                count: expenses.count,
                                share: total > 0 ? item.value / total : 0,
                                isSelected: selected == item.category
                            )
                        }
                        .buttonStyle(.plain)

                        if index < categories.count - 1 {
                            Divider().overlay(Color.white.opacity(0.04)).padding(.leading, 14 + ReportStyle.iconSize + 12)
                        }
                    }
                }
                .clipShape(RoundedRectangle(cornerRadius: ReportStyle.cardRadius, style: .continuous))
                .reportCard()
            }
            .padding(.horizontal, ReportStyle.screenPadding)
            .padding(.top, 16)
            // Room for the page dots of the report TabView.
            .padding(.bottom, 48)
        }
        .sensoryFeedback(.selection, trigger: selected)
    }

    /// The category a row is counted under: trimmed, with a missing or blank category
    /// folded into "Outros / Transferências", the same rule `ExpenseReportState` uses.
    static func categoryKey(_ category: String?) -> String {
        let trimmed = (category ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
        return trimmed.isEmpty ? "Outros / Transferências" : trimmed
    }

    /// One total per category, built from the expenses themselves.
    ///
    /// The API's category summary groups by the raw column, so a report with both
    /// null-category and "Outros / Transferências" rows came back with two entries that
    /// decode to the same name, which left holes in the old grid. Summing the expenses
    /// also keeps the categories adding up to the total shown on top.
    static func categoryTotals(_ expenses: [DetailedExpense]) -> [TotalByCategory] {
        var totals: [String: Double] = [:]
        for expense in expenses {
            totals[categoryKey(expense.category), default: 0] += expense.value
        }
        return totals
            .map { TotalByCategory(category: $0.key, value: $0.value) }
            .sorted { $0.value != $1.value ? $0.value > $1.value : $0.category < $1.category }
    }
}

// MARK: - Hero card

/// Total on top, then one bar split into category segments. Tapping a segment
/// shows that category's value in the headline; tapping it again goes back to the total.
private struct CategorySpectrumCard: View {
    let categories: [TotalByCategory]
    let total: Double
    @Binding var selected: String?
    @State private var grown = false
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    private var selectedItem: TotalByCategory? {
        categories.first { $0.category == selected }
    }

    var body: some View {
        let tint = selectedItem.map { Color.forCategory($0.category) }
        VStack(alignment: .leading, spacing: 14) {
            VStack(alignment: .leading, spacing: 4) {
                Text(selectedItem?.category.categoryShortName ?? "Total gasto")
                    .font(.subheadline.weight(.medium))
                    .foregroundStyle(tint ?? .secondary)
                    .contentTransition(.opacity)
                Text((selectedItem?.value ?? total).brl)
                    .moneyFont(34)
                    .foregroundStyle(.primary)
                    .lineLimit(1)
                    .contentTransition(.numericText())
                Text(caption)
                    .font(.footnote)
                    .foregroundStyle(.secondary)
                    .contentTransition(.opacity)
            }
            .accessibilityElement(children: .combine)

            segments
                .frame(height: 16)

            if !categories.isEmpty {
                Text("Toque em uma faixa para ver a categoria")
                    .font(.caption2)
                    .foregroundStyle(.tertiary)
            }
        }
        .padding(18)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(SomaiSurface(tint: tint, emphasized: tint != nil))
        .animation(reduceMotion ? nil : .snappy, value: selected)
        .onAppear {
            withAnimation(reduceMotion ? nil : .spring(response: 0.9, dampingFraction: 0.85).delay(0.1)) { grown = true }
        }
    }

    private var caption: String {
        guard let item = selectedItem, total > 0 else {
            return categories.isEmpty ? "Nenhuma despesa neste relatório" : "Distribuído em \(categories.count) \(categories.count == 1 ? "categoria" : "categorias")"
        }
        return "\((item.value / total).formatted(.percent.precision(.fractionLength(0)))) do total"
    }

    private var segments: some View {
        GeometryReader { geo in
            let gap: CGFloat = 3
            let usable = max(0, geo.size.width - gap * CGFloat(max(categories.count - 1, 0)))
            HStack(spacing: gap) {
                ForEach(categories, id: \.category) { item in
                    let color = Color.forCategory(item.category)
                    let share = total > 0 ? item.value / total : 0
                    let dimmed = selected != nil && selected != item.category
                    Capsule()
                        .fill(LinearGradient(colors: [color.mix(with: .white, by: 0.15), color.mix(with: .black, by: 0.2)],
                                             startPoint: .top, endPoint: .bottom))
                        .overlay(Capsule().strokeBorder(.white.opacity(0.25), lineWidth: 0.5))
                        .opacity(dimmed ? 0.3 : 1)
                        .frame(width: max(6, usable * share * (grown ? 1 : 0.02)))
                        .contentShape(Rectangle())
                        .onTapGesture {
                            selected = selected == item.category ? nil : item.category
                        }
                        .accessibilityElement()
                        .accessibilityLabel("\(item.category.categoryDisplayName), \(share.formatted(.percent.precision(.fractionLength(0))))")
                        .accessibilityAddTraits(.isButton)
                }
                Spacer(minLength: 0)
            }
        }
    }
}

// MARK: - Category row

/// Icon, name and count, the value with its share, and a thin bar in the category color.
private struct CategoryShareRow: View {
    let category: String
    let value: Double
    let count: Int
    let share: Double
    let isSelected: Bool
    @State private var filled = false

    var body: some View {
        let color = Color.forCategory(category)
        HStack(spacing: 12) {
            CategoryIcon(category: category)

            VStack(alignment: .leading, spacing: 7) {
                HStack(alignment: .firstTextBaseline) {
                    VStack(alignment: .leading, spacing: 1) {
                        Text(category.categoryShortName)
                            .font(.body.weight(.medium))
                            .foregroundStyle(.primary)
                            .lineLimit(1)
                        Text(count == 1 ? "1 despesa" : "\(count) despesas")
                            .font(.footnote)
                            .foregroundStyle(.secondary)
                    }
                    Spacer(minLength: 8)
                    VStack(alignment: .trailing, spacing: 1) {
                        Text(value.brl)
                            .moneyStyle(.body.weight(.semibold))
                        Text(share.formatted(.percent.precision(.fractionLength(0))))
                            .font(.footnote.weight(.semibold))
                            .monospacedDigit()
                            .foregroundStyle(color)
                    }
                }
                GeometryReader { geo in
                    ZStack(alignment: .leading) {
                        Capsule().fill(Color.white.opacity(0.06))
                        Capsule()
                            .fill(color.gradient)
                            .frame(width: max(4, geo.size.width * (filled ? share : 0)))
                    }
                }
                .frame(height: 4)
            }

            Image(systemName: "chevron.right")
                .font(.footnote.weight(.semibold))
                .foregroundStyle(.tertiary)
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 12)
        .background(isSelected ? color.opacity(0.12) : .clear)
        .contentShape(Rectangle())
        .onAppear {
            withAnimation(.spring(response: 0.9, dampingFraction: 0.85).delay(0.15)) { filled = true }
        }
        .accessibilityElement(children: .combine)
    }
}

#if DEBUG
#Preview {
    NavigationStack {
        CategoryChartViewDG(report: .preview)
    }
    .environmentObject(ExpenseReportState())
    .preferredColorScheme(.dark)
}
#endif
