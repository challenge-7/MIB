//
//  SegmentadorLancamentosTests.swift
//  MIB
//
//  Created by Lucas on 30/11/26.
//

//
//  SegmentadorLancamentosTests.swift
//  MIB
//
//  Created by Lucas on 30/11/26.
//

import Foundation
import Testing
@testable import MIB

/// Suíte de testes responsável por verificar a identificação e segmentação dos lançamentos financeiros.
///
/// A `SegmentadorLancamentosTests` valida o comportamento do
/// `SegmentadorLancamentos`, verificando se as movimentações são
/// reconhecidas corretamente a partir das linhas reconstruídas das faturas.
///
/// Os testes contemplam:
///
/// - Identificação de lançamentos com datas numéricas.
/// - Reconhecimento de datas numéricas acompanhadas do ano.
/// - Rejeição de linhas que não representam lançamentos válidos.
/// - Identificação de lançamentos com meses abreviados.
/// - Identificação de lançamentos com datas por extenso.
/// - Combinação dos diferentes formatos de identificação.
/// - Separação de parcelas futuras.
/// - Identificação exclusiva dos lançamentos da fatura atual.
///
/// A suíte utiliza o framework `Testing` para verificar os resultados
/// esperados por meio de asserções.
@Suite("SegmentadorLancamentos")
struct SegmentadorLancamentosTests {

    // MARK: - Auxiliares

    /// Cria uma linha de página para utilização nos cenários de teste.
    ///
    /// O método constrói um objeto `LinhaPagina` utilizando
    /// o texto informado e o índice da página correspondente.
    ///
    /// O parâmetro `pagina` possui valor padrão, permitindo criar
    /// linhas sem informar explicitamente a página em cada cenário.
    ///
    /// - Parameters:
    ///   - texto: Conteúdo textual da linha.
    ///   - pagina: Índice da página de origem. O valor padrão é `1`.
    ///
    /// - Returns: Um objeto `LinhaPagina` preparado para os testes.
    private func linha(
        _ texto: String,
        pagina: Int = 1
    ) -> LinhaPagina {

        LinhaPagina(
            pagina: pagina,
            texto: texto
        )
    }

    /// Converte uma representação textual em um valor Decimal para os testes.
    ///
    /// A conversão utiliza a configuração regional `en_US_POSIX`
    /// para interpretar os valores decimais utilizados nos cenários.
    ///
    /// Caso a conversão não seja possível, registra uma falha por meio
    /// de `Issue.record` e retorna `.zero` como valor alternativo.
    ///
    /// - Parameter texto: Representação textual do valor que será convertido.
    ///
    /// - Returns: Valor convertido para `Decimal` ou `.zero`
    ///   quando a conversão não puder ser realizada.
    private func decimal(_ texto: String) -> Decimal {

        guard let valor = Decimal(
            string: texto,
            locale: Locale(identifier: "en_US_POSIX")
        ) else {

            Issue.record("Não foi possível converter \(texto) para Decimal.")
            return .zero
        }

        return valor
    }

    // MARK: - Identificação por data numérica

    /// Verifica se o segmentador reconhece lançamentos com datas numéricas.
    ///
    /// O teste fornece uma linha contendo uma data no formato `dd/MM`,
    /// uma descrição de estabelecimento e um valor monetário.
    ///
    /// Verifica se:
    ///
    /// - O lançamento é identificado corretamente.
    /// - O índice da página de origem é preservado.
    /// - A data é extraída corretamente.
    /// - A descrição do estabelecimento é reconhecida.
    /// - O valor monetário é convertido para `Decimal`.
    @Test("Reconhece lançamento com data numérica")
    func identificarDataNumerica() {

        let resultado = SegmentadorLancamentos.identificar([

            linha("12/11 MERCADO CENTRAL 123,45", pagina: 2)
        ])

        #expect(resultado.count == 1)
        #expect(resultado.first?.pagina == 2)
        #expect(resultado.first?.data == "12/11")
        #expect(resultado.first?.descricao == "MERCADO CENTRAL")
        #expect(resultado.first?.valor == decimal("123.45"))
    }

