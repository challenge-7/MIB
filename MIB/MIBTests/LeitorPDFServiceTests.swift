//
//  LeitorPDFServiceTests.swift
//  MIB
//
//  Created by Lucas on 30/11/26.
//

import Foundation
import CoreGraphics
import CoreText
import PDFKit
import Testing
@testable import MIB

/// Testes unitários do `LeitorPDFService` e do `ErroLeituraPDF`.
///
/// Os PDFs usados nos testes são gerados em código por `criarPDF(paginas:)`,
/// em arquivos temporários. Cada teste apaga o arquivo que criou ao terminar.
///
/// Os testes cobrem:
///
/// - Mensagens de `ErroLeituraPDF`.
/// - Extração de texto com seleção de páginas relevantes (`extrairTexto`).
/// - Extração de fragmentos por linha em uma página (`extrairFragmentosDigitais`).
@Suite("LeitorPDFService")
struct LeitorPDFServiceTests {

    /// Instância do serviço sob teste.
    let sut = LeitorPDFService()

    // MARK: - Auxiliares

    /// Cria um PDF temporário com texto digital.
    ///
    /// - Parameter paginas: Uma lista de páginas, cada uma com suas linhas
    ///   de texto, de cima para baixo. Uma página sem linhas fica em branco.
    /// - Returns: A URL do arquivo criado. Quem chama deve apagá-lo.
    private func criarPDF(paginas: [[String]]) throws -> URL {
        let url = FileManager.default.temporaryDirectory
            .appendingPathComponent("\(UUID().uuidString).pdf")

        var caixa = CGRect(x: 0, y: 0, width: 612, height: 792)

        guard let contexto = CGContext(url as CFURL, mediaBox: &caixa, nil) else {
            throw CocoaError(.fileWriteUnknown)
        }

        let fonte = CTFontCreateWithName("Helvetica" as CFString, 14, nil)

        for linhas in paginas {
            contexto.beginPDFPage(nil)

            var y: CGFloat = 740

            for linha in linhas {
                let texto = NSAttributedString(
                    string: linha,
                    attributes: [.font: fonte]
                )

                contexto.textPosition = CGPoint(x: 50, y: y)
                CTLineDraw(CTLineCreateWithAttributedString(texto), contexto)

                y -= 20
            }

            contexto.endPDFPage()
        }

        contexto.closePDF()

        return url
    }

    /// URL de um arquivo que não existe.
    private var urlInexistente: URL {
        URL(fileURLWithPath: "/caminho/inexistente/\(UUID().uuidString).pdf")
    }

    // MARK: - ErroLeituraPDF

    /// O erro de documento inválido informa que o PDF não pôde ser aberto.
    @Test("ErroLeituraPDF: mensagem de documento inválido")
    func mensagemDocumentoInvalido() {
        #expect(ErroLeituraPDF.documentoInvalido.errorDescription == "Não foi possível abrir o arquivo PDF.")
    }

    /// O erro de texto não encontrado informa que o PDF não tem texto extraível.
    @Test("ErroLeituraPDF: mensagem de texto não encontrado")
    func mensagemTextoNaoEncontrado() {
        #expect(ErroLeituraPDF.textoNaoEncontrado.errorDescription == "O PDF não contém texto que possa ser extraído.")
    }

    // MARK: - extrairTexto

