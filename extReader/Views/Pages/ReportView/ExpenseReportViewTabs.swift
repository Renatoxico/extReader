//
//  ExpenseReportViewTabs.swift
//  extReader
//
//  Created by Renato Dias on 26/11/25.
//
import SwiftUI

/// Navigation targets used by `ExpenseReportState`; kept so the shared state compiles unchanged.
enum ReportRoute: Hashable {
    case charts, category(String), merchant(String), allExpenses(Date?, Date?), expense(Int)
}
struct SelectedNightDay: Identifiable {
    let id: Date
}

struct ExpenseReportViewTabs: View {
    let report: ExpenseResponse
    @EnvironmentObject private var state: ExpenseReportState
    @State private var isExporting = false
    @State private var exportedCSVURL: URL? = nil
    @State private var showShareSheet = false
    @State private var showExportError = false
    @State private var addingExpense = false
    @State private var dismissedWarningSignature: String? = nil
    @State private var showingQuality = false
    @State private var showingReview = false
    @State private var celebrating = false

    /// The edited copy of the report once it is loaded, otherwise the report as opened.
    private var current: ExpenseResponse {
        if let loaded = state.report, loaded.sessionToken == report.sessionToken { return loaded }
        return report
    }

    var body: some View {
        let report = current
        let busiestDay = report.NotableDays.sorted{$0.transactions > $1.transactions}.first
        let expensiveDay = report.NotableDays.sorted{$0.total > $1.total}.first
        let recurringExpense = report.SmartGroupExpenselist.sorted{$0.instances > $1.instances}.first
        let attention = attentionCounts(report)
        let warningSignature = attentionSignature(report)
        let showAttention = attention.total > 0 && dismissedWarningSignature != warningSignature
        ZStack {
            BackgroundView()
            VStack(spacing: 8) {
                if let quality = state.quality, quality.isKnown, quality.reportId == report.sessionToken {
                    Button { showingQuality = true } label: {
                        TrustBadge(quality: quality)
                    }
                    .buttonStyle(.plain)
                    .padding(.horizontal, ReportStyle.screenPadding)
                    .transition(.opacity.combined(with: .move(edge: .top)))
                }

                if showAttention {
                    AttentionCard(
                        uncategorized: attention.uncategorized,
                        toReview: attention.toReview,
                        onOpen: { showingReview = true },
                        onDismiss: {
                            withAnimation(.snappy) { dismissedWarningSignature = warningSignature }
                        }
                    )
                    .padding(.horizontal, ReportStyle.screenPadding)
                    .transition(.move(edge: .top).combined(with: .opacity))
                }

                TabView {
                    CategoryChartViewDG(report: report)

                    SpendingOverTimeView(report: report)

                    if((busiestDay != nil) && (expensiveDay != nil) && (recurringExpense != nil))
                    {
                        ExpenseDashboardView(report: report, server: state.insights(for: report))
                    }

                    ExpensesView(groupedList: GroupedExpense.mergedBySimilarName(report.SmartGroupExpenselist), allExpenses: report.AllExpenses)
                }
                .tabViewStyle(.page)
                .indexViewStyle(.page(backgroundDisplayMode: .always))
                .frame(maxWidth: .infinity)
            }
            .padding(.top, 8)
            .animation(.snappy, value: state.quality)
        }
        .navigationBarTitleDisplayMode(.inline)
        .overlay(alignment: .bottom) {
            if state.isSaving {
                ProgressView("Salvando…")
                    .padding()
                    .background(.ultraThinMaterial, in: Capsule())
                    .padding()
            } else if celebrating {
                CelebrationToast(text: "Tudo em ordem neste relatório")
                    .padding(.bottom, 56)
                    .transition(.move(edge: .bottom).combined(with: .opacity))
            }
        }
        .sensoryFeedback(.success, trigger: celebrating) { _, new in new }
        .onChange(of: AttentionKey(token: report.sessionToken, count: attention.total)) { old, new in
            // Celebrate only when the user cleared the last item, not when another report opens.
            guard old.token == new.token, old.count > 0, new.count == 0 else { return }
            withAnimation(.spring(response: 0.45, dampingFraction: 0.8)) { celebrating = true }
            Task {
                try? await Task.sleep(for: .seconds(2.2))
                withAnimation(.easeOut(duration: 0.3)) { celebrating = false }
            }
        }
        .sheet(isPresented: $showingQuality) {
            if let quality = state.quality {
                QualitySheet(quality: quality, reviewCount: attention.total) {
                    // Let the sheet finish closing before pushing the list.
                    Task {
                        try? await Task.sleep(for: .milliseconds(350))
                        showingReview = true
                    }
                }
            }
        }
        .navigationDestination(isPresented: $showingReview) {
            ReviewListView()
        }
        .toolbar {
            ToolbarItem(placement: .navigationBarTrailing) {
                Button {
                    addingExpense = true
                } label: {
                    Image(systemName: "plus")
                }
                .accessibilityLabel("Adicionar despesa")
                .disabled(state.report?.sessionToken != report.sessionToken || state.isSaving)
            }
            ToolbarItem(placement: .navigationBarTrailing) {
                Button {
                    Task { await exportCSV() }
                } label: {
                    if isExporting {
                        ProgressView()
                    } else {
                        Image(systemName: "square.and.arrow.up")
                    }
                }
                .disabled(isExporting)
            }
        }
        .sheet(isPresented: $addingExpense) {
            NightAddExpenseView().environmentObject(state)
        }
        .sheet(isPresented: $showShareSheet, onDismiss: {
            if let url = exportedCSVURL {
                try? FileManager.default.removeItem(at: url)
                exportedCSVURL = nil
            }
        }) {
            if let url = exportedCSVURL {
                ShareSheet(activityItems: [url])
            }
        }
        .alert("Erro", isPresented: $showExportError) {
            Button("OK", role: .cancel) {}
        } message: {
            Text("Não foi possível exportar o relatório.")
        }
        .task(id: self.report.sessionToken) {
            await state.load(self.report)
        }
        .task(id: self.report.sessionToken) {
            await state.loadQuality(for: self.report.sessionToken)
        }
        .task(id: self.report.sessionToken) {
            await state.loadInsights(for: self.report.sessionToken)
        }
    }

