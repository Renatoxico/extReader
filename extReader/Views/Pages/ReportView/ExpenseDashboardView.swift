//
//  ExpenseDashboardView.swift
//  extReader
//
//  Created by Renato Dias on 22/11/25.
//

import SwiftUI

/// The highlights page: a few plain-language insights computed from the expenses
/// themselves (category share, weekly rhythm, small purchases, the places you return to,
/// records), then the biggest expenses.
struct ExpenseDashboardView: View {
    let report: ExpenseResponse

    var body: some View {
        let insights = ReportInsights(expenses: report.AllExpenses)
        let topExpenses = Array(report.SmartGroupExpenselist.sorted { $0.total > $1.total }.prefix(3))

        if insights.isEmpty {
            VStack(spacing: 16) {
                Image(systemName: "chart.bar.xaxis")
                    .font(.system(size: 40))
                    .foregroundStyle(.secondary)
                Text("Dados insuficientes para exibir destaques")
                    .font(.headline)
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        } else {
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    ReportSectionHeader(title: "Destaques do Extrato", subtitle: insights.summary)

                    if let top = insights.topCategory {
                        TopCategoryInsight(category: top.category, value: top.value, share: top.share)
                    }

                    if let rhythm = insights.weekRhythm {
                        WeekRhythmCard(rhythm: rhythm)
                    }

                    if let small = insights.smallPurchases {
                        SmallPurchasesCard(small: small, expenses: report.AllExpenses)
                    }

                    if !insights.regulars.isEmpty {
                        RegularsCard(regulars: insights.regulars)
                    }

                    RecordsCard(insights: insights)

                    TopExpensesView(groupedList: topExpenses, allExpenses: report.AllExpenses)
                }
                .padding(.horizontal, ReportStyle.screenPadding)
                .padding(.top, 16)
                // Room for the page dots of the report TabView.
                .padding(.bottom, 48)
            }
        }
    }
}

// MARK: - Insights

/// Everything the highlights page shows, worked out once from the expense rows.
struct ReportInsights {
    struct Regular: Identifiable {
        var id: String { name }
        let name: String
        let category: String
        let visits: Int
        let total: Double
        let expenses: [DetailedExpense]
    }
    struct WeekRhythm {
        /// Average spent on each weekday that falls in the report, Sunday first.
        let averages: [Double]
        let peak: Int
        let quiet: Int
    }
    struct SmallPurchases {
        let threshold: Double
        let count: Int
        let total: Double
        let share: Double
        let category: String?
    }
    struct Day {
        let date: String
        let total: Double
        let count: Int
        let expenses: [DetailedExpense]
    }

    let total: Double
    let count: Int
    let dayCount: Int
    let topCategory: (category: String, value: Double, share: Double)?
    let weekRhythm: WeekRhythm?
    let smallPurchases: SmallPurchases?
    let regulars: [Regular]
    let biggest: DetailedExpense?
    let priciestDay: Day?
    let busiestDay: Day?

    var isEmpty: Bool { count == 0 }

    var summary: String {
        guard count > 0 else { return "" }
        let average = total / Double(count)
        return "\(count) \(count == 1 ? "compra" : "compras") · média de \(average.brl) por compra"
    }

