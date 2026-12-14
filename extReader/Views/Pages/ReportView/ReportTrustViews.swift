//
//  ReportTrustViews.swift
//  extReader
//
//  The "can I trust this?" layer of the report: a seal when the parser's sum matched the
//  bank's own total to the cent, a sheet that explains the check, one card for everything
//  that still needs the user, and the list where they resolve it.
//

import SwiftUI

extension ReportQuality {
    var tint: Color {
        if isVerified { return ReportStyle.brand }
        if hasMismatch { return .orange }
        return .secondary
    }
}

// MARK: - Trust seal

/// Compact seal at the top of the report. Verified reports get a single, quiet shine.
struct TrustBadge: View {
    let quality: ReportQuality
    @State private var bounce = 0

    var body: some View {
        HStack(spacing: 8) {
            Image(systemName: quality.symbol)
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(quality.tint)
                .symbolEffect(.bounce, value: bounce)
            Text(quality.headline)
                .font(.footnote.weight(.semibold))
                .foregroundStyle(.primary)
                .lineLimit(1)
                .minimumScaleFactor(0.8)
            Spacer(minLength: 4)
            if let banks = quality.banksLabel {
                Text(banks)
                    .font(.caption.weight(.medium))
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
            }
            Image(systemName: "chevron.right")
                .font(.caption2.weight(.bold))
                .foregroundStyle(.tertiary)
        }
        .padding(.horizontal, 14)
        .frame(height: 40)
        .background(quality.tint.opacity(quality.isVerified ? 0.13 : 0.08), in: Capsule())
        .overlay(Capsule().strokeBorder(quality.tint.opacity(0.28), lineWidth: 1))
        .shineOnce(quality.isVerified)
        .contentShape(Capsule())
        .task {
            guard quality.isVerified else { return }
            try? await Task.sleep(for: .milliseconds(500))
            bounce += 1
        }
        .accessibilityElement(children: .combine)
        .accessibilityHint("Mostra como o relatório foi conferido")
    }
}

private struct ShineOnce: ViewModifier {
    let active: Bool
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var phase: CGFloat = -0.6

    func body(content: Content) -> some View {
        content.overlay {
            if active && !reduceMotion {
                GeometryReader { geo in
                    LinearGradient(colors: [.clear, .white.opacity(0.22), .clear], startPoint: .leading, endPoint: .trailing)
                        .frame(width: geo.size.width * 0.4)
                        .offset(x: phase * geo.size.width)
                }
                .clipShape(Capsule())
                .allowsHitTesting(false)
                .onAppear {
                    withAnimation(.easeInOut(duration: 1.2).delay(0.3)) { phase = 1.2 }
                }
            }
        }
    }
}

extension View {
    /// A single light sweep across the view, skipped with Reduce Motion.
    func shineOnce(_ active: Bool) -> some View { modifier(ShineOnce(active: active)) }
}

// MARK: - How the report was checked

struct QualitySheet: View {
    let quality: ReportQuality
    let reviewCount: Int
    var onReview: () -> Void
    @Environment(\.dismiss) private var dismiss
    @State private var bounce = 0

    private var explanation: String {
        if quality.isVerified {
            return "O Somaí somou cada lançamento e chegou exatamente ao valor que o próprio banco informa no documento."
        }
        if quality.hasMismatch {
            return "A soma dos lançamentos não chegou ao valor informado pelo banco. Algum item pode ter sido lido errado ou ficado de fora."
        }
        return "Os lançamentos foram lidos, mas o documento não trazia tudo o que precisávamos para conferir até o último centavo."
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 16) {
                    VStack(spacing: 10) {
                        Image(systemName: quality.symbol)
                            .font(.system(size: 44, weight: .semibold))
                            .foregroundStyle(quality.tint)
                            .symbolEffect(.bounce, value: bounce)
                        Text(quality.headline)
                            .font(.title3.bold())
                            .multilineTextAlignment(.center)
                        Text(explanation)
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                            .multilineTextAlignment(.center)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                    .padding(.top, 8)
                    .padding(.bottom, 4)

                    ForEach(quality.documents) { document in
                        DocumentQualityCard(document: document)
                    }

                    if reviewCount > 0 {
                        Button {
                            dismiss()
                            onReview()
                        } label: {
                            Text(reviewCount == 1 ? "Conferir 1 item" : "Conferir \(reviewCount) itens")
                                .font(.headline)
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 14)
                                .foregroundStyle(.black)
                                .background(ReportStyle.brand, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                        }
                        .buttonStyle(.plain)
                    }
                }
                .padding(ReportStyle.screenPadding)
            }
            .background(BackgroundView())
            .navigationTitle("Conferência")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("OK") { dismiss() }
                }
            }
        }
        .presentationDetents([.medium, .large])
        .presentationDragIndicator(.visible)
        .preferredColorScheme(.dark)
        .tint(ReportStyle.brand)
        .task {
            try? await Task.sleep(for: .milliseconds(250))
            bounce += 1
        }
    }
}

