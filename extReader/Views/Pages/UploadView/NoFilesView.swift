//
//  NoFilesView.swift
//  extReader
//
//  Created by Renato Dias on 17/06/25.
//

import SwiftUI

struct NoFilesView: View {
    var body: some View {
        VStack(spacing: 10) {
            Image(systemName: "doc.text.fill")
                .font(.system(size: 30, weight: .regular))
                .foregroundStyle(ReportStyle.brand)
                .frame(width: 64, height: 64)
                .background(ReportStyle.brand.opacity(0.14), in: Circle())

            Text("Nenhum arquivo selecionado")
                .font(.headline)
                .foregroundStyle(.primary)

            Text("Toque para selecionar a fatura ou o extrato em PDF")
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
        .contentShape(Rectangle())
    }
}

#Preview {
    NoFilesView()
        .padding()
        .preferredColorScheme(.dark)
}
