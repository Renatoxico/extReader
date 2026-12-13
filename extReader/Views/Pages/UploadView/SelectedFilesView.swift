//
//  FileView.swift
//  extReader
//
//  Created by Renato Dias on 25/06/25.
//

import SwiftUI

struct SelectedFilesView: View {
    @Binding var selectedFiles: [URL]

    var body: some View {
        if !selectedFiles.isEmpty {
            VStack(alignment: .leading, spacing: 8) {
                Text(selectedFiles.count == 1 ? "1 arquivo selecionado" : "\(selectedFiles.count) arquivos selecionados")
                    .font(.footnote.weight(.semibold))
                    .foregroundStyle(.secondary)
                    .padding(.horizontal, 4)

                VStack(spacing: 0) {
                    ForEach(Array(selectedFiles.enumerated()), id: \.element) { index, fileURL in
                        HStack(spacing: 12) {
                            Image(systemName: "doc.richtext.fill")
                                .font(.system(size: 16, weight: .semibold))
                                .foregroundStyle(.red)
                                .frame(width: ReportStyle.iconSize, height: ReportStyle.iconSize)
                                .background(Color.red.opacity(0.14), in: RoundedRectangle(cornerRadius: 9, style: .continuous))

                            VStack(alignment: .leading, spacing: 2) {
                                Text(fileURL.lastPathComponent)
                                    .font(.body.weight(.medium))
                                    .lineLimit(1)
                                    .truncationMode(.middle)
                                if let size = Self.fileSize(fileURL) {
                                    Text(size)
                                        .font(.footnote)
                                        .foregroundStyle(.secondary)
                                }
                            }

                            Spacer(minLength: 8)

                            Button {
                                withAnimation(.snappy) {
                                    selectedFiles.removeAll { $0 == fileURL }
                                }
                            } label: {
                                Image(systemName: "xmark")
                                    .font(.footnote.weight(.bold))
                                    .foregroundStyle(.secondary)
                                    .frame(width: 28, height: 28)
                                    .background(ReportStyle.chipBackground, in: Circle())
                            }
                            .buttonStyle(.plain)
                            .accessibilityLabel("Remover \(fileURL.lastPathComponent)")
                        }
                        .padding(.horizontal, 14)
                        .padding(.vertical, 10)

                        if index < selectedFiles.count - 1 {
                            Divider().padding(.leading, 14 + ReportStyle.iconSize + 12)
                        }
                    }
                }
                .reportCard()
            }
        }
    }

    private static func fileSize(_ url: URL) -> String? {
        guard let bytes = try? url.resourceValues(forKeys: [.fileSizeKey]).fileSize else { return nil }
        return ByteCountFormatter.string(fromByteCount: Int64(bytes), countStyle: .file)
    }
}
