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
        .background(SomaiSurface())
        .overlay(
            // Dashed inner outline marks this as the place to drop files.
            RoundedRectangle(cornerRadius: ReportStyle.cardRadius - 6, style: .continuous)
                .strokeBorder(ReportStyle.brand.opacity(0.22), style: StrokeStyle(lineWidth: 1, dash: [6, 5]))
                .padding(6)
        )
        .contentShape(Rectangle())
    }
}

#Preview {
    NoFilesView()
        .padding()
        .preferredColorScheme(.dark)
}
