//
//  NoHistoryView.swift
//  extReader
//
//  Created by Renato Dias on 09/09/25.
//
import SwiftUI

/// Empty state, matching the "no files" card on the upload screen.
struct NoHistoryView: View {
    var body: some View {
        VStack(spacing: 10) {
            Image(systemName: "clock.fill")
                .font(.system(size: 30, weight: .regular))
                .foregroundStyle(ReportStyle.brand)
                .frame(width: 64, height: 64)
                .background(ReportStyle.brand.opacity(0.14), in: Circle())
                .accessibilityHidden(true)

            Text("Nenhum relatório ainda")
                .font(.headline)
                .foregroundStyle(.primary)

            Text("Envie uma fatura ou extrato na aba Enviar e o relatório aparecerá aqui.")
                .font(.footnote)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
        }
        .padding(.vertical, 28)
        .padding(.horizontal, 20)
        .frame(maxWidth: .infinity)
        .background(
            RoundedRectangle(cornerRadius: ReportStyle.cardRadius, style: .continuous)
                .fill(ReportStyle.cardBackground)
        )
        .overlay(
            RoundedRectangle(cornerRadius: ReportStyle.cardRadius, style: .continuous)
                .strokeBorder(Color.white.opacity(0.12), style: StrokeStyle(lineWidth: 1, dash: [6, 5]))
        )
        .accessibilityElement(children: .combine)
    }
}

#Preview {
    NoHistoryView()
        .padding()
        .preferredColorScheme(.dark)
}
