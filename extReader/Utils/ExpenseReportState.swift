import Foundation
import Combine

typealias NightReportStore = ExpenseReportState

@MainActor final class ExpenseReportState: ObservableObject {
    @Published private(set) var report: ExpenseResponse?
    @Published private(set) var isSaving = false
    @Published private(set) var revision = 0
    private var stableIDs: [String: Int] = [:]
    private var nextID = 0
    private var originals: [Int: DetailedExpense] = [:]
    func expense(_ id: Int) -> DetailedExpense? { originals[id] }
    func count(named name: String) -> Int { report?.AllExpenses.filter { $0.expenseName == name }.count ?? 0 }
    /// Every spelling in the report that is the same merchant as `name` (see `merchantKey`), `name` first.
    func names(similarTo name: String) -> [String] {
        let key = name.merchantKey
        let others = Set(report?.AllExpenses.map(\.expenseName).filter { $0 != name && $0.merchantKey == key } ?? [])
        return [name] + others.sorted()
    }
    /// Purchases in the report under any spelling of the merchant.
    func count(similarTo name: String) -> Int {
        let key = name.merchantKey
        return report?.AllExpenses.filter { $0.expenseName.merchantKey == key }.count ?? 0
    }
    func update(_ operation: (String) async throws -> ExpenseResponse) async throws {
        guard let report, !isSaving else { throw ExpenseService.NetworkError.serverError("Aguarde o relatório terminar de salvar.") }
        isSaving = true
        defer { isSaving = false }
        let updated = try await operation(report.sessionToken)
        await load(updated)
        // Edits change the highlights and can clear rows to review: refresh both in the background.
        let reportId = report.sessionToken
        Task { await loadInsights(for: reportId) }
        Task { await loadQuality(for: reportId) }
    }
    static func message(for error: Error) -> String {
        if case ExpenseService.NetworkError.serverError(let message) = error { return message }
        if error is URLError { return "Não foi possível conectar. Verifique sua internet e tente novamente." }
        return "Não foi possível salvar. Confira sua conexão e sua sessão e tente novamente."
    }
    // MARK: Parser confidence and items to review

    @Published private(set) var quality: ReportQuality?
    @Published private(set) var acknowledged: Set<Int64> = []
    private var qualityReportID: String?

    /// Loads the parser's confidence for a report. Failures are silent: the report simply shows no seal.
    func loadQuality(for reportId: String) async {
        if qualityReportID != reportId {
            quality = nil
            qualityReportID = reportId
            acknowledged = ReviewAcknowledgements.load(reportId)
        }
        guard let loaded = try? await ExpenseService.shared.fetchQuality(reportId: reportId),
              qualityReportID == reportId else { return }
        quality = loaded
        // Rows confirmed on this device before the server stored it: send them once.
        let pending = acknowledged.intersection(loaded.reviewExpenseIds)
        for id in pending {
            _ = try? await ExpenseService.shared.setReviewAcknowledged(reportId: reportId, expenseId: id, acknowledged: true)
        }
    }

    /// True when the parser could not verify this row and the user has not confirmed it yet.
    func needsReview(_ expense: DetailedExpense) -> Bool {
        guard let id = expense.expenseId, let quality else { return false }
        return quality.reviewExpenseIds.contains(id) && !acknowledged.contains(id)
    }

    /// The user says the row is right. Hidden at once; saved on the server so the web and other
    /// devices stop asking too. Also kept on this device, which covers servers without the endpoint.
    func acknowledge(_ expense: DetailedExpense) {
        guard let id = expense.expenseId, let reportId = qualityReportID else { return }
        acknowledged.insert(id)
        ReviewAcknowledgements.save(acknowledged, for: reportId)
        Task {
            guard let updated = try? await ExpenseService.shared.setReviewAcknowledged(
                reportId: reportId, expenseId: id, acknowledged: true),
                  qualityReportID == reportId else { return }
            quality = updated
        }
    }

    // MARK: Highlights

    @Published private(set) var serverInsights: ServerReportInsights?
    private var insightsReportID: String?

    /// Loads the server's highlights. Failures are silent: the page computes them on the device.
    func loadInsights(for reportId: String) async {
        if insightsReportID != reportId {
            serverInsights = nil
            insightsReportID = reportId
        }
        guard let loaded = try? await ExpenseService.shared.fetchInsights(reportId: reportId),
              insightsReportID == reportId else { return }
        serverInsights = loaded
    }

    /// The server's highlights when they match the rows on screen, otherwise nil.
    func insights(for report: ExpenseResponse) -> ServerReportInsights? {
        guard let serverInsights, serverInsights.matches(report) else { return nil }
        return serverInsights
    }

    @Published var prepared: PreparedReport?
    @Published var month: YearMonth?
    @Published var path: [ReportRoute] = []
    @Published var selectedDay: SelectedNightDay?
    @Published var focusDay: Date?
    @Published var highlightedDay: Date?
    @Published var feedback = 0
    var current: FilteredReport? { month.flatMap { prepared?.filtered[$0] } ?? prepared?.all }
    func openDay(_ date: Date) { selectedDay = SelectedNightDay(id: date); highlightedDay = date; feedback += 1 }
    func push(_ route: ReportRoute) { path.append(route); feedback += 1 }
    func load(_ response: ExpenseResponse) async {
        var mapped: [Int: DetailedExpense] = [:]
        let rows = response.AllExpenses.enumerated().compactMap { index, expense -> NightExpense? in
            guard let date = NightDates.parse(expense.date) else { return nil }
            let category = expense.category?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
            let key = expense.expenseId.map { "server-\($0)" } ?? "legacy-\(index)-\(expense.id)"
            let id: Int
            if let existing = stableIDs[key] { id = existing }
            else { id = nextID; nextID += 1; stableIDs[key] = id }
            mapped[id] = expense
            return NightExpense(id: id, name: expense.expenseName, date: date, value: expense.value, category: category.isEmpty ? "Outros / Transferências" : category)
        }
        let summaries = response.ExpensesByCategory.reduce(into: [String: Double]()) { result, cat in
            let name = cat.category.trimmingCharacters(in: .whitespacesAndNewlines)
            result[name.isEmpty ? "Outros / Transferências" : name, default: 0] += cat.value
        }
        let result = await Task.detached(priority: .userInitiated) { PreparedReport.prepare(expenses: rows, summaries: summaries) }.value
        report = response
        originals = mapped
        prepared = result
        if let month, !result.months.contains(month) { self.month = nil }
        revision += 1
    }
    func fromSheet(_ route: ReportRoute, focus: Date? = nil) {
        focusDay = focus
        selectedDay = nil
        Task { @MainActor in
            try? await Task.sleep(for: .milliseconds(300))
            push(route)
        }
    }
}
