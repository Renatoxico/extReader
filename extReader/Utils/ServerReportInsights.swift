//
//  ServerReportInsights.swift
//  extReader
//
//  Highlights computed by the API (GET /v2/extract/summary/{id}/insights), so the app and the
//  web show the same numbers. When the endpoint is missing (older server) or fails, the app
//  falls back to `ReportInsights(expenses:)`, which computes the same thing on the device.
//

import Foundation

struct ServerReportInsights: Decodable, Equatable {
    let reportId: String
    let total: Double
    let count: Int
    let period: Period?
    let topCategory: CategoryShare?
    let weekRhythm: WeekRhythm?
    let smallPurchases: SmallPurchases?
    let regulars: [Regular]
    let biggest: Expense?
    let priciestDay: Day?
    let busiestDay: Day?

    struct Period: Decodable, Equatable {
        let start: String
        let end: String
        let dayCount: Int
    }
    struct CategoryShare: Decodable, Equatable {
        let category: String
        let total: Double
        let count: Int
        let share: Double
    }
    struct WeekRhythm: Decodable, Equatable {
        let averages: [Double]
        let peak: Int
        let quiet: Int
    }
    struct SmallPurchases: Decodable, Equatable {
        let threshold: Double
        let count: Int
        let total: Double
        let share: Double
        let category: String?
    }
    struct Regular: Decodable, Equatable {
        let name: String
        let merchantKey: String
        let category: String
        let visits: Int
        let total: Double
        let expenseIds: [Int64]
    }
    struct Expense: Decodable, Equatable {
        let expenseId: Int64?
    }
    struct Day: Decodable, Equatable {
        /// ISO date, "2026-10-03".
        let date: String
        let total: Double
        let count: Int
    }

    enum CodingKeys: String, CodingKey {
        case reportId, total, count, period, topCategory, weekRhythm, smallPurchases, regulars, biggest, priciestDay, busiestDay
    }

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        reportId = try c.decode(String.self, forKey: .reportId)
        total = try c.decode(Double.self, forKey: .total)
        count = try c.decode(Int.self, forKey: .count)
        period = try c.decodeIfPresent(Period.self, forKey: .period)
        topCategory = try c.decodeIfPresent(CategoryShare.self, forKey: .topCategory)
        weekRhythm = try c.decodeIfPresent(WeekRhythm.self, forKey: .weekRhythm)
        smallPurchases = try c.decodeIfPresent(SmallPurchases.self, forKey: .smallPurchases)
        regulars = try c.decodeIfPresent([Regular].self, forKey: .regulars) ?? []
        biggest = try c.decodeIfPresent(Expense.self, forKey: .biggest)
        priciestDay = try c.decodeIfPresent(Day.self, forKey: .priciestDay)
        busiestDay = try c.decodeIfPresent(Day.self, forKey: .busiestDay)
    }

    /// True when these numbers were computed from the same rows the app has now. After an edit the
    /// app shows its own numbers until the fresh server answer arrives.
    func matches(_ report: ExpenseResponse) -> Bool {
        guard reportId == report.sessionToken, count == report.AllExpenses.count else { return false }
        let localTotal = report.AllExpenses.reduce(0) { $0 + $1.value }
        return abs(localTotal - total) < 0.005
    }

    /// "2026-10-03" -> "03/10/2026", the format `DetailedExpense.date` uses.
    static func displayDate(_ iso: String) -> String {
        let parts = iso.split(separator: "-")
        guard parts.count == 3 else { return iso }
        return "\(parts[2])/\(parts[1])/\(parts[0])"
    }
}

extension ReportInsights {
    /// The server's highlights, joined back to the app's own rows so every card can still open
    /// the expenses behind it.
    init(server: ServerReportInsights, expenses: [DetailedExpense]) {
        let byId = Dictionary(expenses.compactMap { e in e.expenseId.map { ($0, e) } }, uniquingKeysWith: { first, _ in first })

        total = server.total
        count = server.count
        dayCount = server.period?.dayCount ?? 0
        topCategory = server.topCategory.map { (category: $0.category, value: $0.total, share: $0.share) }
        weekRhythm = server.weekRhythm.flatMap { rhythm in
            guard rhythm.averages.count == 7, rhythm.averages.indices.contains(rhythm.peak),
                  rhythm.averages.indices.contains(rhythm.quiet) else { return nil }
            return WeekRhythm(averages: rhythm.averages, peak: rhythm.peak, quiet: rhythm.quiet)
        }
        smallPurchases = server.smallPurchases.map {
            SmallPurchases(threshold: $0.threshold, count: $0.count, total: $0.total, share: $0.share, category: $0.category)
        }
        regulars = server.regulars.map { regular in
            Regular(name: regular.name, category: regular.category, visits: regular.visits, total: regular.total,
                    expenses: regular.expenseIds.compactMap { byId[$0] })
        }
        biggest = server.biggest?.expenseId.flatMap { byId[$0] } ?? expenses.max { $0.value < $1.value }

        func day(_ day: ServerReportInsights.Day?) -> Day? {
            guard let day else { return nil }
            let date = ServerReportInsights.displayDate(day.date)
            return Day(date: date, total: day.total, count: day.count, expenses: expenses.filter { $0.date == date })
        }
        priciestDay = day(server.priciestDay)
        busiestDay = day(server.busiestDay)
    }
}