    /// Verifica se o segmentador reconhece datas numéricas
    /// acompanhadas do ano.
    ///
    /// O teste utiliza uma linha com data no formato `dd/MM/yyyy`,
    /// seguida da descrição do estabelecimento e de um valor
    /// monetário com separador de milhares.
    ///
    /// Verifica se a data, a descrição e o valor são extraídos corretamente.
    ///
    /// A data esperada é normalizada para o formato `dd/MM`,
    /// sem armazenar o ano no candidato.
    @Test("Reconhece data numérica com ano")
    func identificarDataComAno() {

        let resultado = SegmentadorLancamentos.identificar([

            linha("05/11/2026 COMPRA ONLINE 1.234,56")
        ])

        #expect(resultado.count == 1)
        #expect(resultado.first?.data == "05/11")
        #expect(resultado.first?.descricao == "COMPRA ONLINE")
        #expect(resultado.first?.valor == decimal("1234.56"))
    }

    /// Verifica se linhas que não correspondem ao formato esperado
    /// são ignoradas pelo identificador de lançamentos.
    ///
    /// O teste fornece diferentes conteúdos que não representam
    /// movimentações financeiras válidas:
    ///
    /// - Cabeçalho com nomes de colunas.
    /// - Valor monetário sem uma data correspondente.
    /// - Texto sem data ou valor reconhecível.
    ///
    /// Verifica se nenhuma movimentação é identificada.
    @Test("Ignora linhas que não representam lançamentos")
    func ignorarLinhasInvalidas() {

        let resultado = SegmentadorLancamentos.identificar([

            linha("DATA DESCRIÇÃO VALOR"),
            linha("R$ 123,45"),
            linha("texto sem data e sem valor")
        ])

        #expect(resultado.isEmpty)
    }

    // MARK: - Identificação com mês abreviado

    /// Verifica se o segmentador reconhece lançamentos com meses abreviados.
    ///
    /// O teste utiliza uma linha contendo o dia numérico,
    /// a abreviação do mês, a descrição do estabelecimento
    /// e o valor monetário precedido pelo símbolo `R$`.
    ///
    /// Verifica se:
    ///
    /// - O lançamento é identificado.
    /// - A abreviação do mês é convertida para seu número correspondente.
    /// - A data é normalizada para `dd/MM`.
    /// - A descrição é extraída corretamente.
    /// - O valor é convertido para `Decimal`.
    @Test("Reconhece lançamento com mês abreviado")
    func identificarMesAbreviado() {

        let resultado = SegmentadorLancamentos.identificarComMesAbreviado([

            linha("05 NOV MERCADO CENTRAL R$ 123,45")
        ])

        #expect(resultado.count == 1)
        #expect(resultado.first?.data == "05/11")
        #expect(resultado.first?.descricao == "MERCADO CENTRAL")
        #expect(resultado.first?.valor == decimal("123.45"))
    }

    // MARK: - Identificação com data por extenso

    /// Verifica se o segmentador reconhece lançamentos com datas
    /// apresentadas por meio da expressão `DE` e do mês abreviado.
    ///
    /// O teste utiliza uma data contendo dia, mês e ano,
    /// seguida da descrição do estabelecimento e do valor monetário.
    ///
    /// Verifica se a data é normalizada para `dd/MM`,
    /// a descrição é extraída corretamente e o valor
    /// é convertido para `Decimal`.
    @Test("Reconhece lançamento com data por extenso")
    func identificarDataPorExtenso() {

        let resultado = SegmentadorLancamentos.identificarComDataPorExtenso([

            linha("5 DE NOV. 2026 COMPRA ONLINE - R$ 123,45")
        ])

        #expect(resultado.count == 1)
        #expect(resultado.first?.data == "05/11")
        #expect(resultado.first?.descricao == "COMPRA ONLINE")
        #expect(resultado.first?.valor == decimal("123.45"))
    }

    // MARK: - Identificação de todos os formatos

