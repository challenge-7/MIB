//
//  ClassificadorMovimentacoesTests.swift
//  MIB
//
//  Created by Lucas on 30/11/26.
//

import Foundation
import Testing
@testable import MIB

/// Suíte de testes responsável por verificar a classificação das movimentações financeiras.
///
/// A `ClassificadorMovimentacoesTests` valida o comportamento do
/// `ClassificadorMovimentacoes`, verificando se os lançamentos são
/// classificados corretamente conforme suas descrições e valores.
///
/// Os testes contemplam quatro categorias principais:
///
/// - Estornos identificados por descrição ou valor negativo.
/// - Pagamentos identificados por expressões presentes na descrição.
/// - Encargos financeiros identificados por palavras-chave.
/// - Compras identificadas como classificação padrão.
///
/// A suíte utiliza o framework `Testing` para verificar os resultados
/// esperados de cada cenário.
@Suite("ClassificadorMovimentacoes")
struct ClassificadorMovimentacoesTests {

    // MARK: - Auxiliares

    /// Converte uma representação textual em um valor Decimal para os testes.
    ///
    /// A conversão utiliza a configuração regional `en_US_POSIX`
    /// para interpretar corretamente os valores decimais informados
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
    /// cenários de classificação.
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

    // MARK: - Classificação de estornos

    /// Verifica se descrições relacionadas a devoluções e reembolsos
    /// são classificadas como estornos.
    ///
    /// O teste utiliza diferentes descrições financeiras que indicam
    /// operações de estorno e verifica se todas recebem a classificação
    /// `.estorno`.
    ///
    /// São avaliadas as seguintes descrições:
    ///
    /// - `ESTORNO DE COMPRA`
    /// - `REEMBOLSO LOJA`
    /// - `DEVOLUÇÃO DE PRODUTO`
    ///
    /// - Important: Este teste também verifica o reconhecimento
    ///   de descrições que possuem caracteres acentuados.
    @Test("Classifica estornos pela descrição")
    func classificarEstornos() {

        let descricoes = [
            "ESTORNO DE COMPRA",
            "REEMBOLSO LOJA",
            "DEVOLUÇÃO DE PRODUTO"
        ]

        for descricao in descricoes {

            let resultado = ClassificadorMovimentacoes.identificarTipo(
                do: candidato(
                    descricao: descricao,
                    valor: "25.00"
                )
            )

            #expect(resultado == .estorno)
        }
    }

    /// Verifica se movimentações com valores negativos
    /// são classificadas como estornos.
    ///
    /// O teste utiliza uma descrição comum de compra associada
    /// a um valor negativo, verificando se a classificação
    /// identifica corretamente a movimentação como `.estorno`.
    @Test("Classifica valor negativo como estorno")
    func classificarValorNegativo() {

        let resultado = ClassificadorMovimentacoes.identificarTipo(
            do: candidato(
                descricao: "COMPRA LOJA",
                valor: "-25.00"
            )
        )

        #expect(resultado == .estorno)
    }

    // MARK: - Classificação de pagamentos

    /// Verifica se descrições relacionadas a pagamentos
    /// são classificadas corretamente.
    ///
    /// O teste percorre diferentes expressões utilizadas em faturas
    /// para representar pagamentos e verifica se todas recebem
    /// a classificação `.pagamento`.
    ///
    /// São avaliadas as seguintes descrições:
    ///
    /// - `PAGAMENTO VIA CONTA`
    /// - `PAGAMENTO RECEBIDO`
    /// - `PAGAMENTO DE FATURA`
    /// - `PAGAMENTO EM 10/11`
    @Test("Classifica pagamentos pela descrição")
    func classificarPagamentos() {

        let descricoes = [
            "PAGAMENTO VIA CONTA",
            "PAGAMENTO RECEBIDO",
            "PAGAMENTO DE FATURA",
            "PAGAMENTO EM 10/11"
        ]

        for descricao in descricoes {

            let resultado = ClassificadorMovimentacoes.identificarTipo(
                do: candidato(
                    descricao: descricao,
                    valor: "500.00"
                )
            )

            #expect(resultado == .pagamento)
        }
    }

    // MARK: - Classificação de encargos

    /// Verifica se descrições relacionadas a encargos financeiros
    /// são classificadas corretamente.
    ///
    /// O teste utiliza diferentes palavras-chave associadas
    /// a cobranças financeiras e verifica se todas recebem
    /// a classificação `.encargo`.
    ///
    /// São avaliadas as seguintes descrições:
    ///
    /// - `IOF INTERNACIONAL`
    /// - `JUROS DO ROTATIVO`
    /// - `MULTA POR ATRASO`
    /// - `ENCARGO ROTATIVO`
    @Test("Classifica encargos financeiros")
    func classificarEncargos() {

        let descricoes = [
            "IOF INTERNACIONAL",
            "JUROS DO ROTATIVO",
            "MULTA POR ATRASO",
            "ENCARGO ROTATIVO"
        ]

        for descricao in descricoes {

            let resultado = ClassificadorMovimentacoes.identificarTipo(
                do: candidato(
                    descricao: descricao,
                    valor: "5.00"
                )
            )

            #expect(resultado == .encargo)
        }
    }

    // MARK: - Classificação de compras

    /// Verifica se uma movimentação comum é classificada como compra.
    ///
    /// O teste utiliza uma descrição de estabelecimento comercial
    /// sem indicadores específicos de estorno, pagamento ou encargo.
    ///
    /// A classificação esperada é `.compra`, representando
    /// a categoria padrão utilizada pelo classificador
    /// quando nenhuma das condições anteriores é atendida.
    @Test("Classifica movimentação comum como compra")
    func classificarCompra() {

        let resultado = ClassificadorMovimentacoes.identificarTipo(
            do: candidato(
                descricao: "SUPERMERCADO",
                valor: "89.90"
            )
        )

        #expect(resultado == .compra)
    }
}