    init(expenses: [DetailedExpense]) {
        let calendar = NightDates.calendar
        total = expenses.reduce(0) { $0 + $1.value }
        count = expenses.count

        // Category share, from the rows so it matches the category page.
        let byCategory = Dictionary(grouping: expenses) { CategoryChartViewDG.categoryKey($0.category) }
            .mapValues { $0.reduce(0) { $0 + $1.value } }
        if total > 0, let top = byCategory.filter({ !$0.key.isUncategorized }).max(by: { $0.value < $1.value }) {
            topCategory = (top.key, top.value, top.value / total)
        } else {
            topCategory = nil
        }

        // Weekly rhythm: average per weekday, counting how often each weekday occurs in the range.
        let dated = expenses.compactMap { e in NightDates.parse(e.date).map { (date: $0, value: e.value) } }
        if let first = dated.map(\.date).min(), let last = dated.map(\.date).max() {
            let days = NightDates.days(first, last)
            dayCount = days.count
            var occurrences = [Int](repeating: 0, count: 7)
            for day in days { occurrences[calendar.component(.weekday, from: day) - 1] += 1 }
            var sums = [Double](repeating: 0, count: 7)
            for row in dated { sums[calendar.component(.weekday, from: row.date) - 1] += row.value }
            let averages = (0..<7).map { occurrences[$0] > 0 ? sums[$0] / Double(occurrences[$0]) : 0 }
            if days.count >= 7, let peak = averages.indices.max(by: { averages[$0] < averages[$1] }),
               let quiet = averages.indices.filter({ occurrences[$0] > 0 }).min(by: { averages[$0] < averages[$1] }),
               averages[peak] > 0 {
                weekRhythm = WeekRhythm(averages: averages, peak: peak, quiet: quiet)
            } else {
                weekRhythm = nil
            }
        } else {
            dayCount = 0
            weekRhythm = nil
        }

        // Small purchases: what everything under R$ 50 adds up to.
        let threshold = 50.0
        let small = expenses.filter { $0.value > 0 && $0.value < threshold }
        if small.count >= 3, total > 0 {
            let smallTotal = small.reduce(0) { $0 + $1.value }
            let topSmall = Dictionary(grouping: small) { CategoryChartViewDG.categoryKey($0.category) }
                .max { $0.value.count < $1.value.count }?.key
            smallPurchases = SmallPurchases(threshold: threshold, count: small.count, total: smallTotal,
                                            share: smallTotal / total, category: topSmall)
        } else {
            smallPurchases = nil
        }

        // Places you return to: merchants with 2+ purchases, similar names merged.
        let byMerchant: [String: [DetailedExpense]] = Dictionary(grouping: expenses) { Self.merchantKey($0.expenseName) }
        var found: [Regular] = []
        for (key, rows) in byMerchant where !key.isEmpty && rows.count >= 2 {
            found.append(Self.regular(key: key, rows: rows))
        }
        found.sort { $0.visits != $1.visits ? $0.visits > $1.visits : $0.total > $1.total }
        regulars = Array(found.prefix(4))

        // Records.
        biggest = expenses.max { $0.value < $1.value }
        let days = Dictionary(grouping: expenses, by: \.date).map { date, rows in
            Day(date: date, total: rows.reduce(0) { $0 + $1.value }, count: rows.count, expenses: rows)
        }
        priciestDay = days.max { $0.total < $1.total }
        busiestDay = days.max { $0.count != $1.count ? $0.count < $1.count : $0.total < $1.total }
    }

    private static func regular(key: String, rows: [DetailedExpense]) -> Regular {
        var counts: [String: Int] = [:]
        for row in rows { counts[CategoryChartViewDG.categoryKey(row.category), default: 0] += 1 }
        let category = counts.max { $0.value < $1.value }?.key ?? ""
        let total = rows.reduce(0.0) { $0 + $1.value }
        return Regular(name: key.capitalized(with: Locale(identifier: "pt_BR")), category: category,
                       visits: rows.count, total: total, expenses: rows)
    }

    /// A merchant name reduced to what identifies it, so card-statement variants of the
    /// same place group together: "UBER UBER TRIP 123" and "UBER TRIP" both become "UBER TRIP".
    /// Letters only, repeated words collapsed, cut after two meaningful words
    /// (connectors such as "de" or "do" are kept but not counted: "Pão de Açúcar").
    static func merchantKey(_ name: String) -> String {
        let folded = name.uppercased().folding(options: .diacriticInsensitive, locale: Locale(identifier: "pt_BR"))
        let connectors: Set<Substring> = ["DE", "DO", "DA", "DOS", "DAS", "E"]
        var words: [Substring] = []
        var meaningful = 0
        for word in folded.split(whereSeparator: { !$0.isLetter }) where word.count > 1 && words.last != word {
            words.append(word)
            if !connectors.contains(word) { meaningful += 1 }
            if meaningful == 2 { break }
        }
        while let last = words.last, connectors.contains(last) { words.removeLast() }
        return words.joined(separator: " ")
    }

