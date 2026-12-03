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

/// Suíte de testes responsável por verificar o processamento integrado de faturas PDF.
///
/// A `ProcessadorFaturaServiceTests` valida o comportamento do
/// `ProcessadorFaturaService`, verificando se os diferentes componentes
/// do MIB trabalham corretamente durante a leitura e interpretação
/// das informações financeiras de um documento.
///
/// Os testes contemplam:
///
/// - Validação de documentos PDF inválidos.
/// - Identificação de compras e cálculo do total da fatura.
/// - Classificação de diferentes tipos de movimentações.
/// - Separação de lançamentos atuais e parcelas futuras.
/// - Identificação e inclusão do IOF internacional.
/// - Tratamento de faturas sem total declarado.
/// - Processamento de documentos com múltiplas páginas.
///
/// A suíte utiliza o framework `Testing` e cria documentos PDF temporários
/// com `CoreGraphics` e `CoreText`, permitindo testar o processamento
/// com arquivos que possuem conteúdo textual digital.
///
/// Os documentos de teste são criados localmente e removidos
/// após a conclusão do processamento.
@Suite("ProcessadorFaturaService")
struct ProcessadorFaturaServiceTests {

    /// Instância do serviço que será utilizada nos cenários de teste.
    ///
    /// O objeto é reutilizado pelos métodos da suíte para executar
    /// o processamento dos documentos PDF.
    private let sut = ProcessadorFaturaService()

    /// Converte valores monetários para Decimal.
    ///
    /// A conversão utiliza a configuração regional `en_US_POSIX`
    /// para interpretar os valores decimais utilizados nos cenários de teste.
    ///
    /// Caso a conversão não seja possível, utiliza `.zero` como
    /// valor alternativo.
    ///
    /// - Parameter valor: Representação textual do valor monetário.
    ///
    /// - Returns: Valor convertido para `Decimal` ou `.zero`
    ///   quando a conversão não puder ser realizada.
    private func decimal(_ valor: String) -> Decimal {

        Decimal(
            string: valor,
            locale: Locale(identifier: "en_US_POSIX")
        ) ?? .zero
    }

    /// Cria um documento PDF temporário com conteúdo textual digital.
    ///
    /// O método utiliza `CoreGraphics` para gerar o documento PDF
    /// e `CoreText` para desenhar os textos nas páginas.
    ///
    /// Cada elemento da lista representa uma página do documento,
    /// enquanto cada string interna representa uma linha de texto
    /// que será desenhada nessa página.
    ///
    /// O documento é criado na pasta temporária do sistema,
    /// utilizando um identificador UUID para gerar um nome de arquivo único.
    ///
    /// - Parameter paginas: Lista de páginas contendo as linhas textuais
    ///   que serão inseridas no documento PDF.
    ///
    /// - Returns: URL do arquivo PDF temporário criado.
    ///
    /// - Throws: Um erro caso não seja possível criar o contexto gráfico
    ///   utilizado para gerar o documento.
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

    /// Cria um PDF temporário, realiza sua leitura e executa o processamento da fatura.
    ///
    /// O método combina as operações de criação do documento,
    /// leitura dos dados binários e execução do `ProcessadorFaturaService`.
    ///
    /// Após a criação do arquivo, utiliza `defer` para solicitar
    /// sua remoção ao término do escopo, inclusive quando ocorre
    /// algum erro durante o processamento.
    ///
    /// - Parameter paginas: Lista de páginas e respectivas linhas textuais
    ///   utilizadas para construir o documento PDF.
    ///
    /// - Returns: Objeto `ResultadoProcessamentoFatura` contendo
    ///   os resultados obtidos pelo processamento do documento.
    ///
    /// - Throws: Erros que possam ocorrer durante a criação do PDF,
    ///   leitura dos dados ou processamento da fatura.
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

    /// Fornece uma URL correspondente a um caminho de arquivo inexistente.
    ///
    /// O caminho contém um identificador UUID para gerar uma referência
    /// única a um arquivo que não existe no local especificado.
    ///
    /// - Returns: URL de um caminho inexistente com extensão PDF.
    private var urlInexistente: URL {

        URL(
            fileURLWithPath:
                "/caminho/inexistente/\(UUID().uuidString).pdf"
        )
    }

    // MARK: - Validação do PDF