    private func exportCSV() async {
        isExporting = true
        defer { isExporting = false }
        do {
            let csvData = try await ExpenseService.shared.exportCSV(sessionId: current.sessionToken)
            let tempURL = FileManager.default.temporaryDirectory
                .appendingPathComponent("despesas-\(UUID().uuidString).csv")
            try csvData.write(to: tempURL)
            exportedCSVURL = tempURL
            showShareSheet = true
        } catch {
            showExportError = true
        }
    }

    private func attentionCounts(_ report: ExpenseResponse) -> (uncategorized: Int, toReview: Int, total: Int) {
        let toReview = report.AllExpenses.filter { state.needsReview($0) }.count
        // One category change fixes every row with the same name, so count names.
        let uncategorized = Set(report.AllExpenses
            .filter { ($0.category ?? "").isUncategorized && !state.needsReview($0) }
            .map(\.expenseName)).count
        return (uncategorized, toReview, uncategorized + toReview)
    }

    /// Changes whenever the set of pending items changes, so a dismissed card returns for new items.
    private func attentionSignature(_ report: ExpenseResponse) -> String {
        let pending = report.AllExpenses.filter { ($0.category ?? "").isUncategorized || state.needsReview($0) }
        guard !pending.isEmpty else { return "" }
        return ([report.sessionToken] + pending.map { "\($0.id)|\($0.category ?? "")" }).joined(separator: "#")
    }
}

private struct AttentionKey: Equatable {
    let token: String
    let count: Int
}

#if DEBUG
#Preview {
    NavigationStack {
        ExpenseReportViewTabs(report: .preview)
    }
    .environmentObject(ExpenseReportState())
}
#endif