    static let weekdayNames = ["domingo", "segunda", "terça", "quarta", "quinta", "sexta", "sábado"]
    static let weekdayInitials = ["D", "S", "T", "Q", "Q", "S", "S"]
}

// MARK: - Cards

/// Average spending per weekday as seven glass columns, with the busiest one lit.
private struct WeekRhythmCard: View {
    let rhythm: ReportInsights.WeekRhythm
    @State private var grown = false

    var body: some View {
        let accent = Noturno.amber
        let maxValue = rhythm.averages.max() ?? 1
        let peakName = ReportInsights.weekdayNames[rhythm.peak]
        let ratio = rhythm.averages[rhythm.quiet] > 0 ? rhythm.averages[rhythm.peak] / rhythm.averages[rhythm.quiet] : 0

        VStack(alignment: .leading, spacing: 14) {
            InsightHeader(symbol: "calendar", color: accent, title: "Ritmo da semana")
            (Text("Seu dia mais caro é ") + Text(rhythm.peak == 0 || rhythm.peak == 6 ? "o \(peakName)" : "a \(peakName)").foregroundColor(accent))
                .font(.headline)
            Text(ratio >= 1.5
                 ? "Em média \(rhythm.averages[rhythm.peak].brl), \(ratio.formatted(.number.precision(.fractionLength(1)).locale(Locale(identifier: "pt_BR"))))× o seu dia mais tranquilo (\(ReportInsights.weekdayNames[rhythm.quiet]))."
                 : "Em média \(rhythm.averages[rhythm.peak].brl). Seus gastos estão bem distribuídos na semana.")
                .font(.footnote)
                .foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)

            HStack(alignment: .bottom, spacing: 8) {
                ForEach(0..<7, id: \.self) { day in
                    let isPeak = day == rhythm.peak
                    let fraction = maxValue > 0 ? rhythm.averages[day] / maxValue : 0
                    VStack(spacing: 6) {
                        Capsule()
                            .fill(isPeak
                                  ? AnyShapeStyle(LinearGradient(colors: [accent.mix(with: .white, by: 0.2), accent.mix(with: .black, by: 0.2)], startPoint: .top, endPoint: .bottom))
                                  : AnyShapeStyle(Color.white.opacity(0.14)))
                            .overlay(Capsule().strokeBorder(.white.opacity(isPeak ? 0.4 : 0.08), lineWidth: 0.5))
                            .frame(height: max(6, 84 * fraction * (grown ? 1 : 0)))
                            .frame(height: 84, alignment: .bottom)
                        Text(ReportInsights.weekdayInitials[day])
                            .font(.caption2.weight(isPeak ? .bold : .medium))
                            .foregroundStyle(isPeak ? accent : .secondary)
                    }
                    .frame(maxWidth: .infinity)
                    .accessibilityElement()
                    .accessibilityLabel("\(ReportInsights.weekdayNames[day]), média \(rhythm.averages[day].brl)")
                }
            }
        }
        .padding(18)
        .frame(maxWidth: .infinity, alignment: .leading)
        .reportCard(tint: accent)
        .onAppear {
            withAnimation(.spring(response: 0.8, dampingFraction: 0.85).delay(0.1)) { grown = true }
        }
    }
}

/// What every purchase under R$ 50 adds up to: the small stuff that is easy to miss.
private struct SmallPurchasesCard: View {
    let small: ReportInsights.SmallPurchases
    let expenses: [DetailedExpense]

