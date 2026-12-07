//
//  ConversorMonetarioTests.swift
//  MIB
//
//  Created by Lucas on 07/12/26.
//

import Foundation
import Testing
@testable import MIB

@Suite("ConversorMonetario")
struct ConversorMonetarioTests {

    // MARK: - Conversões válidas

    @Test("Converte valor inteiro com centavos")
    func converterValorSimples() {
        #expect(
            ConversorMonetario.converterParaCentavos("123,45") == 12_345
        )
    }

    @Test("Remove o símbolo monetário R$")
    func converterComSimboloMonetario() {
        #expect(
            ConversorMonetario.converterParaCentavos("R$ 89,90") == 8_990
        )
    }

    @Test("Converte valores com separador de milhares")
    func converterComSeparadorDeMilhar() {
        #expect(
            ConversorMonetario.converterParaCentavos("1.234,56") == 123_456
        )

        #expect(
            ConversorMonetario.converterParaCentavos("123.456.789,01")
                == 12_345_678_901
        )
    }

    @Test("Remove espaços convencionais e não separáveis")
    func converterComEspacos() {
        #expect(
            ConversorMonetario.converterParaCentavos("R$ 1 234,56") == 123_456
        )

        #expect(
            ConversorMonetario.converterParaCentavos("R$\u{00A0}1\u{00A0}234,56")
                == 123_456
        )
    }

    @Test("Remove espaços em branco nas extremidades")
    func converterComEspacosNasExtremidades() {
        #expect(
            ConversorMonetario.converterParaCentavos("\n R$ 45,67 \t") == 4_567
        )
    }

    @Test("Converte valores negativos")
    func converterValorNegativo() {
        #expect(
            ConversorMonetario.converterParaCentavos("-12,34") == -1_234
        )

        #expect(
            ConversorMonetario.converterParaCentavos("-1.234,56") == -123_456
        )
    }

    @Test("Converte valor zero")
    func converterValorZero() {
        #expect(ConversorMonetario.converterParaCentavos("0,00") == 0)
        #expect(ConversorMonetario.converterParaCentavos("-0,00") == 0)
    }

    @Test("Aceita valores sem separador de milhares")
    func converterValorSemMilhar() {
        #expect(
            ConversorMonetario.converterParaCentavos("1234567,89") == 123_456_789
        )
    }

    // MARK: - Formatos inválidos

    @Test("Rejeita texto vazio ou sem valor numérico")
    func rejeitarTextoVazioOuNaoNumerico() {
        #expect(ConversorMonetario.converterParaCentavos("") == nil)
        #expect(ConversorMonetario.converterParaCentavos("   ") == nil)
        #expect(ConversorMonetario.converterParaCentavos("abc") == nil)
        #expect(ConversorMonetario.converterParaCentavos("R$") == nil)
    }

    @Test("Rejeita valores sem exatamente duas casas decimais")
    func rejeitarQuantidadeIncorretaDeCasasDecimais() {
        #expect(ConversorMonetario.converterParaCentavos("12") == nil)
        #expect(ConversorMonetario.converterParaCentavos("12,3") == nil)
        #expect(ConversorMonetario.converterParaCentavos("12,345") == nil)
    }

    @Test("Rejeita separadores de milhar em posições inválidas")
    func rejeitarSeparadoresInvalidos() {
        #expect(ConversorMonetario.converterParaCentavos("12.34,56") == nil)
        #expect(ConversorMonetario.converterParaCentavos("1234.567,89") == nil)
        #expect(ConversorMonetario.converterParaCentavos("1.23.456,78") == nil)
    }

    @Test("Rejeita símbolos e caracteres não permitidos")
    func rejeitarCaracteresInvalidos() {
        #expect(ConversorMonetario.converterParaCentavos("$12,34") == nil)
        #expect(ConversorMonetario.converterParaCentavos("+12,34") == nil)
        #expect(ConversorMonetario.converterParaCentavos("(12,34)") == nil)
        #expect(ConversorMonetario.converterParaCentavos("12a,34") == nil)
    }

    @Test("Rejeita valores fora do intervalo de Int64")
    func rejeitarOverflow() {
        #expect(
            ConversorMonetario.converterParaCentavos("92233720368547758,08") == nil
        )

        #expect(
            ConversorMonetario.converterParaCentavos("-92233720368547758,08") == nil
        )
    }

    @Test("Aceita o maior valor positivo representável em centavos")
    func aceitarLimitePositivo() {
        #expect(
            ConversorMonetario.converterParaCentavos("92233720368547758,07")
                == Int.max
        )
    }

    @Test("Aceita valor negativo imediatamente acima do limite mínimo")
    func aceitarValorNegativoProximoDoLimite() {
        #expect(
            ConversorMonetario.converterParaCentavos("-92233720368547758,07")
                == -Int.max
        )
    }
}
