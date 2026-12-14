//
//  NoFilesView.swift
//  extReader
//
//  Created by Renato Dias on 17/06/25.
//

import SwiftUI

/// Empty drop card: a glossy document tile, what to do, and the limits as small chips.
struct NoFilesView: View {
    var body: some View {
        VStack(spacing: 14) {
            GlossyTile(symbol: "doc.fill.badge.plus", color: Color(red: 0.42, green: 0.45, blue: 0.52), size: 60)
                .padding(.top, 4)

            VStack(spacing: 4) {
                Text("Nenhum arquivo selecionado")
                    .font(.headline)
                    .foregroundStyle(.primary)
                Text("Toque para selecionar a fatura ou o extrato em PDF")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
            }

            HStack(spacing: 6) {
                LimitChip(text: "PDF")
                LimitChip(text: "Até 6 arquivos")
                LimitChip(text: "1 MB cada")
            }
        }
        .padding(.vertical, 26)
        .padding(.horizontal, 20)
        .frame(maxWidth: .infinity)
        .background(SomaiSurface())
        .overlay(
            // Dashed inner outline marks this as the place to add files.
            RoundedRectangle(cornerRadius: ReportStyle.cardRadius - 6, style: .continuous)
                .strokeBorder(Color.white.opacity(0.14), style: StrokeStyle(lineWidth: 1, dash: [6, 5]))
                .padding(6)
        )
        .contentShape(Rectangle())
    }
}

private struct LimitChip: View {
    let text: String
    var body: some View {
        Text(text)
            .font(.caption2.weight(.semibold))
            .foregroundStyle(.secondary)
            .padding(.horizontal, 9)
            .padding(.vertical, 4)
            .background(Color.white.opacity(0.07), in: Capsule())
    }
}

#Preview {
    NoFilesView()
        .padding()
        .preferredColorScheme(.dark)
}