    var body: some View {
        let tint = small.category.map { Color.forCategory($0) } ?? .white
        let rows = expenses.filter { $0.value > 0 && $0.value < small.threshold }.sorted { $0.value > $1.value }
        NavigationLink {
            CategoryListView(category: "Compras abaixo de \(small.threshold.brl)", expenses: rows, total: small.total)
        } label: {
            VStack(alignment: .leading, spacing: 10) {
                InsightHeader(symbol: "circle.grid.3x3.fill", color: tint, title: "Pequenos gastos", chevron: true)
                HStack(alignment: .firstTextBaseline, spacing: 8) {
                    Text(small.total.brl)
                        .moneyFont(28)
                        .foregroundStyle(.primary)
                    Text(small.share.formatted(.percent.precision(.fractionLength(0))) + " do total")
                        .font(.footnote.weight(.semibold))
                        .foregroundStyle(tint)
                }
                Text("\(small.count) compras abaixo de \(small.threshold.brl)\(small.category.map { ", a maioria em \($0.categoryShortName)" } ?? ""). Sozinhas parecem pouco; juntas, somam isso.")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
                    .multilineTextAlignment(.leading)

                // One dot per small purchase, so the count is felt, not just read.
                DotStrip(count: small.count, color: tint)
            }
            .padding(18)
            .frame(maxWidth: .infinity, alignment: .leading)
            .reportCard(tint: small.category == nil ? nil : tint)
        }
        .buttonStyle(.plain)
    }
}

private struct DotStrip: View {
    let count: Int
    let color: Color

    var body: some View {
        let shown = min(count, 60)
        LazyVGrid(columns: Array(repeating: GridItem(.fixed(9), spacing: 5), count: 20), alignment: .leading, spacing: 5) {
            ForEach(0..<shown, id: \.self) { _ in
                Circle().fill(color.opacity(0.75)).frame(width: 9, height: 9)
            }
        }
        .accessibilityHidden(true)
    }
}

/// Merchants you went back to, with visit counts; similar statement names are merged.
private struct RegularsCard: View {
    let regulars: [ReportInsights.Regular]

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            InsightHeader(symbol: "arrow.triangle.2.circlepath", color: .white.opacity(0.6), title: "Onde você mais volta")
                .padding(.horizontal, 4)
            VStack(spacing: 0) {
                ForEach(Array(regulars.enumerated()), id: \.element.id) { index, regular in
                    NavigationLink {
                        CategoryListView(category: regular.name, expenses: regular.expenses, total: regular.total)
                    } label: {
                        HStack(spacing: 12) {
                            CategoryIcon(category: regular.category)
                            VStack(alignment: .leading, spacing: 2) {
                                Text(regular.name)
                                    .font(.body.weight(.medium))
                                    .lineLimit(1)
                                Text("\(regular.visits) vezes · média de \((regular.total / Double(regular.visits)).brl)")
                                    .font(.footnote)
                                    .foregroundStyle(.secondary)
                                    .lineLimit(1)
                            }
                            Spacer(minLength: 8)
                            Text(regular.total.brl)
                                .moneyStyle(.body.weight(.semibold))
                            Image(systemName: "chevron.right")
                                .font(.footnote.weight(.semibold))
                                .foregroundStyle(.tertiary)
                        }
                        .padding(.horizontal, 14)
                        .padding(.vertical, 12)
                        .categoryWash(regular.category)
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)

                    if index < regulars.count - 1 {
                        Divider().overlay(Color.white.opacity(0.04)).padding(.leading, 14 + ReportStyle.iconSize + 12)
                    }
                }
            }
            .clipShape(RoundedRectangle(cornerRadius: ReportStyle.cardRadius, style: .continuous))
            .reportCard()
        }
    }
}

