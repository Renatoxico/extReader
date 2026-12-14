//
//  CategoryChartViewDG.swift
//  extReader
//
//  Created by Renato Dias on 01/04/26.
//
//  The category page of a report: a glass hero card with the total and a treemap of
//  the categories, then every category ranked with its own share bar. It replaced a
//  DGCharts donut, where one dominant category turned the ring into a single color
//  and the small ones into slivers.
//

import SwiftUI

struct CategoryChartViewDG: View {
    let report: ExpenseResponse

    @State private var selected: String?
    @State private var showingReceipt = false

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

                    // Where the list ends and the total begins, as on a receipt.
                    DashedRule()
                        .padding(.horizontal, 14)
                        .padding(.top, 6)
                    HStack(alignment: .firstTextBaseline) {
                        Text("Total")
                            .font(.body.weight(.semibold))
                        Spacer()
                        Text(total.brl)
                            .moneyStyle(.body.weight(.heavy))
                            .receiptUnderline(thickness: 2)
                    }
                    .padding(.horizontal, 14)
                    .padding(.top, 12)
                    .padding(.bottom, 14)
                    .accessibilityElement(children: .combine)
                }
                .clipShape(RoundedRectangle(cornerRadius: ReportStyle.cardRadius, style: .continuous))
                .reportCard()

                if !categories.isEmpty {
                    Button { showingReceipt = true } label: {
                        Label("Resumo para compartilhar", systemImage: "scroll")
                            .frame(maxWidth: .infinity)
                    }
                    .buttonStyle(UploadButtonStyle(prominent: false))
                }
            }
            .padding(.horizontal, ReportStyle.screenPadding)
            .padding(.top, 16)
            // Room for the page dots of the report TabView.
            .padding(.bottom, 48)
        }
        .sensoryFeedback(.selection, trigger: selected)
        .sheet(isPresented: $showingReceipt) {
            ReceiptShareSheet(summary: ReceiptSummaryView(
                categories: categories, total: total, count: count,
                range: SpendingSeries(expenses: report.AllExpenses).rangeText))
        }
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

/// Total on top, then a treemap of the categories. Tapping a block shows that
/// category's value in the headline; tapping it again goes back to the total.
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
                    // Underlined only while it shows the total, not a single category.
                    .receiptUnderline(thickness: 3, visible: selectedItem == nil)
                Text(caption)
                    .font(.footnote)
                    .foregroundStyle(.secondary)
                    .contentTransition(.opacity)
            }
            .accessibilityElement(children: .combine)

            if !categories.isEmpty {
                CategoryTreemap(categories: categories, total: total, selected: $selected, grown: grown)
                    .frame(height: 190)

                Text("Toque em um bloco para ver a categoria")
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
}

// MARK: - Treemap

/// Glass blocks sized by each category's share (squarified, so blocks stay close to
/// square). Tiny categories get a minimum area so they stay visible and tappable; their
/// labels still show the real share.
private struct CategoryTreemap: View {
    let categories: [TotalByCategory]
    let total: Double
    @Binding var selected: String?
    let grown: Bool

    /// Smallest share of the layout any block gets, whatever its real value.
    private let minimumShare = 0.035

    var body: some View {
        GeometryReader { geo in
            let weights = categories.map { max($0.value / max(total, 0.01), minimumShare) }
            let rects = Treemap.squarify(weights, in: CGRect(origin: .zero, size: geo.size))
            ZStack(alignment: .topLeading) {
                ForEach(Array(categories.enumerated()), id: \.element.category) { index, item in
                    let rect = rects[index].insetBy(dx: 2, dy: 2)
                    TreemapBlock(
                        category: item.category,
                        share: total > 0 ? item.value / total : 0,
                        size: rect.size,
                        isDimmed: selected != nil && selected != item.category,
                        isSelected: selected == item.category
                    )
                    .frame(width: max(rect.width, 0), height: max(rect.height, 0))
                    .scaleEffect(grown ? 1 : 0.85)
                    .opacity(grown ? 1 : 0)
                    .animation(.spring(response: 0.6, dampingFraction: 0.8).delay(Double(index) * 0.03), value: grown)
                    .offset(x: rect.minX, y: rect.minY)
                    .onTapGesture {
                        selected = selected == item.category ? nil : item.category
                    }
                    .accessibilityElement()
                    .accessibilityLabel("\(item.category.categoryDisplayName), \((total > 0 ? item.value / total : 0).formatted(.percent.precision(.fractionLength(0))))")
                    .accessibilityAddTraits(selected == item.category ? [.isButton, .isSelected] : .isButton)
                }
            }
        }
    }
}

