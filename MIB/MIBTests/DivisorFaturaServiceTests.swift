//
//  DivisorFaturaServiceTests.swift
//  MIB
//
//  Created by Lucas on 30/11/26.
//

import Testing
@testable import MIB

/// Testes unitários do `DivisorFaturaService`.
///
/// O serviço prepara o texto extraído de uma fatura para ser enviado à IA.
/// Os testes cobrem quatro comportamentos:
///
/// - Divisão do texto em blocos por limite de caracteres (`dividirTexto`).
/// - Agrupamento de linhas por transação (`agruparLinhasPorTransacao`).
/// - Extração do valor do IOF internacional (`extrairIOFInternacional`).
/// - Montagem de lotes a partir dos grupos (`criarLotes`).
///
/// Os testes descrevem o comportamento atual do serviço. Por exemplo,
/// uma linha maior que o limite não é quebrada, ela fica sozinha em um bloco.
@Suite("DivisorFaturaService")
struct DivisorFaturaServiceTests {

    /// Instância do serviço sob teste. O Swift Testing cria uma nova
    /// instância da suíte para cada teste, então não há estado compartilhado.
    let sut = DivisorFaturaService()

    // MARK: - dividirTexto

    /// Um texto vazio não deve gerar nenhum bloco.
    @Test("dividirTexto: texto vazio retorna lista vazia")
    func dividirTextoVazio() {
        #expect(sut.dividirTexto("").isEmpty)
    }

    /// Um limite menor ou igual a zero é inválido e deve retornar lista vazia.
    ///
    /// - Parameter limite: Limite de caracteres inválido.
    @Test("dividirTexto: limite zero ou negativo retorna lista vazia", arguments: [0, -1, -100])
    func dividirTextoLimiteInvalido(limite: Int) {
        #expect(sut.dividirTexto("texto", limiteCaracteres: limite).isEmpty)
    }

    /// Texto que cabe no limite padrão (1800) fica em um único bloco.
    @Test("dividirTexto: texto curto fica em um único bloco")
    func dividirTextoCurto() {
        let blocos = sut.dividirTexto("linha 1\nlinha 2")

        #expect(blocos == ["linha 1\nlinha 2"])
    }

    /// Um novo bloco só é aberto quando a próxima linha ultrapassa o limite.
    ///
    /// Com limite 9, `"aaaa\nbbbb"` tem exatamente 9 caracteres e ainda cabe.
    /// A linha `"cccc"` ultrapassa o limite e abre o segundo bloco.
    @Test("dividirTexto: abre novo bloco ao ultrapassar o limite")
    func dividirTextoUltrapassaLimite() {
        let blocos = sut.dividirTexto("aaaa\nbbbb\ncccc", limiteCaracteres: 9)

        #expect(blocos == ["aaaa\nbbbb", "cccc"])
    }

    /// Uma linha maior que o limite não é quebrada. Ela ocupa um bloco sozinha.
    @Test("dividirTexto: linha maior que o limite não é quebrada")
    func dividirTextoLinhaMaiorQueLimite() {
        let blocos = sut.dividirTexto("abcdefghij\nxyz", limiteCaracteres: 5)

        #expect(blocos == ["abcdefghij", "xyz"])
    }

    /// Texto com apenas espaços e quebras de linha não gera blocos.
    @Test("dividirTexto: texto só com espaços e quebras retorna lista vazia")
    func dividirTextoSoEspacos() {
        #expect(sut.dividirTexto("   \n  \n").isEmpty)
    }

    /// Sem informar o limite, o padrão de 1800 caracteres é usado.
    @Test("dividirTexto: usa o limite padrão de 1800 caracteres")
    func dividirTextoLimitePadrao() {
        let texto = String(repeating: "a", count: 1000)
            + "\n"
            + String(repeating: "b", count: 1000)

        #expect(sut.dividirTexto(texto).count == 2)
    }

    /// Nenhum conteúdo é perdido: juntar os blocos com `"\n"` devolve o
    /// texto original, e nenhum bloco passa do limite.
    @Test("dividirTexto: preserva o conteúdo e respeita o limite")
    func dividirTextoPreservaConteudo() {
        let texto = (1...10).map { "linha \($0)" }.joined(separator: "\n")

        let blocos = sut.dividirTexto(texto, limiteCaracteres: 20)

        #expect(blocos.count > 1)
        #expect(blocos.joined(separator: "\n") == texto)
        #expect(blocos.allSatisfy { $0.count <= 20 })
    }

    // MARK: - agruparLinhasPorTransacao