    /// Verifica se o processador rejeita dados que não representam um PDF válido.
    ///
    /// O teste fornece uma sequência de dados textuais que não corresponde
    /// à estrutura de um documento PDF.
    ///
    /// Verifica se o método `processar` lança o erro
    /// `ErroLeituraPDF.documentoInvalido` ao tentar abrir os dados recebidos.
    @Test("Lança erro quando os dados não são um PDF válido")
    func processarDadosInvalidos() {

        #expect(
            throws: ErroLeituraPDF.documentoInvalido
        ) {
            try sut.processar(dadosPDF: Data("não é um PDF".utf8))
        }
    }

    // MARK: - Identificação de lançamentos

    /// Verifica a identificação de compras e o cálculo do total da fatura.
    ///
    /// O teste cria um documento PDF contendo duas movimentações:
    ///
    /// - Uma compra de supermercado no valor de `100,00`.
    /// - Uma compra de farmácia no valor de `20,00`.
    ///
    /// Também apresenta o total declarado da fatura no documento.
    ///
    /// Verifica se:
    ///
    /// - Os dois lançamentos são identificados.
    /// - As descrições são extraídas corretamente.
    /// - Os valores financeiros são reconhecidos corretamente.
    /// - O total declarado é identificado.
    /// - O total calculado corresponde ao total declarado.
    /// - A fatura é considerada conciliada.
    ///
    /// O resultado esperado para o total calculado é `120.00`.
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

    /// Verifica se as movimentações identificadas recebem suas classificações corretas.
    ///
    /// O teste cria um documento PDF contendo três tipos diferentes
    /// de movimentação:
    ///
    /// - Compra de supermercado.
    /// - Estorno de compra.
    /// - Encargo relacionado aos juros do rotativo.
    ///
    /// Verifica se o `ClassificadorMovimentacoes` identifica corretamente
    /// os tipos `.compra`, `.estorno` e `.encargo`.
    ///
    /// Também verifica se o total calculado corresponde a `85.00`
    /// e se a fatura é considerada conciliada.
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

    /// Verifica se as parcelas futuras são separadas dos lançamentos atuais.
    ///
    /// O teste cria um documento PDF contendo uma compra atual,
    /// uma seção de próximas faturas e uma movimentação posterior
    /// ao encerramento dessa seção.
    ///
    /// Verifica se:
    ///
    /// - Os lançamentos anteriores à seção de parcelas futuras
    ///   são identificados como atuais.
    /// - As movimentações da seção de próximas faturas
    ///   são armazenadas separadamente.
    /// - A seção é encerrada ao encontrar `LIMITES DE CRÉDITO`.
    /// - Os lançamentos atuais posteriores são novamente identificados.
    /// - O cálculo financeiro considera somente os lançamentos atuais.
    ///
    /// O total calculado esperado é `150.00`.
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

    /// Verifica se o IOF internacional é identificado e incluído
    /// nas movimentações do resultado do processamento.
    ///
    /// O teste cria um documento PDF contendo uma compra
    /// e uma linha identificando o repasse de IOF internacional.
    ///
    /// Verifica se:
    ///
    /// - O valor do IOF internacional é identificado.
    /// - O IOF não é incorporado indevidamente aos candidatos atuais.
    /// - O encargo é adicionado separadamente às movimentações.
    /// - A descrição do encargo gerado corresponde a `IOF internacional`.
    /// - O tipo da movimentação adicional é `.encargo`.
    /// - O IOF é considerado no cálculo do total da fatura.
    /// - A conciliação financeira é aprovada.
    ///
    /// O total calculado esperado é `102.00`.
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

    /// Verifica o resultado do processamento quando o total declarado
    /// não está presente ou não pode ser identificado no documento.
    ///
    /// O teste cria um PDF contendo duas compras, sem apresentar
    /// uma descrição reconhecível para o total declarado.
    ///
    /// Verifica se:
    ///
    /// - O total declarado permanece igual a `nil`.
    /// - O total calculado considera os lançamentos atuais.
    /// - A conciliação é considerada falsa quando não existe
    ///   um total declarado disponível para comparação.
    ///
    /// O total calculado esperado é `150.00`.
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

    /// Verifica se o processador reúne corretamente as informações
    /// financeiras distribuídas em diferentes páginas do documento.
    ///
    /// O teste cria um PDF com duas páginas:
    ///
    /// - A primeira página apresenta uma compra de supermercado.
    /// - A segunda página apresenta uma compra de farmácia
    ///   e o total declarado da fatura.
    ///
    /// Verifica se:
    ///
    /// - Os lançamentos das duas páginas são identificados.
    /// - Os índices das páginas de origem são preservados.
    /// - O total declarado é localizado considerando todas as páginas.
    /// - O total calculado corresponde à soma dos lançamentos.
    /// - A conciliação financeira é aprovada.
    ///
    /// O total calculado esperado é `80.00`.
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