/// One category block: its color as tinted glass with a lit top edge; the name and
/// share appear when the block is big enough to hold them.
private struct TreemapBlock: View {
    let category: String
    let share: Double
    let size: CGSize
    let isDimmed: Bool
    let isSelected: Bool

    var body: some View {
        let color = Color.forCategory(category)
        let shape = RoundedRectangle(cornerRadius: min(12, min(size.width, size.height) / 3), style: .continuous)
        let showsName = size.width >= 70 && size.height >= 46
        let showsShare = size.width >= 34 && size.height >= 24
        shape
            .fill(LinearGradient(colors: [color.opacity(isSelected ? 0.85 : 0.62), color.mix(with: .black, by: 0.35).opacity(isSelected ? 0.75 : 0.45)],
                                 startPoint: .top, endPoint: .bottom))
            .overlay(
                shape.strokeBorder(
                    LinearGradient(colors: [.white.opacity(isSelected ? 0.7 : 0.4), .white.opacity(0.04)], startPoint: .top, endPoint: .bottom),
                    lineWidth: isSelected ? 1.5 : 0.75
                )
            )
            .overlay(alignment: .topLeading) {
                if showsShare {
                    VStack(alignment: .leading, spacing: 1) {
                        if showsName {
                            Text(category.categoryShortName)
                                .font(.caption.weight(.semibold))
                                .lineLimit(1)
                                .minimumScaleFactor(0.75)
                        }
                        Text(share.formatted(.percent.precision(.fractionLength(0))))
                            .font(.system(showsName ? .title3 : .caption, design: .rounded).weight(.heavy))
                            .monospacedDigit()
                            .lineLimit(1)
                            .minimumScaleFactor(0.6)
                    }
                    .foregroundStyle(Color.categoryGlyph(category))
                    .padding(showsName ? 10 : 6)
                }
            }
            .shadow(color: color.opacity(isSelected ? 0.5 : 0), radius: 12)
            .opacity(isDimmed ? 0.35 : 1)
            .contentShape(shape)
    }
}

/// Squarified treemap layout (Bruls, Huizing and van Wijk): fills `rect` with one
/// rectangle per weight, in the given order, keeping aspect ratios close to 1.
enum Treemap {
    static func squarify(_ weights: [Double], in rect: CGRect) -> [CGRect] {
        var result = [CGRect](repeating: .zero, count: weights.count)
        let sum = weights.reduce(0, +)
        guard sum > 0, rect.width > 0, rect.height > 0 else { return result }
        let scale = Double(rect.width * rect.height) / sum
        let areas = weights.map { $0 * scale }
        var remaining = rect
        var start = 0

        func worst(_ row: ArraySlice<Double>, _ side: Double) -> Double {
            let s = row.reduce(0, +)
            guard let mx = row.max(), let mn = row.min(), s > 0, mn > 0 else { return .infinity }
            return max(side * side * mx / (s * s), (s * s) / (side * side * mn))
        }

        while start < areas.count {
            let side = Double(min(remaining.width, remaining.height))
            var end = start + 1
            while end < areas.count, worst(areas[start...end], side) <= worst(areas[start..<end], side) {
                end += 1
            }
            let row = areas[start..<end]
            let rowArea = row.reduce(0, +)
            let isLast = end == areas.count
            if remaining.width >= remaining.height {
                // Column on the left, its blocks stacked top to bottom.
                let width = isLast ? Double(remaining.width) : rowArea / Double(remaining.height)
                var y = Double(remaining.minY)
                for (k, area) in row.enumerated() {
                    let height = area / width
                    result[start + k] = CGRect(x: Double(remaining.minX), y: y, width: width, height: height)
                    y += height
                }
                remaining = CGRect(x: remaining.minX + width, y: remaining.minY, width: max(0, remaining.width - width), height: remaining.height)
            } else {
                // Row across the top, its blocks side by side.
                let height = isLast ? Double(remaining.height) : rowArea / Double(remaining.width)
                var x = Double(remaining.minX)
                for (k, area) in row.enumerated() {
                    let width = area / height
                    result[start + k] = CGRect(x: x, y: Double(remaining.minY), width: width, height: height)
                    x += width
                }
                remaining = CGRect(x: remaining.minX, y: remaining.minY + height, width: remaining.width, height: max(0, remaining.height - height))
            }
            start = end
        }
        return result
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
        .categoryWash(category, emphasized: isSelected)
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
