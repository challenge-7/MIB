//
//  UtilitarioValoresPDFTests.swift
//  MIB
//
//  Created by Lucas on 07/12/26.
//

import Foundation
import Testing
@testable import MIB

@Suite("UtilitarioValoresPDF")
struct UtilitarioValoresPDFTests {

    private enum ErroAuxiliar: Error {
        case correspondenciaNaoEncontrada
    }

    /// Cria o primeiro resultado correspondente à expressão regular informada.
    private func primeiraCorrespondencia(
        padrao: String,
        texto: String
    ) throws -> NSTextCheckingResult {

        let regex = try NSRegularExpression(pattern: padrao)
        let intervalo = NSRange(
            texto.startIndex..<texto.endIndex,
            in: texto
        )

        guard let resultado = regex.firstMatch(
            in: texto,
            range: intervalo
        ) else {
            throw ErroAuxiliar.correspondenciaNaoEncontrada
        }

        return resultado
    }

    /// Converte uma String para Decimal usando a mesma configuração regional do utilitário.
    private func decimal(_ valor: String) -> Decimal {
        Decimal(
            string: valor,
            locale: Locale(identifier: "en_US_POSIX")
        ) ?? .zero
    }

    // MARK: - Captura de grupos

    @Test("Captura o conteúdo de um grupo da expressão regular")
    func capturarGrupo() throws {

        let texto = "TOTAL: 1234"
        let resultado = try primeiraCorrespondencia(
            padrao: #"(TOTAL):\s*(\d+)"#,
            texto: texto
        )

        #expect(
            UtilitarioValoresPDF.capturar(
                1,
                de: resultado,
                no: texto
            ) == "TOTAL"
        )

        #expect(
            UtilitarioValoresPDF.capturar(
                2,
                de: resultado,
                no: texto
            ) == "1234"
        )
    }

    @Test("Captura o grupo zero correspondente ao texto completo")
    func capturarCorrespondenciaCompleta() throws {

        let texto = "R$ 125,90"
        let resultado = try primeiraCorrespondencia(
            padrao: #"R\$\s\d+,\d{2}"#,
            texto: texto
        )

        #expect(
            UtilitarioValoresPDF.capturar(
                0,
                de: resultado,
                no: texto
            ) == texto
        )
    }

    @Test("Retorna nil quando o grupo opcional não corresponde")
    func capturarGrupoNaoEncontrado() throws {

        let texto = ":123"
        let resultado = try primeiraCorrespondencia(
            padrao: #"^(\w+)?:([0-9]+)$"#,
            texto: texto
        )

        #expect(
            UtilitarioValoresPDF.capturar(
                1,
                de: resultado,
                no: texto
            ) == nil
        )
    }

    @Test("Captura corretamente quando há caracteres Unicode antes do grupo")
    func capturarComUnicodeAntesDoGrupo() throws {

        let texto = "💳 Total: 9876"
        let resultado = try primeiraCorrespondencia(
            padrao: #"(\d+)"#,
            texto: texto
        )

        #expect(
            UtilitarioValoresPDF.capturar(
                1,
                de: resultado,
                no: texto
            ) == "9876"
        )
    }

    // MARK: - Conversão monetária

    @Test("Converte valor com símbolo monetário e separador de milhar")
    func converterValorComMoedaEMilhar() {

        let resultado = UtilitarioValoresPDF.converterValor("R$ 1.234,56")

        #expect(resultado == decimal("1234.56"))
    }

    @Test("Converte valor sem símbolo monetário")
    func converterValorSemMoeda() {

        let resultado = UtilitarioValoresPDF.converterValor("123,45")

        #expect(resultado == decimal("123.45"))
    }

    @Test("Converte valores com vários separadores de milhar")
    func converterValorComVariosMilhares() {

        let resultado = UtilitarioValoresPDF.converterValor("1.234.567,89")

        #expect(resultado == decimal("1234567.89"))
    }

    @Test("Remove espaços antes da conversão")
    func converterValorComEspacos() {

        let resultado = UtilitarioValoresPDF.converterValor("R$ 1 234,56")

        #expect(resultado == decimal("1234.56"))
    }

    @Test("Converte valor com sinal de menos Unicode")
    func converterValorComMenosUnicode() {

        let resultado = UtilitarioValoresPDF.converterValor("−25,90")

        #expect(resultado == decimal("-25.90"))
    }

    @Test("Preserva valor negativo com hífen convencional")
    func converterValorComHifen() {

        let resultado = UtilitarioValoresPDF.converterValor("-25,90")

        #expect(resultado == decimal("-25.90"))
    }

    @Test("Converte valor monetário igual a zero")
    func converterValorZero() {

        let resultado = UtilitarioValoresPDF.converterValor("R$ 0,00")

        #expect(resultado == Decimal.zero)
    }

    @Test("Retorna nil para texto que não representa um número")
    func converterTextoNaoNumerico() {

        #expect(UtilitarioValoresPDF.converterValor("TOTAL INDISPONIVEL") == nil)
    }

    @Test("Retorna nil para texto vazio")
    func converterTextoVazio() {

        #expect(UtilitarioValoresPDF.converterValor("") == nil)
    }
}
