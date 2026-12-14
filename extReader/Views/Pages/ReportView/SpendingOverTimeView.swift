//
//  SpendingOverTimeView.swift
//  extReader
//
//  A report page with spending over time: one bar per day or week, stacked by
//  category in the category colors. Tapping a bar shows that period's total and
//  its breakdown by category.
//

import SwiftUI
import Charts

struct SpendingOverTimeView: View {
    let report: ExpenseResponse

    enum Granularity: String, CaseIterable, Identifiable {
        case day = "Dia", week = "Semana"
        var id: Self { self }
        var component: Calendar.Component { self == .day ? .day : .weekOfYear }
    }

    @State private var granularity: Granularity?
    @State private var selected: Date?

    var body: some View {
        let series = SpendingSeries(expenses: report.AllExpenses)
        let unit = granularity ?? series.suggested
        let periods = series.periods(by: unit)
        let total = periods.reduce(0) { $0 + $1.total }
        let average = periods.isEmpty ? 0 : total / Double(periods.count)
        let selectedPeriod = periods.first { $0.start == selected }
        let peak = periods.max { $0.total < $1.total }

        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                ReportSectionHeader(title: "Gastos ao Longo do Tempo", subtitle: series.rangeText)

                if periods.isEmpty {
                    Text("Nenhuma despesa com data neste relatório.")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                        .frame(maxWidth: .infinity)
                        .padding(28)
                        .reportCard()
                } else {
                    VStack(alignment: .leading, spacing: 14) {
                        HStack(alignment: .top) {
                            headline(selectedPeriod: selectedPeriod, unit: unit, total: total, average: average)
                            Spacer(minLength: 8)
                            HStack(spacing: 6) {
                                ForEach(Granularity.allCases) { option in
                                    Button {
                                        withAnimation(.snappy) { granularity = option; selected = nil }
                                    } label: {
                                        FilterChip(title: option.rawValue, isSelected: unit == option, tint: .white)
                                    }
                                    .buttonStyle(.plain)
                                }
                            }
                        }

                        chart(periods: periods, unit: unit, average: average, categories: series.categories)
                            .frame(height: 220)

                        Text(selectedPeriod == nil ? "Toque em uma barra para ver o detalhe" : "Toque de novo para voltar ao total")
                            .font(.caption2)
                            .foregroundStyle(.tertiary)
                    }
                    .padding(18)
                    .background(SomaiSurface())

                    if let shown = selectedPeriod ?? peak {
                        breakdown(for: shown, unit: unit, isPeak: selectedPeriod == nil)
                    }
                }
            }
            .padding(.horizontal, ReportStyle.screenPadding)
            .padding(.top, 16)
            // Room for the page dots of the report TabView.
            .padding(.bottom, 48)
        }
        .sensoryFeedback(.selection, trigger: selected)
    }

    // MARK: Pieces

    private func headline(selectedPeriod: SpendingPeriod?, unit: Granularity, total: Double, average: Double) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(selectedPeriod.map { SpendingSeries.label(for: $0.start, unit) } ?? "Total no período")
                .font(.subheadline.weight(.medium))
                .foregroundStyle(.secondary)
            Text((selectedPeriod?.total ?? total).brl)
                .moneyFont(30)
                .foregroundStyle(.primary)
                .lineLimit(1)
                .contentTransition(.numericText())
            Text(selectedPeriod.map { $0.count == 1 ? "1 despesa" : "\($0.count) despesas" }
                 ?? "Média de \(average.brl) por \(unit == .day ? "dia" : "semana")")
                .font(.footnote)
                .foregroundStyle(.secondary)
        }
        .accessibilityElement(children: .combine)
    }

    private func chart(periods: [SpendingPeriod], unit: Granularity, average: Double, categories: [String]) -> some View {
        Chart {
            ForEach(periods) { period in
                ForEach(period.slices, id: \.category) { slice in
                    BarMark(
                        x: .value("Período", period.start, unit: unit.component),
                        y: .value("Valor", slice.value)
                    )
                    .foregroundStyle(by: .value("Categoria", slice.category))
                    .cornerRadius(3)
                    .opacity(selected == nil || selected == period.start ? 1 : 0.28)
                }
            }
            if average > 0 {
                RuleMark(y: .value("Média", average))
                    .lineStyle(StrokeStyle(lineWidth: 1, dash: [4, 4]))
                    .foregroundStyle(.white.opacity(0.35))
                    .annotation(position: .top, alignment: .trailing) {
                        Text("média")
                            .font(.caption2.weight(.semibold))
                            .foregroundStyle(.secondary)
                    }
            }
        }
        .chartForegroundStyleScale(domain: categories, range: categories.map { barStyle(for: $0) })
        .chartLegend(.hidden)
        .chartOverlay { proxy in
            GeometryReader { geo in
                Rectangle().fill(.clear).contentShape(Rectangle())
                    .onTapGesture { location in
                        guard let plot = proxy.plotFrame else { return }
                        let x = location.x - geo[plot].origin.x
                        guard let date: Date = proxy.value(atX: x) else { return }
                        let start = SpendingSeries.start(of: date, unit.component)
                        withAnimation(.snappy) {
                            // Tap a bar to select it; tap it again, or an empty spot, to go back to the total.
                            selected = (selected == start || !periods.contains { $0.start == start }) ? nil : start
                        }
                    }
            }
        }
        .chartYAxis {
            AxisMarks(position: .leading, values: .automatic(desiredCount: 4)) { value in
                AxisGridLine().foregroundStyle(.white.opacity(0.06))
                AxisValueLabel {
                    if let amount = value.as(Double.self) {
                        Text(SpendingSeries.compact(amount))
                            .font(.caption2)
                            .foregroundStyle(.secondary)
                    }
                }
            }
        }
        .chartXAxis {
            AxisMarks(values: .automatic(desiredCount: 5)) { value in
                AxisValueLabel {
                    if let date = value.as(Date.self) {
                        Text(Noturno.date(date, "dd/MM"))
                            .font(.caption2)
                            .foregroundStyle(.secondary)
                    }
                }
            }
        }
        .animation(.snappy, value: selected)
    }

    /// The category color as lit glass: lighter at the top of each bar segment.
    private func barStyle(for category: String) -> LinearGradient {
        let color = Color.forCategory(category)
        return LinearGradient(colors: [color.mix(with: .white, by: 0.15), color.mix(with: .black, by: 0.2)],
                              startPoint: .top, endPoint: .bottom)
    }

    /// One period's categories, with the same color wash as the category page rows.
    private func breakdown(for period: SpendingPeriod, unit: Granularity, isPeak: Bool) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(isPeak
                 ? "\(unit == .day ? "Dia" : "Semana") com mais gastos · \(SpendingSeries.label(for: period.start, unit))"
                 : SpendingSeries.label(for: period.start, unit))
                .font(.footnote.weight(.semibold))
                .foregroundStyle(.secondary)
                .padding(.horizontal, 4)

            VStack(spacing: 0) {
                let ordered = period.slices.sorted { $0.value > $1.value }
                ForEach(Array(ordered.enumerated()), id: \.element.category) { index, slice in
                    let color = Color.forCategory(slice.category)
                    HStack(spacing: 12) {
                        CategoryIcon(category: slice.category)
                        Text(slice.category.categoryShortName)
                            .font(.body.weight(.medium))
                            .lineLimit(1)
                        Spacer(minLength: 8)
                        VStack(alignment: .trailing, spacing: 1) {
                            Text(slice.value.brl).moneyStyle(.body.weight(.semibold))
                            Text((period.total > 0 ? slice.value / period.total : 0).formatted(.percent.precision(.fractionLength(0))))
                                .font(.footnote.weight(.semibold))
                                .monospacedDigit()
                                .foregroundStyle(color)
                        }
                    }
                    .padding(.horizontal, 14)
                    .padding(.vertical, 11)
                    .background(
                        LinearGradient(stops: [.init(color: color.opacity(0.16), location: 0),
                                               .init(color: color.opacity(0.04), location: 0.45),
                                               .init(color: .clear, location: 0.8)],
                                       startPoint: .leading, endPoint: .trailing)
                    )
                    .accessibilityElement(children: .combine)

                    if index < ordered.count - 1 {
                        Divider().overlay(Color.white.opacity(0.04)).padding(.leading, 14 + ReportStyle.iconSize + 12)
                    }
                }
            }
            .clipShape(RoundedRectangle(cornerRadius: ReportStyle.cardRadius, style: .continuous))
            .reportCard()
        }
        .animation(.snappy, value: period.start)
    }
}

