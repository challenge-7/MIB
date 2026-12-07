//
//  SegmentadorLancamentosTests.swift
//  MIB
//
//  Created by Lucas on 30/11/26.
//

import Foundation
import Testing
@testable import MIB

@Suite("SegmentadorLancamentos")
struct SegmentadorLancamentosTests {

    // MARK: - Auxiliares

    private func linha(
        _ texto: String,
        pagina: Int = 1
    ) -> LinhaPagina {
        LinhaPagina(
            pagina: pagina,
            texto: texto
        )
    }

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
