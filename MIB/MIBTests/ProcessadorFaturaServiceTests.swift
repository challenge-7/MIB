//
//  ProcessadorFaturaServiceTests.swift
//  MIB
//
//  Created by Lucas on 30/11/26.
//

import Foundation
import CoreFoundation
import CoreGraphics
import CoreText
import Testing
@testable import MIB

@Suite("ProcessadorFaturaService")
struct ProcessadorFaturaServiceTests {

    private let sut = ProcessadorFaturaService()

    /// Converte valores monetários para Decimal.
    private func decimal(_ valor: String) -> Decimal {
        Decimal(
            string: valor,
            locale: Locale(identifier: "en_US_POSIX")
        ) ?? .zero
    }

    /// Cria um PDF temporário com texto digital utilizando CoreGraphics e CoreText.
    ///
    /// Cada elemento representa uma página e cada String representa
    /// uma linha de texto dentro dessa página.
    private func criarPDF(paginas: [[String]]) throws -> URL {

        let url = FileManager.default.temporaryDirectory
            .appendingPathComponent("\(UUID().uuidString).pdf")

        var caixa = CGRect(
            x: 0,
            y: 0,
            width: 612,
            height: 792
        )

        guard let contexto = CGContext(
            url as CFURL,
            mediaBox: &caixa,
            nil
        ) else {
            throw CocoaError(.fileWriteUnknown)
        }

        let fonte = CTFontCreateWithName(
            "Helvetica" as CFString,
            14,
            nil
        )

        let atributos: [NSAttributedString.Key: Any] = [
            NSAttributedString.Key(kCTFontAttributeName as String): fonte
        ]

        for linhas in paginas {

            contexto.beginPDFPage(nil)

            var y: CGFloat = 740

            for linha in linhas {

                let texto = NSAttributedString(
                    string: linha,
                    attributes: atributos
                )

                contexto.textPosition = CGPoint(
                    x: 50,
                    y: y
                )

                CTLineDraw(
                    CTLineCreateWithAttributedString(texto),
                    contexto
                )

                y -= 20
            }

            contexto.endPDFPage()
        }

        contexto.closePDF()

        return url
    }

    /// Cria e processa um PDF, removendo o arquivo temporário
    /// depois da conclusão do processamento.
    private func processarPDF(
        paginas: [[String]]
    ) throws -> ResultadoProcessamentoFatura {

        let url = try criarPDF(paginas: paginas)

        defer {
            try? FileManager.default.removeItem(at: url)
        }

        let dados = try Data(contentsOf: url)
        return try sut.processar(dadosPDF: dados)
    }

    /// URL de um arquivo que não existe.
    private var urlInexistente: URL {
        URL(
            fileURLWithPath:
                "/caminho/inexistente/\(UUID().uuidString).pdf"
        )
    }

    // MARK: - Validação do PDF