// MARK: - Data

struct SpendingPeriod: Identifiable {
    var id: Date { start }
    let start: Date
    let slices: [(category: String, value: Double)]
    let count: Int
    var total: Double { slices.reduce(0) { $0 + $1.value } }
}

/// The report's expenses by date, grouped into days or weeks and split by category.
struct SpendingSeries {
    private let rows: [(date: Date, category: String, value: Double)]
    /// Every category in the report, biggest first, for a stable color order in the stack.
    let categories: [String]

    init(expenses: [DetailedExpense]) {
        rows = expenses.compactMap { expense in
            guard let date = NightDates.parse(expense.date) else { return nil }
            return (date, CategoryChartViewDG.categoryKey(expense.category), expense.value)
        }
        var totals: [String: Double] = [:]
        for row in rows { totals[row.category, default: 0] += row.value }
        categories = totals.sorted { $0.value > $1.value }.map(\.key)
    }

    /// Days for up to about five weeks of data, weeks beyond that.
    var suggested: SpendingOverTimeView.Granularity {
        guard let first = rows.map(\.date).min(), let last = rows.map(\.date).max() else { return .day }
        let span = NightDates.calendar.dateComponents([.day], from: first, to: last).day ?? 0
        return span <= 35 ? .day : .week
    }

    var rangeText: String {
        guard let first = rows.map(\.date).min(), let last = rows.map(\.date).max() else { return "Sem datas" }
        let sameYear = NightDates.calendar.component(.year, from: first) == NightDates.calendar.component(.year, from: last)
        return "\(Noturno.date(first, sameYear ? "dd MMM" : "dd MMM yyyy")) – \(Noturno.date(last, "dd MMM yyyy"))"
    }