    /// Um arquivo que não existe não pode ser aberto como PDF.
    @Test("extrairTexto: arquivo inexistente lança documentoInvalido")
    func extrairTextoArquivoInexistente() {
        let url = urlInexistente

        #expect(throws: ErroLeituraPDF.documentoInvalido) {
            try sut.extrairTexto(de: url)
        }
    }

    /// Um PDF com páginas em branco não tem texto para extrair.
    @Test("extrairTexto: PDF sem texto lança textoNaoEncontrado")
    func extrairTextoPDFSemTexto() throws {
        let url = try criarPDF(paginas: [[]])
        defer { try? FileManager.default.removeItem(at: url) }

        #expect(throws: ErroLeituraPDF.textoNaoEncontrado) {
            try sut.extrairTexto(de: url)
        }
    }

    /// Quando há páginas com indicadores de transações, só elas são retornadas.
    @Test("extrairTexto: retorna somente as páginas relevantes")
    func extrairTextoSomentePaginasRelevantes() throws {
        let url = try criarPDF(paginas: [
            ["Capa da fatura"],
            ["LANCAMENTOS", "10/03 MERCADO 50,00"],
            ["Mensagem publicitaria"]
        ])
        defer { try? FileManager.default.removeItem(at: url) }

        let texto = try sut.extrairTexto(de: url)

        #expect(texto.contains("10/03 MERCADO 50,00"))
        #expect(!texto.contains("Capa da fatura"))
        #expect(!texto.contains("Mensagem publicitaria"))
    }

    /// Cada indicador marca a página como relevante, em qualquer caixa
    /// (maiúsculas ou minúsculas).
    ///
    /// - Parameter indicador: Texto que aparece na página relevante.
    @Test(
        "extrairTexto: reconhece cada indicador de página relevante",
        arguments: [
            "Transações",
            "Transacoes",
            "Lançamentos",
            "Lancamentos",
            "Suas compras",
            "Despesas",
            "Detalhamento de compras"
        ]
    )
    func extrairTextoReconheceIndicadores(indicador: String) throws {
        let url = try criarPDF(paginas: [
            ["Capa"],
            [indicador, "linha relevante"]
        ])
        defer { try? FileManager.default.removeItem(at: url) }

        let texto = try sut.extrairTexto(de: url)

        #expect(texto.contains("linha relevante"))
        #expect(!texto.contains("Capa"))
    }

    /// Várias páginas relevantes são todas incluídas no resultado.
    @Test("extrairTexto: junta várias páginas relevantes")
    func extrairTextoVariasPaginasRelevantes() throws {
        let url = try criarPDF(paginas: [
            ["LANCAMENTOS", "linha aaa"],
            ["Capa"],
            ["DESPESAS", "linha bbb"]
        ])
        defer { try? FileManager.default.removeItem(at: url) }

        let texto = try sut.extrairTexto(de: url)

        #expect(texto.contains("linha aaa"))
        #expect(texto.contains("linha bbb"))
        #expect(!texto.contains("Capa"))
    }

    /// Sem nenhum indicador, o texto do documento inteiro é retornado.
    @Test("extrairTexto: sem indicadores retorna o documento inteiro")
    func extrairTextoSemIndicadores() throws {
        let url = try criarPDF(paginas: [
            ["pagina um"],
            ["pagina dois"]
        ])
        defer { try? FileManager.default.removeItem(at: url) }

        let texto = try sut.extrairTexto(de: url)

        #expect(texto.contains("pagina um"))
        #expect(texto.contains("pagina dois"))
    }

    // MARK: - extrairFragmentosDigitais

    /// Um arquivo que não existe não pode ser aberto como PDF.
    @Test("extrairFragmentosDigitais: arquivo inexistente lança documentoInvalido")
    func fragmentosArquivoInexistente() {
        let url = urlInexistente

        #expect(throws: ErroLeituraPDF.documentoInvalido) {
            try sut.extrairFragmentosDigitais(de: url, indicePagina: 0)
        }
    }

    /// Um índice de página que não existe no documento é tratado como inválido.
    @Test("extrairFragmentosDigitais: página inexistente lança documentoInvalido")
    func fragmentosPaginaInexistente() throws {
        let url = try criarPDF(paginas: [["10/03 MERCADO 50,00"]])
        defer { try? FileManager.default.removeItem(at: url) }

        #expect(throws: ErroLeituraPDF.documentoInvalido) {
            try sut.extrairFragmentosDigitais(de: url, indicePagina: 5)
        }
    }

    /// Cada linha da página vira um fragmento, de cima para baixo.
    @Test("extrairFragmentosDigitais: retorna um fragmento por linha")
    func fragmentosUmPorLinha() throws {
        let url = try criarPDF(paginas: [[
            "10/03 MERCADO 50,00",
            "11/03 FARMACIA 30,00"
        ]])
        defer { try? FileManager.default.removeItem(at: url) }

        let fragmentos = try sut.extrairFragmentosDigitais(de: url, indicePagina: 0)

        #expect(fragmentos.map(\.texto) == [
            "10/03 MERCADO 50,00",
            "11/03 FARMACIA 30,00"
        ])
    }

    /// Cada fragmento traz a posição da linha na página (`caixa` não vazia).
    @Test("extrairFragmentosDigitais: fragmento traz a caixa da linha")
    func fragmentosTrazCaixa() throws {
        let url = try criarPDF(paginas: [["10/03 MERCADO 50,00"]])
        defer { try? FileManager.default.removeItem(at: url) }

        let fragmentos = try sut.extrairFragmentosDigitais(de: url, indicePagina: 0)

        #expect(fragmentos.count == 1)
        #expect(fragmentos.first?.caixa.isEmpty == false)
    }

    /// O índice escolhe a página: só as linhas dela são retornadas.
    @Test("extrairFragmentosDigitais: usa somente a página pedida")
    func fragmentosPaginaEscolhida() throws {
        let url = try criarPDF(paginas: [
            ["linha da pagina um"],
            ["linha da pagina dois"]
        ])
        defer { try? FileManager.default.removeItem(at: url) }

        let fragmentos = try sut.extrairFragmentosDigitais(de: url, indicePagina: 1)

        #expect(fragmentos.map(\.texto) == ["linha da pagina dois"])
    }

    /// Uma página em branco não gera fragmentos.
    @Test("extrairFragmentosDigitais: página sem texto retorna lista vazia")
    func fragmentosPaginaSemTexto() throws {
        let url = try criarPDF(paginas: [[]])
        defer { try? FileManager.default.removeItem(at: url) }

        let fragmentos = try sut.extrairFragmentosDigitais(de: url, indicePagina: 0)

        #expect(fragmentos.isEmpty)
    }
}