    /// Texto vazio não gera grupos.
    @Test("agruparLinhasPorTransacao: texto vazio retorna lista vazia")
    func agruparTextoVazio() {
        #expect(sut.agruparLinhasPorTransacao("").isEmpty)
    }

    /// Cada linha que começa com data (`dd/MM`) inicia uma nova transação.
    @Test("agruparLinhasPorTransacao: cada data inicia uma transação")
    func agruparDuasTransacoes() {
        let texto = """
        10/03 MERCADO 50,00
        11/03 FARMACIA 30,00
        """

        let grupos = sut.agruparLinhasPorTransacao(texto)

        #expect(grupos == ["10/03 MERCADO 50,00", "11/03 FARMACIA 30,00"])
    }

    /// A data também pode vir com o ano (`dd/MM/yyyy`).
    @Test("agruparLinhasPorTransacao: reconhece data com ano")
    func agruparDataComAno() {
        let grupos = sut.agruparLinhasPorTransacao("10/03/2026 MERCADO 50,00")

        #expect(grupos == ["10/03/2026 MERCADO 50,00"])
    }

    /// Linhas sem data logo após uma transação são anexadas a ela
    /// (por exemplo, a informação de parcela).
    @Test("agruparLinhasPorTransacao: anexa linhas de continuação à transação")
    func agruparLinhaDeContinuacao() {
        let texto = """
        10/03 LOJA X 100,00
        PARCELA 02/10
        11/03 PADARIA 8,00
        """

        let grupos = sut.agruparLinhasPorTransacao(texto)

        #expect(grupos == [
            "10/03 LOJA X 100,00\nPARCELA 02/10",
            "11/03 PADARIA 8,00"
        ])
    }

    /// Linhas vazias e as linhas `"."` e `"1"` são ruído do PDF e são ignoradas.
    @Test("agruparLinhasPorTransacao: ignora linhas vazias, '.' e '1'")
    func agruparIgnoraRuido() {
        let texto = "10/03 MERCADO 50,00\n\n.\n1\nPARCELA 1/3"

        let grupos = sut.agruparLinhasPorTransacao(texto)

        #expect(grupos == ["10/03 MERCADO 50,00\nPARCELA 1/3"])
    }

    /// Linhas antes da primeira data não pertencem a nenhuma transação.
    @Test("agruparLinhasPorTransacao: ignora linhas antes da primeira data")
    func agruparIgnoraCabecalho() {
        let texto = """
        Fatura do cartão
        Vencimento 10/04
        10/03 MERCADO 50,00
        """

        let grupos = sut.agruparLinhasPorTransacao(texto)

        #expect(grupos == ["10/03 MERCADO 50,00"])
    }

    /// Marcadores de outra seção encerram a transação atual. A comparação
    /// ignora maiúsculas e acentos, e o conteúdo logo após o marcador, sem
    /// data, é descartado.
    ///
    /// - Parameter marcador: Texto que indica o início de outra seção.
    @Test(
        "agruparLinhasPorTransacao: marcador de seção encerra a transação",
        arguments: [
            "Lançamentos no cartão",
            "LANÇAMENTOS INTERNACIONAIS",
            "Lançamentos: compras e saques",
            "Total dos pagamentos",
            "Total transações inter.",
            "Total dos lançamentos atuais",
            "Continua...",
            "Data Estabelecimento"
        ]
    )
    func agruparMarcadorEncerraTransacao(marcador: String) {
        let texto = "10/03 MERCADO 50,00\n\(marcador)\nTexto solto"

        let grupos = sut.agruparLinhasPorTransacao(texto)

        #expect(grupos == ["10/03 MERCADO 50,00"])
    }

    /// Depois de um marcador, uma nova data volta a iniciar transações.
    @Test("agruparLinhasPorTransacao: nova data após marcador inicia nova transação")
    func agruparRetomaAposMarcador() {
        let texto = """
        10/03 MERCADO 50,00
        Total dos lançamentos atuais
        200,00
        11/03 FARMACIA 30,00
        """

        let grupos = sut.agruparLinhasPorTransacao(texto)

        #expect(grupos == ["10/03 MERCADO 50,00", "11/03 FARMACIA 30,00"])
    }

    // MARK: - extrairIOFInternacional

    /// O valor está na linha seguinte à linha "Repasse de IOF".
    @Test("extrairIOFInternacional: retorna o valor da linha seguinte")
    func iofEncontraValor() {
        let texto = """
        Total transações inter.
        Repasse de IOF
        12,34
        Outra linha
        """

        #expect(sut.extrairIOFInternacional(texto) == "12,34")
    }

    /// A busca ignora maiúsculas e acentos, e aceita valores com milhar.
    @Test("extrairIOFInternacional: ignora caixa e aceita separador de milhar")
    func iofCaixaEMilhar() {
        let texto = "REPASSE DE IOF\n1.234,56"

        #expect(sut.extrairIOFInternacional(texto) == "1.234,56")
    }

    /// A linha só precisa conter o texto "repasse de iof".
    @Test("extrairIOFInternacional: aceita texto extra na linha do rótulo")
    func iofRotuloComTextoExtra() {
        let texto = "Repasse de IOF (internacional)\n5,00"

        #expect(sut.extrairIOFInternacional(texto) == "5,00")
    }

    /// Espaços ao redor do valor são removidos.
    @Test("extrairIOFInternacional: remove espaços ao redor do valor")
    func iofRemoveEspacos() {
        let texto = "Repasse de IOF\n   7,50  "

        #expect(sut.extrairIOFInternacional(texto) == "7,50")
    }

    /// Sem a linha "Repasse de IOF", o resultado é `nil`.
    @Test("extrairIOFInternacional: sem rótulo retorna nil")
    func iofSemRotulo() {
        #expect(sut.extrairIOFInternacional("10/03 MERCADO 50,00") == nil)
    }

    /// Se o rótulo for a última linha, não há valor para ler.
    @Test("extrairIOFInternacional: rótulo na última linha retorna nil")
    func iofRotuloSemProximaLinha() {
        #expect(sut.extrairIOFInternacional("Repasse de IOF") == nil)
    }

    /// Se a linha seguinte não estiver no formato monetário brasileiro, retorna `nil`.
    ///
    /// - Parameter valor: Conteúdo inválido na linha após o rótulo.
    @Test("extrairIOFInternacional: valor fora do formato retorna nil", arguments: ["abc", "12.34", "12,3", ""])
    func iofValorInvalido(valor: String) {
        let texto = "Repasse de IOF\n\(valor)"

        #expect(sut.extrairIOFInternacional(texto) == nil)
    }

    // MARK: - criarLotes

    /// Sem grupos, não há lotes.
    @Test("criarLotes: lista vazia retorna lista vazia")
    func lotesVazio() {
        #expect(sut.criarLotes(grupos: []).isEmpty)
    }

    /// Um limite menor ou igual a zero é inválido e deve retornar lista vazia.
    ///
    /// - Parameter limite: Limite de caracteres inválido.
    @Test("criarLotes: limite zero ou negativo retorna lista vazia", arguments: [0, -1])
    func lotesLimiteInvalido(limite: Int) {
        let lotes = sut.criarLotes(grupos: ["aaa"], limiteCaracteres: limite)

        #expect(lotes.isEmpty)
    }

    /// Grupos que cabem no limite são unidos por uma linha em branco (`"\n\n"`).
    @Test("criarLotes: junta grupos com linha em branco")
    func lotesJuntaGrupos() {
        let lotes = sut.criarLotes(grupos: ["aaa", "bbb"])

        #expect(lotes == ["aaa\n\nbbb"])
    }

    /// O separador entra na conta do limite.
    ///
    /// Com limite 10, `"aaaa\n\nbbbb"` tem exatamente 10 caracteres e cabe.
    /// O grupo `"cccc"` ultrapassa o limite e abre o segundo lote.
    @Test("criarLotes: abre novo lote ao ultrapassar o limite")
    func lotesUltrapassaLimite() {
        let lotes = sut.criarLotes(
            grupos: ["aaaa", "bbbb", "cccc"],
            limiteCaracteres: 10
        )

        #expect(lotes == ["aaaa\n\nbbbb", "cccc"])
    }

    /// Um grupo maior que o limite não é quebrado. Ele ocupa um lote sozinho.
    @Test("criarLotes: grupo maior que o limite fica sozinho")
    func lotesGrupoMaiorQueLimite() {
        let lotes = sut.criarLotes(
            grupos: ["abcdefghij", "xyz"],
            limiteCaracteres: 5
        )

        #expect(lotes == ["abcdefghij", "xyz"])
    }

    /// Sem informar o limite, o padrão de 1500 caracteres é usado.
    @Test("criarLotes: usa o limite padrão de 1500 caracteres")
    func lotesLimitePadrao() {
        let grande = String(repeating: "a", count: 1000)
        let pequeno = String(repeating: "b", count: 500)

        #expect(sut.criarLotes(grupos: [grande, grande]).count == 2)
        #expect(sut.criarLotes(grupos: [pequeno, pequeno]).count == 1)
    }
}
