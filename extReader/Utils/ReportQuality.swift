//
//  ReportQuality.swift
//  extReader
//
//  How far a report's extraction can be trusted, from GET /v2/extract/summary/{id}/quality.
//  HIGH means every document's own total (fatura) or balance (extrato) matched the rows to the cent.
//

import Foundation

struct ReportQuality: Decodable, Equatable {
    let reportId: String
    /// Weakest document's level: HIGH, MEDIUM, LOW, or UNKNOWN for reports read before the new parser.
    let confidence: String
    let documents: [Document]
    let reviewExpenseIds: [Int64]

    struct Document: Decodable, Equatable, Identifiable {
        var id: String { "\(bank)-\(documentType)-\(extractedTotal)-\(transactionCount)" }
        let bank: String
        let documentType: String
        let confidence: String
        let confidenceScore: Int
        let reconciliationStatus: String
        let statedTotal: Double?
        let extractedTotal: Double
        let transactionCount: Int
        let reviewCount: Int
        let warnings: [String]

        var isFatura: Bool { documentType == "FATURA" }
        var isExtrato: Bool { documentType == "EXTRATO" }
        var matched: Bool { reconciliationStatus == "MATCH" }
        var mismatched: Bool { reconciliationStatus == "MISMATCH" }

        var bankName: String? {
            switch bank {
            case "NUBANK": return "Nubank"
            case "ITAU": return "Itaú"
            case "BRADESCO": return "Bradesco"
            case "BANCO_DO_BRASIL": return "Banco do Brasil"
            case "CAIXA": return "Caixa"
            case "SANTANDER": return "Santander"
            case "INTER": return "Inter"
            case "C6": return "C6 Bank"
            default: return nil
            }
        }

        var typeName: String {
            switch documentType {
            case "FATURA": return "Fatura do cartão"
            case "EXTRATO": return "Extrato da conta"
            default: return "Documento"
            }
        }

        /// "Santander · Fatura do cartão", or just the type when the bank is unknown.
        var title: String {
            [bankName, typeName].compactMap { $0 }.joined(separator: " · ")
        }

        /// Plain-language notes for the warnings worth telling the user about.
        var notes: [(icon: String, text: String)] {
            warnings.compactMap { code -> (icon: String, text: String)? in
                switch code {
                case "CREDITS_IGNORED":
                    return ("arrow.down.left.circle", "Entradas como salário e PIX recebido não contam como gasto.")
                case "INVESTMENT_MOVES_IGNORED":
                    return ("chart.line.uptrend.xyaxis", "Aplicações e resgates de investimento ficaram de fora.")
                case "FUTURE_INSTALLMENTS_SKIPPED", "FUTURE_ENTRIES_SKIPPED":
                    return ("calendar.badge.clock", "Parcelas e lançamentos futuros entram só quando forem cobrados.")
                case "FOREIGN_WITHOUT_BRL_VALUE":
                    return ("dollarsign.circle", "Alguma compra em moeda estrangeira veio sem o valor em reais.")
                case "TOTAL_NOT_FOUND":
                    return ("doc.text.magnifyingglass", "Não encontramos o total da fatura para conferir.")
                case "BALANCE_NOT_FOUND", "BALANCE_PARTIALLY_CHECKED":
                    return ("doc.text.magnifyingglass", "Só deu para conferir parte do extrato pelo saldo.")
                case "YEAR_NOT_FOUND":
                    return ("calendar", "O ano das compras foi deduzido pela data do documento.")
                default:
                    return nil
                }
            }
        }
    }

    var isKnown: Bool { !documents.isEmpty && confidence != "UNKNOWN" }
    var isVerified: Bool { isKnown && confidence == "HIGH" && documents.allSatisfy(\.matched) }
    var hasMismatch: Bool { documents.contains(where: \.mismatched) }

    /// One line for the trust badge on the report.
    var headline: String {
        if isVerified {
            if documents.allSatisfy(\.isFatura) { return "Bateu com a fatura ao centavo" }
            if documents.allSatisfy(\.isExtrato) { return "Bateu com o saldo ao centavo" }
            return "Bateu com os documentos ao centavo"
        }
        if hasMismatch { return documents.count == 1 && documents[0].isExtrato ? "O saldo não bateu, vale conferir" : "O total não bateu, vale conferir" }
        return "Leitura conferida em parte"
    }

    var symbol: String {
        if isVerified { return "checkmark.seal.fill" }
        if hasMismatch { return "exclamationmark.circle.fill" }
        return "checkmark.circle"
    }

    /// Bank names found in the report, e.g. "Santander" or "Nubank + Itaú".
    var banksLabel: String? {
        var seen: [String] = []
        for name in documents.compactMap(\.bankName) where !seen.contains(name) { seen.append(name) }
        return seen.isEmpty ? nil : seen.joined(separator: " + ")
    }
}

/// Rows the user confirmed as correct ("Está certo"), kept on this device per report.
enum ReviewAcknowledgements {
    private static func key(_ reportId: String) -> String { "somai.reviewed.\(reportId)" }

    static func load(_ reportId: String) -> Set<Int64> {
        let raw = UserDefaults.standard.array(forKey: key(reportId)) as? [NSNumber] ?? []
        return Set(raw.map(\.int64Value))
    }

    static func save(_ ids: Set<Int64>, for reportId: String) {
        UserDefaults.standard.set(ids.map { NSNumber(value: $0) }, forKey: key(reportId))
    }
}