/// The single biggest purchase, the priciest day and the busiest day, as one list.
private struct RecordsCard: View {
    let insights: ReportInsights

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            InsightHeader(symbol: "trophy.fill", color: .white.opacity(0.6), title: "Recordes")
                .padding(.horizontal, 4)
            VStack(spacing: 0) {
                if let biggest = insights.biggest {
                    NavigationLink { ExpenseDetailView(expense: biggest) } label: {
                        recordRow(icon: AnyView(CategoryIcon(category: biggest.category ?? "")),
                                  title: "Maior compra", detail: biggest.expenseName, value: biggest.value.brl,
                                  category: biggest.category)
                    }
                    .buttonStyle(.plain)
                }
                if let day = insights.priciestDay {
                    divider
                    NavigationLink {
                        CategoryListView(category: "Dia mais caro", expenses: day.expenses, total: day.total)
                    } label: {
                        recordRow(icon: AnyView(GlossyTile(symbol: "flame.fill", color: .pink)),
                                  title: "Dia mais caro", detail: day.date, value: day.total.brl, category: nil)
                    }
                    .buttonStyle(.plain)
                }
                if let day = insights.busiestDay, day.date != insights.priciestDay?.date || insights.priciestDay == nil {
                    divider
                    NavigationLink {
                        CategoryListView(category: "Dia mais movimentado", expenses: day.expenses, total: day.total)
                    } label: {
                        recordRow(icon: AnyView(GlossyTile(symbol: "bolt.fill", color: .purple)),
                                  title: "Dia mais movimentado", detail: day.date,
                                  value: day.count == 1 ? "1 compra" : "\(day.count) compras", category: nil)
                    }
                    .buttonStyle(.plain)
                }
            }
            .clipShape(RoundedRectangle(cornerRadius: ReportStyle.cardRadius, style: .continuous))
            .reportCard()
        }
    }

    private var divider: some View {
        Divider().overlay(Color.white.opacity(0.04)).padding(.leading, 14 + ReportStyle.iconSize + 12)
    }

    private func recordRow(icon: AnyView, title: String, detail: String, value: String, category: String?) -> some View {
        HStack(spacing: 12) {
            icon
            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(.footnote)
                    .foregroundStyle(.secondary)
                Text(detail)
                    .font(.body.weight(.medium))
                    .lineLimit(1)
            }
            Spacer(minLength: 8)
            Text(value)
                .moneyStyle(.body.weight(.semibold))
            Image(systemName: "chevron.right")
                .font(.footnote.weight(.semibold))
                .foregroundStyle(.tertiary)
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 12)
        .categoryWash(category)
        .contentShape(Rectangle())
    }
}

/// Small title line used by the insight cards.
private struct InsightHeader: View {
    let symbol: String
    let color: Color
    let title: String
    var chevron = false

    var body: some View {
        HStack(spacing: 6) {
            Image(systemName: symbol)
                .font(.caption.weight(.bold))
                .foregroundStyle(color)
            Text(title)
                .font(.footnote.weight(.semibold))
                .foregroundStyle(.secondary)
            if chevron {
                Spacer()
                Image(systemName: "chevron.right")
                    .font(.footnote.weight(.semibold))
                    .foregroundStyle(.tertiary)
            }
        }
    }
}

/// One plain sentence about where the money went, with a bar that fills on appear.
private struct TopCategoryInsight: View {
    let category: String
    let value: Double
    let share: Double
    @State private var filled = false

    var body: some View {
        let color = Color.forCategory(category)
        HStack(alignment: .top, spacing: 14) {
            CategoryIcon(category: category, size: 44)
            VStack(alignment: .leading, spacing: 8) {
                Text("Para onde foi a maior parte")
                    .font(.caption.weight(.medium))
                    .foregroundStyle(.secondary)
                (Text(category.categoryShortName).foregroundColor(color)
                 + Text(" levou \(share.formatted(.percent.precision(.fractionLength(0)))) dos seus gastos"))
                    .font(.headline)
                    .fixedSize(horizontal: false, vertical: true)
                GeometryReader { geo in
                    ZStack(alignment: .leading) {
                        Capsule().fill(ReportStyle.chipBackground)
                        Capsule()
                            .fill(color.gradient)
                            .frame(width: max(6, geo.size.width * (filled ? share : 0)))
                    }
                }
                .frame(height: 6)
                Text(value.brl)
                    .font(.footnote.weight(.semibold))
                    .monospacedDigit()
                    .foregroundStyle(.secondary)
            }
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .reportCard(tint: color)
        .onAppear {
            withAnimation(.spring(response: 0.9, dampingFraction: 0.85).delay(0.15)) { filled = true }
        }
        .accessibilityElement(children: .combine)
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