    @Test("Lança erro quando os dados não são um PDF válido")
    func processarDadosInvalidos() {

        #expect(
            throws: ErroLeituraPDF.documentoInvalido
        ) {
            try sut.processar(dadosPDF: Data("não é um PDF".utf8))
        }
    }
    
    // MARK: - Identificação de lançamentos

    @Test("Identifica compras e calcula o total da fatura")
    func processarComprasECalcularTotal() throws {

        let resultado = try processarPDF(paginas: [[
            "01/11 SUPERMERCADO 100,00",
            "02/11 FARMACIA 20,00",
            "TOTAL DOS LANÇAMENTOS ATUAIS R$ 120,00"
        ]])

        #expect(resultado.candidatosAtuais.count == 2)

        #expect(
            resultado.candidatosAtuais.map(\.descricao) == [
                "SUPERMERCADO",
                "FARMACIA"
            ]
        )

        #expect(
            resultado.candidatosAtuais.map(\.valor) == [
                decimal("100.00"),
                decimal("20.00")
            ]
        )

        #expect(resultado.totalDeclarado == decimal("120.00"))
        #expect(resultado.totalCalculado == decimal("120.00"))
        #expect(resultado.conciliada)
    }

    // MARK: - Classificação das movimentações

    @Test("Classifica movimentações identificadas")
    func processarClassificaMovimentacoes() throws {

        let resultado = try processarPDF(paginas: [[
            "01/11 SUPERMERCADO 100,00",
            "02/11 ESTORNO DE COMPRA 20,00",
            "03/11 JUROS DO ROTATIVO 5,00",
            "TOTAL DOS LANÇAMENTOS ATUAIS R$ 85,00"
        ]])

        #expect(resultado.movimentacoes.count == 3)

        #expect(
            resultado.movimentacoes.map(\.tipo) == [
                .compra,
                .estorno,
                .encargo
            ]
        )

        #expect(resultado.totalCalculado == decimal("85.00"))
        #expect(resultado.conciliada)
    }

    // MARK: - Parcelas futuras

    @Test("Separa parcelas futuras dos lançamentos atuais")
    func processarParcelasFuturas() throws {

        let resultado = try processarPDF(paginas: [[
            "01/11 COMPRA ATUAL 100,00",
            "COMPRAS PARCELADAS - PRÓXIMAS FATURAS",
            "02/12 COMPRA FUTURA 200,00",
            "LIMITES DE CRÉDITO",
            "03/11 OUTRA COMPRA ATUAL 50,00",
            "TOTAL DOS LANÇAMENTOS ATUAIS R$ 150,00"
        ]])

        #expect(resultado.candidatosAtuais.count == 2)

        #expect(
            resultado.candidatosAtuais.map(\.descricao) == [
                "COMPRA ATUAL",
                "OUTRA COMPRA ATUAL"
            ]
        )

        #expect(resultado.parcelasFuturas.count == 1)

        #expect(
            resultado.parcelasFuturas.first?.descricao
                == "COMPRA FUTURA"
        )

        #expect(resultado.totalCalculado == decimal("150.00"))
        #expect(resultado.conciliada)
    }

    // MARK: - IOF internacional

    @Test("Identifica e adiciona IOF internacional às movimentações")
    func processarIOFInternacional() throws {

        let resultado = try processarPDF(paginas: [[
            "01/11 SUPERMERCADO 100,00",
            "REPASSE DE IOF INTERNACIONAL 2,00",
            "TOTAL DOS LANÇAMENTOS ATUAIS R$ 102,00"
        ]])

        #expect(resultado.iofInternacional == decimal("2.00"))

        #expect(resultado.candidatosAtuais.count == 1)

        #expect(resultado.movimentacoes.count == 2)

        #expect(
            resultado.movimentacoes.last?.candidato.descricao
                == "IOF internacional"
        )

        #expect(
            resultado.movimentacoes.last?.tipo == .encargo
        )

        #expect(resultado.totalCalculado == decimal("102.00"))
        #expect(resultado.conciliada)
    }

    // MARK: - Total declarado

    @Test("Retorna não conciliada quando não existe total declarado")
    func processarSemTotalDeclarado() throws {

        let resultado = try processarPDF(paginas: [[
            "01/11 SUPERMERCADO 100,00",
            "02/11 FARMACIA 50,00"
        ]])

        #expect(resultado.totalDeclarado == nil)
        #expect(resultado.totalCalculado == decimal("150.00"))
        #expect(!resultado.conciliada)
    }

    // MARK: - Processamento de várias páginas

    @Test("Reúne lançamentos e total declarado de páginas diferentes")
    func processarMultiplasPaginas() throws {

        let resultado = try processarPDF(paginas: [
            [
                "01/11 SUPERMERCADO 50,00"
            ],
            [
                "02/11 FARMACIA 30,00",
                "TOTAL DOS LANÇAMENTOS ATUAIS R$ 80,00"
            ]
        ])

        #expect(resultado.candidatosAtuais.count == 2)

        #expect(
            resultado.candidatosAtuais.map(\.pagina) == [0, 1]
        )

        #expect(resultado.totalDeclarado == decimal("80.00"))
        #expect(resultado.totalCalculado == decimal("80.00"))
        #expect(resultado.conciliada)
    }
}
