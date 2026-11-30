//
//  SegmentadorLancamentosTests.swift
//  MIB
//
//  Created by Lucas on 30/11/26.
//

import Foundation
import Testing
@testable import MIB

/// Suíte de testes unitários para as regras de `SegmentadorLancamentos`.
///
/// Os cenários usam `LinhaPagina` e `CandidatoLancamento` criados em memória.
/// Não abrem PDFs, não acessam a rede e não enviam dados para serviços externos.
@Suite("Segmentador de lançamentos")
struct SegmentadorLancamentosServiceTests {

    // MARK: - Preparação dos dados

    /// Cria uma linha de página para os cenários de teste.
    /// - Parameters:
    ///   - texto: Texto que representa uma linha extraída de uma fatura.
    ///   - pagina: Número da página de origem.
    /// - Returns: Uma instância de `LinhaPagina`.
    private func linha(_ texto: String, pagina: Int = 1) -> LinhaPagina {
        LinhaPagina(pagina: pagina, texto: texto)
    }

    /// Converte um valor decimal textual usado nos cenários.
    /// - Parameter texto: Número com ponto decimal, por exemplo, `"123.45"`.
    /// - Returns: O valor convertido para `Decimal`.
    private func decimal(_ texto: String) -> Decimal {
        guard let valor = Decimal(
            string: texto,
            locale: Locale(identifier: "en_US_POSIX")
        ) else {
            Issue.record("Não foi possível converter `\(texto)` para Decimal.")
            return .zero
        }

        return valor
    }

    /// Cria um candidato sem depender das expressões regulares de identificação.
    /// - Parameters:
    ///   - descricao: Descrição do lançamento.
    ///   - valor: Valor em formato decimal com ponto.
    ///   - data: Data textual do lançamento.
    ///   - pagina: Página de origem.
    /// - Returns: Um candidato pronto para testar classificação ou conciliação.
    private func candidato(
        descricao: String,
        valor: String,
        data: String = "01/11",
        pagina: Int = 1
    ) -> CandidatoLancamento {
        CandidatoLancamento(
            pagina: pagina,
            data: data,
            descricao: descricao,
            valor: decimal(valor)
        )
    }

    // MARK: - Identificação por data numérica

    /// Reconhece um lançamento com data no formato `dd/MM`.
    @Test("Reconhece data numérica")
    func identificarReconheceLancamentoComDataNumerica() {
        let resultado = SegmentadorLancamentos.identificar([
            linha("12/11 MERCADO CENTRAL 123,45", pagina: 2)
        ])

        #expect(resultado.count == 1)
        #expect(resultado.first?.pagina == 2)
        #expect(resultado.first?.data == "12/11")
        #expect(resultado.first?.descricao == "MERCADO CENTRAL")
        #expect(resultado.first?.valor == decimal("123.45"))
    }

    /// Reconhece valores com separador de milhar e ano opcional.
    @Test("Reconhece valor com milhar e ano")
    func identificarReconheceValorComMilharEAno() {
        let resultado = SegmentadorLancamentos.identificar([
            linha("05/11/2026 COMPRA ONLINE 1.234,56")
        ])

        #expect(resultado.count == 1)
        #expect(resultado.first?.data == "05/11")
        #expect(resultado.first?.descricao == "COMPRA ONLINE")
        #expect(resultado.first?.valor == decimal("1234.56"))
    }

    /// Ignora cabeçalhos e linhas que não correspondem ao formato esperado.
    @Test("Ignora linhas que não são lançamentos")
    func identificarIgnoraLinhasQueNaoRepresentamLancamentos() {
        let resultado = SegmentadorLancamentos.identificar([
            linha("DATA DESCRIÇÃO VALOR"),
            linha("R$ 123,45"),
            linha("texto sem data e sem valor")
        ])

        #expect(resultado.isEmpty)
    }

    // MARK: - Identificação com mês abreviado

    /// Reconhece uma data com mês abreviado em português.
    @Test("Reconhece mês abreviado")
    func identificarComMesAbreviadoReconheceLancamento() {
        let resultado = SegmentadorLancamentos.identificarComMesAbreviado([
            linha("05 NOV MERCADO CENTRAL R$ 123,45")
        ])

        #expect(resultado.count == 1)
        #expect(resultado.first?.data == "05/11")
        #expect(resultado.first?.descricao == "MERCADO CENTRAL")
        #expect(resultado.first?.valor == decimal("123.45"))
    }


    // MARK: - Identificação com data por extenso

    /// Reconhece datas no formato `dia DE mês. ano`.
    @Test("Reconhece data por extenso")
    func identificarComDataPorExtensoReconheceLancamento() {
        let resultado = SegmentadorLancamentos.identificarComDataPorExtenso([
            linha("5 DE NOV. 2026 COMPRA ONLINE - R$ 123,45")
        ])

        #expect(resultado.count == 1)
        #expect(resultado.first?.data == "05/11")
        #expect(resultado.first?.descricao == "COMPRA ONLINE")
        #expect(resultado.first?.valor == decimal("123.45"))
    }

