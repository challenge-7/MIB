//
//  LeitorPDFService.swift
//  MIB
//
//  Created by Gabriel Groppo on 25/11/26.
//

import Foundation
import PDFKit

enum ErroLeituraPDF: LocalizedError {
    case documentoInvalido
    case textoNaoEncontrado

    var errorDescription: String? {
        switch self {
        case .documentoInvalido:
            return "Não foi possível abrir o arquivo PDF."

        case .textoNaoEncontrado:
            return "O PDF não contém texto que possa ser extraído."
        }
    }
}

struct LeitorPDFService {

    // MARK: - Extração de texto

    func extrairTexto(de url: URL) throws -> String {

        let acessoAutorizado = url.startAccessingSecurityScopedResource()

        defer {
            if acessoAutorizado {
                url.stopAccessingSecurityScopedResource()
            }
        }

        guard let documento = PDFDocument(url: url) else {
            throw ErroLeituraPDF.documentoInvalido
        }

        let texto = selecionarPaginasRelevantes(
            documento: documento
        )

        guard !texto.trimmingCharacters(
            in: .whitespacesAndNewlines
        ).isEmpty else {
            throw ErroLeituraPDF.textoNaoEncontrado
        }

        return texto
    }
    
    func extrairTexto(de dadosPDF: Data) throws -> String {

        guard let documento = PDFDocument(data: dadosPDF) else {
            throw ErroLeituraPDF.documentoInvalido
        }

        let texto = selecionarPaginasRelevantes(
            documento: documento
        )

        guard !texto.trimmingCharacters(
            in: .whitespacesAndNewlines
        ).isEmpty else {
            throw ErroLeituraPDF.textoNaoEncontrado
        }

        return texto
    }

    // MARK: - Extração de fragmentos digitais

    func extrairFragmentosDigitais(
        de url: URL,
        indicePagina: Int
    ) throws -> [FragmentoTexto] {

        let acessoAutorizado = url.startAccessingSecurityScopedResource()

        defer {
            if acessoAutorizado {
                url.stopAccessingSecurityScopedResource()
            }
        }

        guard let documento = PDFDocument(url: url),
              let pagina = documento.page(at: indicePagina) else {
            throw ErroLeituraPDF.documentoInvalido
        }

        let area = pagina.bounds(for: .mediaBox)

        guard let selecao = pagina.selection(for: area) else {
            return []
        }

        return selecao.selectionsByLine().compactMap { linha in

            guard let texto = linha.string?
                .trimmingCharacters(in: .whitespacesAndNewlines),
                  !texto.isEmpty else {
                return nil
            }

            return FragmentoTexto(
                texto: texto,
                caixa: linha.bounds(for: pagina)
            )
        }
    }
    
    func extrairFragmentosDigitais(
        de dadosPDF: Data,
        indicePagina: Int
    ) throws -> [FragmentoTexto] {

        guard let documento = PDFDocument(data: dadosPDF),
              let pagina = documento.page(at: indicePagina) else {
            throw ErroLeituraPDF.documentoInvalido
        }

        let area = pagina.bounds(for: .mediaBox)

        guard let selecao = pagina.selection(for: area) else {
            return []
        }

        return selecao.selectionsByLine().compactMap { linha in

            guard let texto = linha.string?
                .trimmingCharacters(in: .whitespacesAndNewlines),
                  !texto.isEmpty else {
                return nil
            }

            return FragmentoTexto(
                texto: texto,
                caixa: linha.bounds(for: pagina)
            )
        }
    }

    // MARK: - Seleção de páginas relevantes

    private func selecionarPaginasRelevantes(
        documento: PDFDocument
    ) -> String {

        let indicadores = [
            "TRANSAÇÕES",
            "TRANSACOES",
            "LANÇAMENTOS",
            "LANCAMENTOS",
            "SUAS COMPRAS",
            "DESPESAS",
            "DETALHAMENTO DE COMPRAS"
        ]

        var paginasRelevantes: [String] = []

        for indice in 0..<documento.pageCount {

            guard let pagina = documento.page(at: indice),
                  let texto = pagina.string else {
                continue
            }

            let textoMaiusculo = texto.uppercased()

            let contemTransacoes = indicadores.contains {
                textoMaiusculo.contains($0)
            }

            if contemTransacoes {
                paginasRelevantes.append(texto)
            }
        }

        guard !paginasRelevantes.isEmpty else {
            return documento.string ?? ""
        }

        return paginasRelevantes.joined(separator: "\n")
    }
}
