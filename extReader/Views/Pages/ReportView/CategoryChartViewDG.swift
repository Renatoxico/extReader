//
//  CategoryChartViewDG.swift
//  extReader
//
//  Created by Renato Dias on 01/04/26.
//

import SwiftUI
import DGCharts

// MARK: - Interactive Donut Chart (UIViewRepresentable)

struct InteractiveDonutChart: UIViewRepresentable {
    let categories: [TotalByCategory]
    let totalExpenses: Double
    @Binding var selectedCategory: TotalByCategory?

    func makeUIView(context: Context) -> PieChartView {
        let chart = PieChartView()
        chart.delegate = context.coordinator

        // Donut styling
        chart.drawHoleEnabled = true
        chart.holeRadiusPercent = 0.62
        chart.transparentCircleRadiusPercent = 0.66
        chart.transparentCircleColor = UIColor.black.withAlphaComponent(0.15)
        chart.holeColor = .clear
        chart.backgroundColor = .clear

        // Interactions
        chart.rotationEnabled = false
        chart.highlightPerTapEnabled = true

        // Show percent values on slices
        chart.usePercentValuesEnabled = true

        // Hide built-in legend & labels (we draw our own)
        chart.legend.enabled = false
        chart.drawEntryLabelsEnabled = false

        // Center text default
        chart.setCenterText(total: totalExpenses)

        return chart
    }

    func updateUIView(_ uiView: PieChartView, context: Context) {
        context.coordinator.parent = self

        // Only rebuild (and animate) when the data really changed; a tap on a
        // slice also triggers an update and must not reset the highlight.
        guard context.coordinator.renderedCategories != categories else { return }
        context.coordinator.renderedCategories = categories

        let entries = categories.map {
            PieChartDataEntry(value: $0.value, label: $0.category)
        }

        let set = PieChartDataSet(entries: entries)
        set.colors = categories.map { UIColor.forCategory($0.category) }

        // Slice styling
        set.sliceSpace = 3
        set.selectionShift = 8
        set.drawValuesEnabled = true
        set.valueTextColor = .white
        set.valueFont = .systemFont(ofSize: 11, weight: .bold)
        set.valueFormatter = PercentFormatter()

        let data = PieChartData(dataSet: set)
        uiView.data = data
        uiView.highlightValues(nil)
        uiView.setCenterText(total: totalExpenses)
        uiView.animate(xAxisDuration: 0.4, yAxisDuration: 0.6, easingOption: .easeOutCubic)
    }

    func makeCoordinator() -> Coordinator {
        Coordinator(self)
    }

    class Coordinator: NSObject, ChartViewDelegate {
        var parent: InteractiveDonutChart
        var renderedCategories: [TotalByCategory]? = nil

        init(_ parent: InteractiveDonutChart) {
            self.parent = parent
        }

        func chartValueSelected(_ chartView: ChartViewBase, entry: ChartDataEntry, highlight: Highlight) {
            guard let pieEntry = entry as? PieChartDataEntry,
                  let label = pieEntry.label else { return }

            let matched = parent.categories.first { $0.category == label }
            parent.selectedCategory = matched

            // Update center text with selection
            if let chart = chartView as? PieChartView, let cat = matched {
                let pct = cat.value / parent.totalExpenses * 100
                let text = NSMutableAttributedString()
                text.append(NSAttributedString(
                    string: "\(label.categoryShortName)\n",
                    attributes: [
                        .font: UIFont.systemFont(ofSize: 13, weight: .semibold),
                        .foregroundColor: UIColor.secondaryLabel
                    ]
                ))
                text.append(NSAttributedString(
                    string: cat.value.brl + "\n",
                    attributes: [
                        .font: UIFont.roundedBold(ofSize: 20),
                        .foregroundColor: UIColor.label
                    ]
                ))
                text.append(NSAttributedString(
                    string: String(format: "%.0f%% do total", pct),
                    attributes: [
                        .font: UIFont.systemFont(ofSize: 12, weight: .semibold),
                        .foregroundColor: UIColor.forCategory(label)
                    ]
                ))
                let paragraph = NSMutableParagraphStyle()
                paragraph.alignment = .center
                text.addAttribute(.paragraphStyle, value: paragraph, range: NSRange(location: 0, length: text.length))
                chart.centerAttributedText = text
            }
        }

        func chartValueNothingSelected(_ chartView: ChartViewBase) {
            parent.selectedCategory = nil
            if let chart = chartView as? PieChartView {
                chart.setCenterText(total: parent.totalExpenses)
            }
        }
    }

    class PercentFormatter: ValueFormatter {
        func stringForValue(_ value: Double, entry: ChartDataEntry, dataSetIndex: Int, viewPortHandler: ViewPortHandler?) -> String {
            return value >= 5 ? String(format: "%.0f%%", value) : ""
        }
    }
}

