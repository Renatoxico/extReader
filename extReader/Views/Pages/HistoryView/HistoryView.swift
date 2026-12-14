//
//  HistoryView.swift
//  extReader
//
//  Created by Renato Dias on 09/09/25.
//
import SwiftUI

struct HistoryView: View {
    var onSuccess: (ExpenseResponse) -> Void
    @State private var reports: [ReportSummary] = []
    @State private var isLoadingReports = false
    @State private var loadingReportId: String?
    @State private var showErrorAlert = false
    @State private var loadErrorMessage: String?
    @State private var errorMessage = "Houve um erro na comunicação com o servidor."

    var body: some View {
        ZStack {
            BackgroundView()

            ScrollView {
                VStack(alignment: .leading, spacing: 20) {
                    HistoryHeaderView(reportCount: reports.count)
                        .padding(.top, 24)

                    if isLoadingReports && reports.isEmpty {
                        HStack {
                            Spacer()
                            ProgressView("Carregando histórico…")
                                .tint(ReportStyle.brand)
                                .foregroundStyle(.secondary)
                            Spacer()
                        }
                        .padding(.vertical, 48)
                    } else if let loadErrorMessage, reports.isEmpty {
                        HistoryErrorView(message: loadErrorMessage) {
                            Task { await loadReports() }
                        }
                    } else if reports.isEmpty {
                        NoHistoryView()
                    } else {
                        reportList
                    }
                }
                .padding(.horizontal, 20)
                .padding(.bottom, 24)
                .frame(maxWidth: 520)
                .frame(maxWidth: .infinity)
            }
            .scrollBounceBehavior(.basedOnSize)
            .refreshable {
                await loadReports()
            }

            if loadingReportId != nil {
                Color.black.opacity(0.5)
                    .ignoresSafeArea()
                VStack(spacing: 12) {
                    ProgressView()
                        .controlSize(.large)
                        .tint(.white)
                    Text("Abrindo relatório…")
                        .font(.subheadline.weight(.medium))
                }
                .padding(24)
                .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
            }
        }
        .onAppear {
            Task { await loadReports() }
        }
        .alert("Erro", isPresented: $showErrorAlert) {
            Button("OK", role: .cancel) {}
        } message: {
            Text(errorMessage)
        }
    }

    /// All reports in one grouped card, with inset dividers like the upload file list.
    private var reportList: some View {
        LazyVStack(spacing: 0) {
            ForEach(Array(reports.enumerated()), id: \.element.id) { index, report in
                Button {
                    Task { await getReportData(report.reportId) }
                } label: {
                    HistoryItemView(
                        report: report,
                        isLoading: loadingReportId == report.reportId
                    )
                }
                .buttonStyle(HistoryRowStyle())
                .disabled(loadingReportId != nil)

                if index < reports.count - 1 {
                    Divider().overlay(Color.white.opacity(0.04)).padding(.leading, 14 + 46 + 14)
                }
            }
        }
        .clipShape(RoundedRectangle(cornerRadius: ReportStyle.cardRadius, style: .continuous))
        .reportCard()
    }

    func loadReports() async {
        guard !isLoadingReports else { return }

        isLoadingReports = true
        do {
            reports = try await ExpenseService.shared.fetchReports()
            loadErrorMessage = nil
        } catch {
            loadErrorMessage = error.localizedDescription
        }
        isLoadingReports = false
    }

    func getReportData(_ reportId: String) async {
        loadingReportId = reportId
        do {
            let res = try await ExpenseService.shared.fetchExpenses(sessionId: reportId)
            onSuccess(res)
        } catch {
            errorMessage = error.localizedDescription
            showErrorAlert = true
        }
        loadingReportId = nil
    }
}

/// Row highlight while pressed, so the list feels tappable without changing its layout.
private struct HistoryRowStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .background(configuration.isPressed ? Color.white.opacity(0.06) : .clear)
    }
}

/// Load failure, in the same card language as the empty state.
private struct HistoryErrorView: View {
    let message: String
    let onRetry: () -> Void

    var body: some View {
        VStack(spacing: 10) {
            Image(systemName: "exclamationmark.triangle.fill")
                .font(.system(size: 28, weight: .regular))
                .foregroundStyle(.orange)
                .frame(width: 64, height: 64)
                .background(Color.orange.opacity(0.14), in: Circle())
                .accessibilityHidden(true)

            Text("Não foi possível carregar")
                .font(.headline)
                .foregroundStyle(.primary)

            Text(message)
                .font(.footnote)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true)

            Button(action: onRetry) {
                Label("Tentar novamente", systemImage: "arrow.clockwise")
                    .frame(maxWidth: .infinity)
            }
            .buttonStyle(UploadButtonStyle(prominent: true))
            .padding(.top, 6)
        }
        .padding(.vertical, 24)
        .padding(.horizontal, 20)
        .frame(maxWidth: .infinity)
        .reportCard()
    }
}

#Preview {
    HistoryView(onSuccess: {_ in })
}
