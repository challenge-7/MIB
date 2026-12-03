//
//  ConciliadorFaturaTests.swift
//  MIB
//
//  Created by Lucas on 30/11/26.
//

import Foundation
import Testing
@testable import MIB

/// Suíte de testes responsável por verificar os cálculos e a conciliação financeira das faturas.
///
/// A `ConciliadorFaturaTests` valida o comportamento do `ConciliadorFatura`,
/// verificando se os lançamentos financeiros são considerados corretamente
/// durante o cálculo do total de uma fatura.
///
/// Os testes contemplam:
///
/// - Soma de compras e encargos financeiros.
/// - Subtração de estornos.
/// - Desconsideração de pagamentos.
/// - Inclusão do IOF internacional.
/// - Tratamento de estornos com valores negativos.
/// - Cálculo sem lançamentos financeiros.
/// - Conciliação de totais iguais e diferentes.
///
/// A suíte utiliza o framework `Testing` para verificar os resultados
/// esperados por meio de asserções.
@Suite("ConciliadorFatura")
struct ConciliadorFaturaTests {

    // MARK: - Auxiliares

    /// Converte uma representação textual em um valor Decimal para os testes.
    ///
    /// A conversão utiliza a configuração regional `en_US_POSIX`
    /// para interpretar corretamente os valores decimais utilizados
    /// nos cenários de teste.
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

            Issue.record("Valor decimal inválido: \(texto)")
            return .zero
        }

        return valor
    }

    /// Cria um candidato de lançamento financeiro para utilização nos testes.
    ///
    /// O método constrói um objeto `CandidatoLancamento` utilizando
    /// a descrição e o valor informados.
    ///
    /// A página e a data são definidas com valores fixos,
    /// permitindo reutilizar a criação dos candidatos nos diferentes
    /// cenários de cálculo e conciliação.
    ///
    /// - Parameters:
    ///   - descricao: Descrição textual da movimentação financeira.
    ///   - valor: Representação textual do valor financeiro.
    ///
    /// - Returns: Um objeto `CandidatoLancamento` preparado para os testes.
    private func candidato(
        descricao: String,
        valor: String
    ) -> CandidatoLancamento {

        CandidatoLancamento(
            pagina: 1,
            data: "01/11",
            descricao: descricao,
            valor: decimal(valor)
        )
    }

    // MARK: - Cálculo do total

    /// Verifica o cálculo do total considerando diferentes tipos de movimentações.
    ///
    /// O teste utiliza uma lista de candidatos contendo compras,
    /// encargos, estornos e pagamentos, além de um valor de IOF internacional.
    ///
    /// Verifica se:
    ///
    /// - As compras são adicionadas ao total.
    /// - Os encargos são adicionados ao total.
    /// - Os estornos são subtraídos.
    /// - Os pagamentos são desconsiderados.
    /// - O IOF internacional é incluído no cálculo.
    ///
    /// O resultado esperado é `87.00`, considerando os valores utilizados
    /// no cenário de teste.
    @Test("Calcula total considerando compras, encargos, estornos, pagamentos e IOF")
    func calcularTotalCompleto() {

        let candidatos = [

            candidato(
                descricao: "SUPERMERCADO",
                valor: "100.00"
            ),

            candidato(
                descricao: "JUROS",
                valor: "5.00"
            ),

            candidato(
                descricao: "ESTORNO DE COMPRA",
                valor: "20.00"
            ),

            candidato(
                descricao: "PAGAMENTO RECEBIDO",
                valor: "1000.00"
            )
        ]

        let resultado = ConciliadorFatura.calcularTotal(
            candidatos: candidatos,
            iofInternacional: decimal("2.00")
        )

        #expect(resultado == decimal("87.00"))
    }

    /// Verifica se estornos com valores negativos são subtraídos
    /// utilizando seu valor absoluto.
    ///
    /// O teste utiliza um estorno de `-20.00` e uma compra de `100.00`.
    ///
    /// Verifica se o conciliador considera o estorno como uma redução
    /// de `20.00`, independentemente do sinal originalmente apresentado.
    ///
    /// O resultado esperado é `80.00`.
    @Test("Subtrai estorno negativo pelo valor absoluto")
    func calcularTotalComEstornoNegativo() {

        let candidatos = [

            candidato(
                descricao: "ESTORNO DE COMPRA",
                valor: "-20.00"
            ),

            candidato(
                descricao: "SUPERMERCADO",
                valor: "100.00"
            )
        ]

        let resultado = ConciliadorFatura.calcularTotal(
            candidatos: candidatos,
            iofInternacional: .zero
        )

        #expect(resultado == decimal("80.00"))
    }

    /// Verifica o cálculo do total quando não existem lançamentos financeiros.
    ///
    /// O teste fornece uma lista vazia de candidatos e um valor
    /// de IOF internacional.
    ///
    /// Verifica se o método retorna somente o valor do IOF,
    /// sem adicionar ou subtrair outras movimentações.
    ///
    /// O resultado esperado é `12.50`.
    @Test("Retorna somente o IOF quando não existem lançamentos")
    func calcularTotalSemCandidatos() {

        let resultado = ConciliadorFatura.calcularTotal(
            candidatos: [],
            iofInternacional: decimal("12.50")
        )

        #expect(resultado == decimal("12.50"))
    }

    // MARK: - Conciliação financeira

    /// Verifica se a conciliação é aprovada quando os totais são iguais.
    ///
    /// O teste utiliza uma compra, um estorno e um valor de IOF internacional.
    ///
    /// O total calculado deve corresponder ao valor declarado de `82.00`.
    ///
    /// Verifica se o método `conciliar` retorna `true`
    /// quando não existe divergência entre os valores.
    @Test("Concilia quando o total calculado é igual ao declarado")
    func conciliarTotaisIguais() {

        let candidatos = [

            candidato(
                descricao: "SUPERMERCADO",
                valor: "100.00"
            ),

            candidato(
                descricao: "ESTORNO DE COMPRA",
                valor: "20.00"
            )
        ]

        let resultado = ConciliadorFatura.conciliar(
            candidatos: candidatos,
            iofInternacional: decimal("2.00"),
            totalDeclarado: decimal("82.00")
        )

        #expect(resultado)
    }

    /// Verifica se a conciliação é reprovada quando os totais apresentam divergência.
    ///
    /// O teste utiliza um lançamento de compra de `100.00`,
    /// sem IOF internacional, e um total declarado de `99.99`.
    ///
    /// Como os valores não são exatamente iguais,
    /// o resultado esperado da conciliação é `false`.
    @Test("Não concilia quando os totais apresentam divergência")
    func naoConciliarTotaisDiferentes() {

        let candidatos = [

            candidato(
                descricao: "SUPERMERCADO",
                valor: "100.00"
            )
        ]

        let resultado = ConciliadorFatura.conciliar(
            candidatos: candidatos,
            iofInternacional: .zero,
            totalDeclarado: decimal("99.99")
        )

        #expect(!resultado)
    }
}