// Helper to set the default center text
extension PieChartView {
    func setCenterText(total: Double) {
        let text = NSMutableAttributedString()
        text.append(NSAttributedString(
            string: "Total gasto\n",
            attributes: [
                .font: UIFont.systemFont(ofSize: 13, weight: .medium),
                .foregroundColor: UIColor.secondaryLabel
            ]
        ))
        text.append(NSAttributedString(
            string: total.brl,
            attributes: [
                .font: UIFont.roundedBold(ofSize: 22),
                .foregroundColor: UIColor.label
            ]
        ))
        let paragraph = NSMutableParagraphStyle()
        paragraph.alignment = .center
        text.addAttribute(.paragraphStyle, value: paragraph, range: NSRange(location: 0, length: text.length))
        self.centerAttributedText = text
    }
}

extension UIFont {
    /// Rounded bold with tabular digits, matching the SwiftUI money style.
    static func roundedBold(ofSize size: CGFloat) -> UIFont {
        let base = UIFont.monospacedDigitSystemFont(ofSize: size, weight: .bold)
        guard let descriptor = base.fontDescriptor.withDesign(.rounded) else { return base }
        return UIFont(descriptor: descriptor, size: size)
    }
}

// MARK: - Full Page View

struct CategoryChartViewDG: View {
    let report: ExpenseResponse

    @State private var selectedCategory: TotalByCategory?

    private let columns = [
        GridItem(.flexible(), spacing: 10),
        GridItem(.flexible(), spacing: 10)
    ]

    var body: some View {
        let categories = Self.categoryTotals(report.AllExpenses)
        let totalExpenses = report.AllExpenses.reduce(0) { $0 + $1.value }
        let count = report.AllExpenses.count

        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                ReportSectionHeader(
                    title: "Despesas por Categoria",
                    subtitle: "\(count) \(count == 1 ? "despesa" : "despesas") em \(categories.count) \(categories.count == 1 ? "categoria" : "categorias")"
                )

                // Interactive Donut Chart
                InteractiveDonutChart(
                    categories: categories,
                    totalExpenses: totalExpenses,
                    selectedCategory: $selectedCategory
                )
                .frame(height: 300)
                .frame(maxWidth: .infinity)
                .sensoryFeedback(.selection, trigger: selectedCategory?.category)

                // Legend
                LazyVGrid(columns: columns, alignment: .leading, spacing: 10) {
                    ForEach(categories, id: \.category) { item in
                        let categoryExpenses = report.AllExpenses.filter { Self.categoryKey($0.category) == item.category }
                        let isSelected = selectedCategory?.category == item.category
                        let share = totalExpenses > 0 ? item.value / totalExpenses : 0
                        NavigationLink {
                            CategoryListView(category: item.category.categoryDisplayName, expenses: categoryExpenses, total: item.value)
                        } label: {
                            HStack(spacing: 10) {
                                CategoryIcon(category: item.category, size: 32)
                                VStack(alignment: .leading, spacing: 1) {
                                    Text(item.category.categoryShortName)
                                        .font(.subheadline.weight(.semibold))
                                        .foregroundStyle(.primary)
                                        .lineLimit(1)
                                        .minimumScaleFactor(0.8)
                                    Text(item.value.brl)
                                        .font(.caption)
                                        .monospacedDigit()
                                        .foregroundStyle(.secondary)
                                        .lineLimit(1)
                                        .minimumScaleFactor(0.8)
                                }
                                Spacer(minLength: 0)
                                Text(share.formatted(.percent.precision(.fractionLength(0))))
                                    .font(.caption.weight(.semibold))
                                    .monospacedDigit()
                                    .foregroundStyle(Color.forCategory(item.category))
                                    .fixedSize()
                            }
                            .padding(.vertical, 10)
                            .padding(.horizontal, 10)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .background(
                                SomaiSurface(radius: 14, tint: Color.forCategory(item.category), emphasized: isSelected)
                            )
                            .contentShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                        }
                        .buttonStyle(.plain)
                        .accessibilityLabel("\(item.category.categoryDisplayName), \(item.value.brl)")
                    }
                }
            }
            .padding(.horizontal, ReportStyle.screenPadding)
            .padding(.top, 16)
            // Room for the page dots of the report TabView.
            .padding(.bottom, 48)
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
    /// decode to the same name. Duplicate IDs left holes in the grid, an extra donut
    /// slice, and the null rows missing from the Outros list. Summing the expenses also
    /// keeps the slices adding up to the "Total gasto" in the middle of the donut.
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

#if DEBUG
#Preview {
    NavigationStack {
        CategoryChartViewDG(report: .preview)
    }
    .environmentObject(ExpenseReportState())
}
#endif
