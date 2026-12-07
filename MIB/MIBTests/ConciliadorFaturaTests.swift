//
//  ConciliadorFaturaTests.swift
//  MIB
//
//  Created by Lucas on 30/11/26.
//

import Foundation
import Testing
@testable import MIB

@Suite("ConciliadorFatura")
struct ConciliadorFaturaTests {

    // MARK: - Auxiliares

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

    @Test("Retorna somente o IOF quando não existem lançamentos")
    func calcularTotalSemCandidatos() {
        let resultado = ConciliadorFatura.calcularTotal(
            candidatos: [],
            iofInternacional: decimal("12.50")
        )

        #expect(resultado == decimal("12.50"))
    }

    // MARK: - Conciliação financeira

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