private struct DocumentQualityCard: View {
    let document: ReportQuality.Document

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text(document.title)
                    .font(.headline)
                Spacer(minLength: 8)
                statusPill
            }

            VStack(spacing: 8) {
                if document.isFatura, let stated = document.statedTotal {
                    row("Total da fatura", stated.brl)
                }
                row(document.isFatura ? "Gastos lidos" : "Saídas lidas", document.extractedTotal.brl)
                if document.isFatura, document.mismatched, let stated = document.statedTotal {
                    row("Diferença", abs(stated - document.extractedTotal).brl, tint: .orange)
                }
                row("Lançamentos", "\(document.transactionCount)")
            }

            let notes = document.notes
            if !notes.isEmpty {
                Divider()
                VStack(alignment: .leading, spacing: 8) {
                    ForEach(notes.indices, id: \.self) { index in
                        Label {
                            Text(notes[index].text)
                                .fixedSize(horizontal: false, vertical: true)
                        } icon: {
                            Image(systemName: notes[index].icon)
                                .foregroundStyle(.secondary)
                        }
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                    }
                }
            }
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .reportCard()
    }

    private var status: (text: String, color: Color) {
        if document.matched { return ("Bateu", ReportStyle.brand) }
        if document.mismatched { return ("Não bateu", .orange) }
        return ("Sem total", .secondary)
    }

    private var statusPill: some View {
        let color = status.color
        return Text(status.text)
            .font(.caption.weight(.bold))
            .foregroundStyle(color)
            .padding(.horizontal, 8)
            .padding(.vertical, 3)
            .background(color.opacity(0.15), in: Capsule())
    }

    private func row(_ label: String, _ value: String, tint: Color = .primary) -> some View {
        HStack {
            Text(label)
                .font(.subheadline)
                .foregroundStyle(.secondary)
            Spacer()
            Text(value)
                .font(.subheadline.weight(.semibold))
                .monospacedDigit()
                .foregroundStyle(tint)
        }
    }
}

// MARK: - What still needs the user

/// One calm card for everything left to do: uncategorized items and values to check.
struct AttentionCard: View {
    let uncategorized: Int
    let toReview: Int
    var onOpen: () -> Void
    var onDismiss: () -> Void

    private var title: String {
        let total = uncategorized + toReview
        return total == 1 ? "1 item precisa de você" : "\(total) itens precisam de você"
    }

    private var detail: String {
        var parts: [String] = []
        if toReview > 0 { parts.append(toReview == 1 ? "1 valor para conferir" : "\(toReview) valores para conferir") }
        if uncategorized > 0 { parts.append("\(uncategorized) sem categoria") }
        return parts.joined(separator: " · ")
    }

    var body: some View {
        HStack(spacing: 12) {
            Button(action: onOpen) {
                HStack(spacing: 12) {
                    Image(systemName: toReview > 0 ? "checklist" : "tag")
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(.orange)
                        .frame(width: 32, height: 32)
                        .background(Color.orange.opacity(0.15), in: Circle())
                    VStack(alignment: .leading, spacing: 1) {
                        Text(title)
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(.primary)
                        Text(detail)
                            .font(.caption)
                            .foregroundStyle(.secondary)
                            .lineLimit(1)
                    }
                    Spacer(minLength: 4)
                    Image(systemName: "chevron.right")
                        .font(.caption.weight(.bold))
                        .foregroundStyle(.tertiary)
                }
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)

            Button(action: onDismiss) {
                Image(systemName: "xmark")
                    .font(.caption.weight(.bold))
                    .foregroundStyle(.secondary)
                    .frame(width: 26, height: 26)
                    .background(ReportStyle.chipBackground, in: Circle())
            }
            .buttonStyle(.plain)
            .accessibilityLabel("Dispensar aviso")
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 10)
        .reportCard()
    }
}

/// Everything to resolve, in one place. Empties itself as the user works through it.
struct ReviewListView: View {
    @EnvironmentObject private var state: ExpenseReportState

    private var flagged: [DetailedExpense] {
        (state.report?.AllExpenses ?? []).filter { state.needsReview($0) }
    }

    /// A new category applies to every row with the same name, so list each name once.
    private var uncategorized: [DetailedExpense] {
        var seenNames = Set<String>()
        var result: [DetailedExpense] = []
        for expense in state.report?.AllExpenses ?? []
        where (expense.category ?? "").isUncategorized && !state.needsReview(expense) {
            if seenNames.insert(expense.expenseName).inserted { result.append(expense) }
        }
        return result
    }