    /// Reúne os candidatos identificados nos três formatos de data suportados.
    @Test("Reúne todos os formatos de data")
    func identificarTodosReuneOsFormatosDeData() {
        let linhas = [
            linha("01/11 COMPRA NUMERICA 10,00"),
            linha("02 NOV COMPRA ABREVIADA R$ 20,00"),
            linha("3 DE NOV. 2026 COMPRA EXTENSA - R$ 30,00")
        ]

        let resultado = SegmentadorLancamentos.identificarTodos(linhas)

        #expect(resultado.count == 3)
        #expect(resultado.map(\.data) == ["01/11", "02/11", "03/11"])
        #expect(resultado.map(\.valor) == [
            decimal("10.00"), decimal("20.00"), decimal("30.00")
        ])
    }

    // MARK: - Classificação das movimentações

    /// Classifica descrições com estorno, reembolso ou devolução como estorno.
    @Test("Classifica estornos pela descrição")
    func identificarTipoClassificaEstornoPelaDescricao() {
        let descricoes = [
            "ESTORNO DE COMPRA",
            "REEMBOLSO LOJA",
            "DEVOLUÇÃO DE PRODUTO"
        ]

        for descricao in descricoes {
            #expect(
                SegmentadorLancamentos.identificarTipo(
                    do: candidato(descricao: descricao, valor: "25.00")
                ) == .estorno,
                "A descrição `\(descricao)` deveria ser classificada como estorno."
            )
        }
    }

    /// Classifica as descrições previstas de pagamento como pagamento.
    @Test("Classifica pagamentos")
    func identificarTipoClassificaPagamento() {
        let descricoes = [
            "PAGAMENTO VIA CONTA",
            "PAGAMENTO RECEBIDO",
            "PAGAMENTO DE FATURA",
            "PAGAMENTO EM 10/11"
        ]

        for descricao in descricoes {
            #expect(
                SegmentadorLancamentos.identificarTipo(
                    do: candidato(descricao: descricao, valor: "500.00")
                ) == .pagamento,
                "A descrição `\(descricao)` deveria ser classificada como pagamento."
            )
        }
    }

    /// Classifica um lançamento de valor negativo como estorno.
    @Test("Classifica valor negativo como estorno")
    func identificarTipoClassificaValorNegativoComoEstorno() {
        let resultado = SegmentadorLancamentos.identificarTipo(
            do: candidato(descricao: "COMPRA LOJA", valor: "-25.00")
        )

        #expect(resultado == .estorno)
    }

    /// Classifica IOF, juros, multa e rotativo como encargos.
    @Test("Classifica encargos financeiros")
    func identificarTipoClassificaEncargos() {
        let descricoes = [
            "IOF INTERNACIONAL",
            "JUROS DO ROTATIVO",
            "MULTA POR ATRASO",
            "ENCARGO ROTATIVO"
        ]

        for descricao in descricoes {
            #expect(
                SegmentadorLancamentos.identificarTipo(
                    do: candidato(descricao: descricao, valor: "5.00")
                ) == .encargo,
                "A descrição `\(descricao)` deveria ser classificada como encargo."
            )
        }
    }

    /// Classifica uma movimentação comum como compra.
    @Test("Classifica compra comum")
    func identificarTipoClassificaCompraComum() {
        let resultado = SegmentadorLancamentos.identificarTipo(
            do: candidato(descricao: "SUPERMERCADO", valor: "89.90")
        )

        #expect(resultado == .compra)
    }

    // MARK: - Separação de períodos

    /// Retorna somente os lançamentos localizados na seção de parcelas futuras.
    @Test("Identifica parcelas futuras")
    func identificarParcelasFuturasRetornaSomenteLancamentosDaSecao() {
        let linhas = [
            linha("01/11 COMPRA ATUAL 100,00"),
            linha("COMPRAS PARCELADAS - PRÓXIMAS FATURAS"),
            linha("02/12 COMPRA FUTURA 200,00"),
            linha("LIMITES DE CRÉDITO"),
            linha("03/11 OUTRA COMPRA ATUAL 50,00")
        ]

        let resultado = SegmentadorLancamentos.identificarParcelasFuturas(linhas)

        #expect(resultado.count == 1)
        #expect(resultado.first?.descricao == "COMPRA FUTURA")
        #expect(resultado.first?.valor == decimal("200.00"))
    }

    /// Exclui do período atual os lançamentos que pertencem à seção de parcelas futuras.
    @Test("Mantém parcelas futuras fora dos lançamentos atuais")
    func identificarLancamentosAtuaisIgnoraParcelasFuturas() {
        let linhas = [
            linha("01/11 COMPRA ATUAL 100,00"),
            linha("COMPRAS PARCELADAS - PRÓXIMAS FATURAS"),
            linha("02/12 COMPRA FUTURA 200,00"),
            linha("LIMITES DE CRÉDITO"),
            linha("03/11 OUTRA COMPRA ATUAL 50,00")
        ]

        let resultado = SegmentadorLancamentos.identificarLancamentosAtuais(linhas)

        #expect(resultado.count == 2)
        #expect(resultado.map(\.descricao) == [
            "COMPRA ATUAL", "OUTRA COMPRA ATUAL"
        ])
        #expect(resultado.map(\.valor) == [
            decimal("100.00"), decimal("50.00")
        ])
    }

    // MARK: - Identificação de valores financeiros

    /// Extrai o valor associado ao repasse de IOF internacional.
    @Test("Identifica IOF internacional")
    func identificarIOFInternacionalReconheceValor() {
        let resultado = SegmentadorLancamentos.identificarIOFInternacional([
            linha("REPASSE DE IOF INTERNACIONAL 12,34")
        ])

        #expect(resultado == decimal("12.34"))
    }

    /// Retorna `nil` quando não existe uma linha de IOF internacional.
    @Test("Retorna nil quando não existe IOF internacional")
    func identificarIOFInternacionalRetornaNilQuandoNaoExiste() {
        let resultado = SegmentadorLancamentos.identificarIOFInternacional([
            linha("COMPRA INTERNACIONAL 100,00")
        ])

        #expect(resultado == nil)
    }

    /// Reconhece o total declarado usando um dos rótulos principais do serviço.
    @Test("Identifica total declarado principal")
    func identificarTotalDeclaradoReconheceTotalPrincipal() {
        let resultado = SegmentadorLancamentos.identificarTotalDeclarado([
            linha("TOTAL DOS LANÇAMENTOS ATUAIS R$ 1.234,56")
        ])

        #expect(resultado == decimal("1234.56"))
    }

    /// Reconhece o rótulo alternativo `TOTAL A PAGAR`.
    @Test("Identifica total a pagar")
    func identificarTotalDeclaradoReconheceTotalAlternativo() {
        let resultado = SegmentadorLancamentos.identificarTotalDeclarado([
            linha("TOTAL A PAGAR 987,65")
        ])

        #expect(resultado == decimal("987.65"))
    }

    /// Reconhece o valor total quando o rótulo e o valor estão em linhas separadas.
    @Test("Identifica total na linha seguinte")
    func identificarTotalDeclaradoReconheceValorNaLinhaSeguinte() {
        let resultado = SegmentadorLancamentos.identificarTotalDeclarado([
            linha("VALOR TOTAL"),
            linha("R$ 456,78")
        ])

        #expect(resultado == decimal("456.78"))
    }

    /// Retorna `nil` quando não encontra um total declarado reconhecível.
    @Test("Retorna nil quando não encontra total declarado")
    func identificarTotalDeclaradoRetornaNilQuandoNaoExiste() {
        let resultado = SegmentadorLancamentos.identificarTotalDeclarado([
            linha("VALOR DA COMPRA 100,00")
        ])

        #expect(resultado == nil)
    }

    // MARK: - Conciliação financeira

    /// Soma compras e encargos, subtrai estornos e ignora pagamentos.
    @Test("Calcula total com compras, encargos, estornos e IOF")
    func calcularTotalConciliaComprasEncargosEstornosEPagamentos() {
        let candidatos = [
            candidato(descricao: "SUPERMERCADO", valor: "100.00"),
            candidato(descricao: "JUROS", valor: "5.00"),
            candidato(descricao: "ESTORNO DE COMPRA", valor: "20.00"),
            candidato(descricao: "PAGAMENTO RECEBIDO", valor: "1000.00")
        ]

        let resultado = SegmentadorLancamentos.calcularTotal(
            candidatos: candidatos,
            iofInternacional: decimal("2.00")
        )

        #expect(resultado == decimal("87.00"))
    }

    /// Subtrai um estorno negativo pelo valor absoluto, sem inverter o resultado.
    @Test("Trata estorno com valor negativo")
    func calcularTotalTrataEstornoComValorNegativo() {
        let candidatos = [
            candidato(descricao: "ESTORNO DE COMPRA", valor: "-20.00"),
            candidato(descricao: "SUPERMERCADO", valor: "100.00")
        ]

        let resultado = SegmentadorLancamentos.calcularTotal(
            candidatos: candidatos,
            iofInternacional: .zero
        )

        #expect(resultado == decimal("80.00"))
    }

    /// Retorna `true` quando o total calculado corresponde ao total declarado.
    @Test("Concilia quando os totais são iguais")
    func conciliarRetornaVerdadeiroQuandoTotaisSaoIguais() {
        let candidatos = [
            candidato(descricao: "SUPERMERCADO", valor: "100.00"),
            candidato(descricao: "ESTORNO DE COMPRA", valor: "20.00")
        ]

        let resultado = SegmentadorLancamentos.conciliar(
            candidatos: candidatos,
            iofInternacional: decimal("2.00"),
            totalDeclarado: decimal("82.00")
        )

        #expect(resultado)
    }

    /// Retorna `false` quando existe divergência entre o total calculado e o declarado.
    @Test("Não concilia quando os totais divergem")
    func conciliarRetornaFalsoQuandoTotaisDivergem() {
        let candidatos = [
            candidato(descricao: "SUPERMERCADO", valor: "100.00")
        ]

        let resultado = SegmentadorLancamentos.conciliar(
            candidatos: candidatos,
            iofInternacional: .zero,
            totalDeclarado: decimal("99.99")
        )

        #expect(!resultado)
    }
}