    /// Verifica se o método de identificação geral reúne lançamentos
    /// reconhecidos pelos três formatos de data disponíveis.
    ///
    /// O teste fornece três linhas contendo:
    ///
    /// - Uma data numérica no formato `dd/MM`.
    /// - Uma data com mês abreviado.
    /// - Uma data com mês abreviado precedido pela expressão `DE`.
    ///
    /// Verifica se:
    ///
    /// - Os três lançamentos são identificados.
    /// - As datas são normalizadas corretamente.
    /// - Os valores monetários são extraídos e convertidos.
    ///
    /// O resultado deve preservar a ordem de concatenação
    /// dos métodos de identificação utilizados.
    @Test("Reúne lançamentos dos três formatos de data")
    func identificarTodosFormatos() {

        let linhas = [
            linha("01/11 COMPRA NUMERICA 10,00"),
            linha("02 NOV COMPRA ABREVIADA R$ 20,00"),
            linha("3 DE NOV. 2026 COMPRA EXTENSA - R$ 30,00")
        ]

        let resultado = SegmentadorLancamentos.identificarTodos(linhas)

        #expect(resultado.count == 3)

        #expect(resultado.map(\.data) == [
            "01/11",
            "02/11",
            "03/11"
        ])

        #expect(resultado.map(\.valor) == [
            decimal("10.00"),
            decimal("20.00"),
            decimal("30.00")
        ])
    }

    // MARK: - Separação de períodos

    /// Verifica se o segmentador identifica somente os lançamentos
    /// pertencentes à seção de parcelas futuras.
    ///
    /// O teste fornece linhas contendo uma compra atual,
    /// o indicador de próximas faturas, uma compra futura
    /// e o indicador de encerramento da seção.
    ///
    /// Verifica se:
    ///
    /// - A seção de próximas faturas é identificada.
    /// - A compra futura é extraída corretamente.
    /// - Os lançamentos anteriores e posteriores à seção
    ///   não são incluídos no resultado.
    ///
    /// O resultado esperado é uma única parcela futura
    /// no valor de `200.00`.
    @Test("Identifica somente parcelas futuras")
    func identificarParcelasFuturas() {

        let linhas = [
            linha("01/11 COMPRA ATUAL 100,00"),
            linha("COMPRAS PARCELADAS - PRÓXIMAS FATURAS"),
            linha("02/12 COMPRA FUTURA 200,00"),
            linha("LIMITES DE CRÉDITO"),
            linha("03/11 OUTRA COMPRA ATUAL 50,00")
        ]

        let resultado = SegmentadorLancamentos.identificarParcelasFuturas(
            linhas
        )

        #expect(resultado.count == 1)
        #expect(resultado.first?.descricao == "COMPRA FUTURA")
        #expect(resultado.first?.valor == decimal("200.00"))
    }

    /// Verifica se as parcelas futuras são excluídas da lista
    /// de lançamentos pertencentes à fatura atual.
    ///
    /// O teste utiliza uma sequência de linhas contendo duas compras atuais
    /// separadas por uma seção de próximas faturas com uma compra futura.
    ///
    /// Verifica se:
    ///
    /// - As compras anteriores e posteriores à seção futura são identificadas.
    /// - A movimentação pertencente às próximas faturas é ignorada.
    /// - As descrições dos lançamentos atuais são preservadas.
    /// - Os valores financeiros são extraídos corretamente.
    ///
    /// O resultado esperado contém dois lançamentos atuais,
    /// totalizando `150.00`.
    @Test("Mantém parcelas futuras fora dos lançamentos atuais")
    func identificarLancamentosAtuais() {

        let linhas = [
            linha("01/11 COMPRA ATUAL 100,00"),
            linha("COMPRAS PARCELADAS - PRÓXIMAS FATURAS"),
            linha("02/12 COMPRA FUTURA 200,00"),
            linha("LIMITES DE CRÉDITO"),
            linha("03/11 OUTRA COMPRA ATUAL 50,00")
        ]

        let resultado = SegmentadorLancamentos.identificarLancamentosAtuais(
            linhas
        )

        #expect(resultado.count == 2)

        #expect(resultado.map(\.descricao) == [
            "COMPRA ATUAL",
            "OUTRA COMPRA ATUAL"
        ])

        #expect(resultado.map(\.valor) == [
            decimal("100.00"),
            decimal("50.00")
        ])
    }
}