    var body: some View {
        let flagged = self.flagged
        let uncategorized = self.uncategorized

        ZStack {
            BackgroundView()
            ScrollView {
                VStack(alignment: .leading, spacing: 24) {
                    if flagged.isEmpty && uncategorized.isEmpty {
                        AllClearView()
                            .transition(.scale(scale: 0.9).combined(with: .opacity))
                    }

                    if !flagged.isEmpty {
                        VStack(alignment: .leading, spacing: 10) {
                            ReportSectionHeader(
                                title: "Valores para conferir",
                                subtitle: "Não conseguimos confirmar estes lançamentos com o documento. Compare com o app do banco."
                            )
                            VStack(spacing: 0) {
                                ForEach(Array(flagged.enumerated()), id: \.element.id) { index, expense in
                                    VStack(spacing: 0) {
                                        ExpenseRowLink(expense: expense)
                                        HStack {
                                            Spacer()
                                            Button {
                                                withAnimation(.snappy) { state.acknowledge(expense) }
                                            } label: {
                                                Label("Está certo", systemImage: "checkmark")
                                                    .font(.footnote.weight(.semibold))
                                                    .foregroundStyle(ReportStyle.brand)
                                                    .padding(.horizontal, 12)
                                                    .frame(height: 30)
                                                    .background(ReportStyle.brand.opacity(0.14), in: Capsule())
                                            }
                                            .buttonStyle(.plain)
                                        }
                                        .padding(.horizontal, 14)
                                        .padding(.bottom, 12)
                                    }
                                    if index < flagged.count - 1 {
                                        Divider().padding(.leading, 14 + ReportStyle.iconSize + 12)
                                    }
                                }
                            }
                            .clipShape(RoundedRectangle(cornerRadius: ReportStyle.cardRadius, style: .continuous))
                            .reportCard()
                        }
                    }

                    if !uncategorized.isEmpty {
                        VStack(alignment: .leading, spacing: 10) {
                            ReportSectionHeader(
                                title: "Sem categoria",
                                subtitle: "Toque para classificar. A categoria vale para todas as compras com o mesmo nome."
                            )
                            VStack(spacing: 0) {
                                ForEach(Array(uncategorized.enumerated()), id: \.element.id) { index, expense in
                                    ExpenseRowLink(expense: expense)
                                    if index < uncategorized.count - 1 {
                                        Divider().padding(.leading, 14 + ReportStyle.iconSize + 12)
                                    }
                                }
                            }
                            .reportCard()
                        }
                    }
                }
                .padding(.horizontal, ReportStyle.screenPadding)
                .padding(.vertical, 16)
                .animation(.snappy, value: flagged.count + uncategorized.count)
            }
        }
        .navigationTitle("Para conferir")
        .navigationBarTitleDisplayMode(.inline)
    }
}

private struct AllClearView: View {
    @State private var bounce = 0

    var body: some View {
        VStack(spacing: 10) {
            Image(systemName: "checkmark.seal.fill")
                .font(.system(size: 52, weight: .semibold))
                .foregroundStyle(ReportStyle.brand)
                .symbolEffect(.bounce, value: bounce)
            Text("Tudo em ordem")
                .font(.title3.bold())
            Text("Nada para conferir neste relatório.")
                .font(.subheadline)
                .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 48)
        .sensoryFeedback(.success, trigger: bounce)
        .task {
            try? await Task.sleep(for: .milliseconds(200))
            bounce += 1
        }
    }
}

// MARK: - Row that knows what a tap should do

/// An expense row: uncategorized rows open the category picker directly,
/// the rest open the expense detail.
struct ExpenseRowLink: View {
    let expense: DetailedExpense
    @EnvironmentObject private var state: ExpenseReportState
    @State private var classifying = false

    var body: some View {
        if (expense.category ?? "").isUncategorized {
            Button { classifying = true } label: {
                ExpenseListItemView(expense: expense)
            }
            .buttonStyle(.plain)
            .disabled(state.isSaving)
            .sheet(isPresented: $classifying) {
                NightChangeCategoryView(expense: expense).environmentObject(state)
            }
        } else {
            NavigationLink(destination: ExpenseDetailView(expense: expense)) {
                ExpenseListItemView(expense: expense)
            }
            .buttonStyle(.plain)
        }
    }
}

// MARK: - Small celebration

struct CelebrationToast: View {
    let text: String

    var body: some View {
        Label(text, systemImage: "sparkles")
            .font(.subheadline.weight(.semibold))
            .foregroundStyle(.primary)
            .padding(.horizontal, 16)
            .padding(.vertical, 10)
            .background(.ultraThinMaterial, in: Capsule())
            .overlay(Capsule().strokeBorder(ReportStyle.brand.opacity(0.4), lineWidth: 1))
            .shadow(color: .black.opacity(0.3), radius: 12, y: 4)
    }
}
