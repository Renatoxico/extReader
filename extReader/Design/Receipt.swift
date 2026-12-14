//
//  Receipt.swift
//  extReader
//
//  Small receipt touches that echo the Somaí wordmark: the green double underline
//  under a total, a dashed rule before it, and a shareable paper summary.
//

import SwiftUI

enum ReceiptStyle {
    static let green = Color(hex: 0x34C77B)
    static let paper = Color(hex: 0xF4F5F2)
    static let ink = Color(hex: 0x14171B)
}

/// Two thin rounded green bars, like the underline of the wordmark: "this is the total".
struct ReceiptUnderline: View {
    var thickness: CGFloat = 2.5
    var gap: CGFloat = 2.5

    var body: some View {
        VStack(spacing: gap) {
            Capsule().fill(ReceiptStyle.green).frame(height: thickness)
            Capsule().fill(ReceiptStyle.green).frame(height: thickness)
        }
        .accessibilityHidden(true)
    }
}

extension View {
    /// Puts the green double underline under this view, as wide as the view itself.
    /// Hidden keeps the same spacing, so toggling it does not move the layout.
    func receiptUnderline(thickness: CGFloat = 2.5, spacing: CGFloat = 4, visible: Bool = true) -> some View {
        padding(.bottom, thickness * 2 + 2.5 + spacing)
            .overlay(alignment: .bottom) {
                ReceiptUnderline(thickness: thickness)
                    .opacity(visible ? 1 : 0)
                    .animation(.snappy, value: visible)
            }
    }
}

/// A dashed horizontal rule, where a list ends and its total begins.
struct DashedRule: View {
    var color: Color = .white.opacity(0.2)

    var body: some View {
        Line()
            .stroke(color, style: StrokeStyle(lineWidth: 1, lineCap: .round, dash: [4, 4]))
            .frame(height: 1)
            .accessibilityHidden(true)
    }

    private struct Line: Shape {
        func path(in rect: CGRect) -> Path {
            Path { p in p.move(to: CGPoint(x: 0, y: rect.midY)); p.addLine(to: CGPoint(x: rect.maxX, y: rect.midY)) }
        }
    }
}

/// A rectangle whose bottom edge is torn into small triangles, like receipt paper.
struct TornPaper: Shape {
    var tooth: CGFloat = 10

    func path(in rect: CGRect) -> Path {
        Path { p in
            let depth = tooth * 0.6
            p.move(to: .zero)
            p.addLine(to: CGPoint(x: rect.maxX, y: 0))
            p.addLine(to: CGPoint(x: rect.maxX, y: rect.maxY - depth))
            let count = max(1, Int((rect.width / tooth).rounded()))
            let step = rect.width / CGFloat(count)
            for i in stride(from: count, to: 0, by: -1) {
                let x = CGFloat(i) * step
                p.addLine(to: CGPoint(x: x - step / 2, y: rect.maxY))
                p.addLine(to: CGPoint(x: x - step, y: rect.maxY - depth))
            }
            p.closeSubpath()
        }
    }
}

// MARK: - Shareable summary

/// The report as a paper receipt: each category with its amount, a dashed rule, and
/// the total with the green double underline, ending in a torn edge.
struct ReceiptSummaryView: View {
    let categories: [TotalByCategory]
    let total: Double
    let count: Int
    let range: String

    var body: some View {
        VStack(spacing: 14) {
            VStack(spacing: 8) {
                Image("somai-mark").resizable().scaledToFit().frame(width: 30)
                Image("somai-wordmark").resizable().scaledToFit().frame(width: 92)
            }
            .padding(.top, 6)

            VStack(spacing: 2) {
                Text("RESUMO DE GASTOS")
                    .font(.system(.caption, design: .monospaced).weight(.bold))
                    .tracking(1.5)
                Text(range)
                    .font(.system(.caption, design: .monospaced))
                    .foregroundStyle(ReceiptStyle.ink.opacity(0.6))
            }

            DashedRule(color: ReceiptStyle.ink.opacity(0.35))

            VStack(spacing: 9) {
                ForEach(categories, id: \.category) { item in
                    HStack(spacing: 8) {
                        Circle().fill(Color.forCategory(item.category)).frame(width: 7, height: 7)
                        Text(item.category.categoryShortName)
                            .lineLimit(1)
                        Spacer(minLength: 8)
                        Text(item.value.brl)
                            .monospacedDigit()
                    }
                    .font(.system(.subheadline, design: .monospaced))
                }
            }

            DashedRule(color: ReceiptStyle.ink.opacity(0.35))

            HStack(alignment: .firstTextBaseline) {
                Text("TOTAL")
                    .font(.system(.headline, design: .monospaced).weight(.heavy))
                Spacer()
                Text(total.brl)
                    .font(.system(.title3, design: .rounded).weight(.heavy))
                    .monospacedDigit()
                    .receiptUnderline()
            }

            Text("\(count) \(count == 1 ? "despesa" : "despesas") · \(categories.count) \(categories.count == 1 ? "categoria" : "categorias")")
                .font(.system(.caption2, design: .monospaced))
                .foregroundStyle(ReceiptStyle.ink.opacity(0.55))
                .padding(.top, 4)
            Text("Obrigado por cuidar do seu dinheiro.")
                .font(.system(.caption2, design: .monospaced))
                .foregroundStyle(ReceiptStyle.ink.opacity(0.55))
                .padding(.bottom, 14)
        }
        .foregroundStyle(ReceiptStyle.ink)
        .padding(.horizontal, 22)
        .padding(.top, 20)
        .padding(.bottom, 14)
        .frame(width: 340)
        .background(ReceiptStyle.paper, in: TornPaper())
        .environment(\.colorScheme, .light)
    }
}

/// Shows the receipt and shares it as an image.
struct ReceiptShareSheet: View {
    let summary: ReceiptSummaryView
    @State private var image: UIImage?
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            ZStack {
                BackgroundView()
                ScrollView {
                    summary
                        .shadow(color: .black.opacity(0.45), radius: 22, y: 12)
                        .padding(.vertical, 24)
                        .frame(maxWidth: .infinity)
                }
            }
            .navigationTitle("Resumo")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Fechar") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    if let image {
                        ShareLink(item: Image(uiImage: image),
                                  preview: SharePreview("Resumo de gastos", image: Image(uiImage: image))) {
                            Label("Compartilhar", systemImage: "square.and.arrow.up")
                        }
                    } else {
                        ProgressView()
                    }
                }
            }
        }
        .task {
            // Rendered on a transparent background, so the torn edge stays torn.
            let renderer = ImageRenderer(content: summary.padding(12))
            renderer.scale = 3
            image = renderer.uiImage
        }
    }
}

#if DEBUG
#Preview {
    ReceiptSummaryView(
        categories: [TotalByCategory(category: "Moradia / Contas", value: 7900),
                     TotalByCategory(category: "Restaurante / Lanches", value: 840.5),
                     TotalByCategory(category: "Transporte / Auto", value: 312.9)],
        total: 9053.4, count: 58, range: "12 nov – 10 dez 2026")
    .padding()
    .background(Color.black)
}
#endif