    func periods(by unit: SpendingOverTimeView.Granularity) -> [SpendingPeriod] {
        let grouped = Dictionary(grouping: rows) { Self.start(of: $0.date, unit.component) }
        return grouped.map { start, rows in
            var byCategory: [String: Double] = [:]
            for row in rows { byCategory[row.category, default: 0] += row.value }
            let slices = categories.compactMap { name in byCategory[name].map { (name, $0) } }
            return SpendingPeriod(start: start, slices: slices, count: rows.count)
        }
        .sorted { $0.start < $1.start }
    }

    static func start(of date: Date, _ component: Calendar.Component) -> Date {
        NightDates.calendar.dateInterval(of: component, for: date)?.start ?? date
    }

    static func label(for start: Date, _ unit: SpendingOverTimeView.Granularity) -> String {
        switch unit {
        case .day:
            return Noturno.date(start, "EEEE, dd MMM").capitalized(with: Locale(identifier: "pt_BR"))
        case .week:
            let end = NightDates.calendar.date(byAdding: .day, value: 6, to: start) ?? start
            return "Semana de \(Noturno.date(start)) a \(Noturno.date(end))"
        }
    }

    /// Short axis label: "R$ 850", "R$ 1,2 mil".
    static func compact(_ value: Double) -> String {
        if value >= 1000 {
            return "R$ " + (value / 1000).formatted(.number.precision(.fractionLength(0...1)).locale(Locale(identifier: "pt_BR"))) + " mil"
        }
        return "R$ " + value.formatted(.number.precision(.fractionLength(0)).locale(Locale(identifier: "pt_BR")))
    }
}

#if DEBUG
#Preview {
    NavigationStack {
        SpendingOverTimeView(report: .preview)
    }
    .environmentObject(ExpenseReportState())
    .preferredColorScheme(.dark)
}
#endif
