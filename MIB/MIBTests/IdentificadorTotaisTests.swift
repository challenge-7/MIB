//
//  IdentificadorTotaisTests.swift
//  MIB
//
//  Created by Lucas on 30/11/26.
//

import Foundation
import Testing
@testable import MIB

@Suite("IdentificadorTotais")
struct IdentificadorTotaisTests {

    // MARK: - Auxiliares

    private func linha(_ texto: String) -> LinhaPagina {
        LinhaPagina(pagina: 1, texto: texto)
    }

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

    // MARK: - IOF internacional

    @Test("Identifica valor do IOF internacional")
    func identificarIOFInternacional() {
        let resultado = IdentificadorTotais.identificarIOFInternacional([
            linha("REPASSE DE IOF INTERNACIONAL 12,34")
        ])

        #expect(resultado == decimal("12.34"))
    }

    @Test("Reconhece IOF com separador de milhar")
    func identificarIOFComMilhar() {
        let resultado = IdentificadorTotais.identificarIOFInternacional([
            linha("REPASSE DE IOF INTERNACIONAL 1.234,56")
        ])

        #expect(resultado == decimal("1234.56"))
    }

    @Test("Retorna nil quando não existe IOF internacional")
    func IOFInexistente() {
        let resultado = IdentificadorTotais.identificarIOFInternacional([
            linha("COMPRA INTERNACIONAL 100,00")
        ])

        #expect(resultado == nil)
    }

    // MARK: - Total declarado

    @Test("Identifica total declarado principal")
    func identificarTotalPrincipal() {
        let resultado = IdentificadorTotais.identificarTotalDeclarado([
            linha("TOTAL DOS LANÇAMENTOS ATUAIS R$ 1.234,56")
        ])

        #expect(resultado == decimal("1234.56"))
    }

    @Test("Identifica total a pagar pelo rótulo alternativo")
    func identificarTotalAlternativo() {
        let resultado = IdentificadorTotais.identificarTotalDeclarado([
            linha("TOTAL A PAGAR 987,65")
        ])

        #expect(resultado == decimal("987.65"))
    }

    @Test("Identifica valor total na linha seguinte")
    func identificarTotalNaLinhaSeguinte() {
        let resultado = IdentificadorTotais.identificarTotalDeclarado([
            linha("VALOR TOTAL"),
            linha("R$ 456,78")
        ])

        #expect(resultado == decimal("456.78"))
    }

    @Test("Retorna nil quando não encontra total declarado")
    func totalDeclaradoInexistente() {
        let resultado = IdentificadorTotais.identificarTotalDeclarado([
            linha("VALOR DA COMPRA 100,00")
        ])

        #expect(resultado == nil)
    }
}
