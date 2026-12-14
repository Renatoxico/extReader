//
//  HistoryHeaderView.swift
//  extReader
//
//  Created by Renato Dias on 26/11/25.
//

import SwiftUI

/// Title block for the history tab, in the same type scale as the upload screen.
struct HistoryHeaderView: View {
    var reportCount: Int = 0

    private var subtitle: String {
        switch reportCount {
        case 0: return "Seus relatórios analisados ficam salvos aqui."
        case 1: return "1 relatório · toque para abrir"
        default: return "\(reportCount) relatórios · toque para abrir"
        }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text("Histórico")
                .font(.title2.weight(.bold))
                .foregroundStyle(.primary)
            Text(subtitle)
                .font(.subheadline)
                .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(.isHeader)
    }
}

#Preview {
    HistoryHeaderView(reportCount: 3)
        .padding()
        .preferredColorScheme(.dark)
}
