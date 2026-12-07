//
//  IdentificadorPeriodoFaturaTests.swift
//  MIB
//
//  Created by Lucas on 07/12/26.
//

import Foundation
import Testing
@testable import MIB

/// Testes do identificador de período das faturas.
@Suite("IdentificadorPeriodoFatura")
struct IdentificadorPeriodoFaturaTests {

    // MARK: - Auxiliares

    /// Cria uma linha de página para utilização nos testes.
    ///
    /// - Parameters:
    ///   - texto: Conteúdo textual da linha.
    ///   - pagina: Número da página à qual a linha pertence.
    ///
    /// - Returns: Linha de página preenchida com os dados informados.
    private func linha(
        _ texto: String,
        pagina: Int = 1
    ) -> LinhaPagina {
        LinhaPagina(
            pagina: pagina,
            texto: texto
        )
    }

    // MARK: - Identificação numérica

    /// Verifica os formatos numéricos e os rótulos aceitos pelo identificador.
    @Test("Identifica períodos em formatos numéricos")
    func identificaFormatosNumericos() {
        let textos = [
            "MÊS DE REFERÊNCIA: 03/2026",
            "REFERÊNCIA: 03/2026",
            "FATURA DE 03/2026",
            "FATURA DO MÊS DE 03/2026",
            "FATURA DE 3/2026"
        ]

        let esperado = PeriodoFatura(mes: 3, ano: 2026)

        for texto in textos {
            let resultado = IdentificadorPeriodoFatura.identificar([
                linha(texto)
            ])

            #expect(resultado == esperado)
        }
    }

    /// Verifica se o identificador reconhece os limites válidos de mês.
    @Test("Identifica o primeiro e o último mês do ano")
    func identificaLimitesDosMeses() {
        let janeiro = IdentificadorPeriodoFatura.identificar([
            linha("REFERENCIA: 01/2026")
        ])

        let dezembro = IdentificadorPeriodoFatura.identificar([
            linha("REFERENCIA: 12/2026")
        ])

        #expect(janeiro == PeriodoFatura(mes: 1, ano: 2026))
        #expect(dezembro == PeriodoFatura(mes: 12, ano: 2026))
    }

    // MARK: - Identificação por extenso

    /// Verifica o reconhecimento dos nomes dos doze meses.
    @Test("Identifica todos os meses por extenso")
    func identificaMesesPorExtenso() {
        let meses: [(nome: String, numero: Int)] = [
            ("JANEIRO", 1),
            ("FEVEREIRO", 2),
            ("MARCO", 3),
            ("ABRIL", 4),
            ("MAIO", 5),
            ("JUNHO", 6),
            ("JULHO", 7),
            ("AGOSTO", 8),
            ("SETEMBRO", 9),
            ("OUTUBRO", 10),
            ("NOVEMBRO", 11),
            ("DEZEMBRO", 12)
        ]

        for mes in meses {
            let resultado = IdentificadorPeriodoFatura.identificar([
                linha("REFERENCIA: \(mes.nome) DE 2026")
            ])

            #expect(resultado == PeriodoFatura(mes: mes.numero, ano: 2026))
        }
    }

    /// Verifica a normalização de texto com letras minúsculas e acentuação.
    @Test("Reconhece referência por extenso com acentuação")
    func identificaMesComAcentuacao() {
        let resultado = IdentificadorPeriodoFatura.identificar([
            linha("Mês de referência: março de 2026")
        ])

        #expect(resultado == PeriodoFatura(mes: 3, ano: 2026))
    }

    /// Verifica as variações de separadores aceitas no formato por extenso.
    @Test("Identifica mês por extenso com diferentes separadores")
    func identificaMesPorExtensoComDiferentesSeparadores() {
        let textos = [
            "REFERENCIA: DEZEMBRO DE 2025",
            "REFERENCIA: DEZEMBRO/2025",
            "REFERENCIA: DEZEMBRO 2025"
        ]

        let esperado = PeriodoFatura(mes: 12, ano: 2025)

        for texto in textos {
            let resultado = IdentificadorPeriodoFatura.identificar([
                linha(texto)
            ])

            #expect(resultado == esperado)
        }
    }

    // MARK: - Entradas inválidas

    /// Verifica se meses fora do intervalo de 1 a 12 são rejeitados.
    @Test("Rejeita meses numéricos inválidos")
    func rejeitaMesesNumericosInvalidos() {
        let textos = [
            "REFERENCIA: 00/2026",
            "REFERENCIA: 13/2026"
        ]

        for texto in textos {
            let resultado = IdentificadorPeriodoFatura.identificar([
                linha(texto)
            ])

            #expect(resultado == nil)
        }
    }

    /// Verifica se nomes de meses não reconhecidos são rejeitados.
    @Test("Rejeita nomes de meses inválidos")
    func rejeitaMesesPorExtensoInvalidos() {
        let resultado = IdentificadorPeriodoFatura.identificar([
            linha("REFERENCIA: MESINVALIDO DE 2026")
        ])

        #expect(resultado == nil)
    }

    /// Verifica se anos fora do padrão de quatro dígitos iniciado por 20 são rejeitados.
    @Test("Rejeita anos fora do intervalo reconhecido")
    func rejeitaAnosInvalidos() {
        let textos = [
            "REFERENCIA: 03/1999",
            "REFERENCIA: 03/2100",
            "REFERENCIA: MARCO DE 1999",
            "REFERENCIA: MARCO DE 2100"
        ]

        for texto in textos {
            let resultado = IdentificadorPeriodoFatura.identificar([
                linha(texto)
            ])

            #expect(resultado == nil)
        }
    }

    /// Verifica o retorno nulo quando não há texto útil para identificação.
    @Test("Retorna nil quando não encontra uma referência")
    func retornaNilSemReferencia() {
        #expect(IdentificadorPeriodoFatura.identificar([]) == nil)

        let resultado = IdentificadorPeriodoFatura.identificar([
            linha("Compras nacionais e internacionais"),
            linha("Vencimento: 10/04/2026")
        ])

        #expect(resultado == nil)
    }

    // MARK: - Múltiplas linhas

    /// Verifica se a identificação percorre as linhas até encontrar um período.
    @Test("Localiza a referência entre várias linhas")
    func localizaReferenciaEmVariasLinhas() {
        let linhas = [
            linha("Fatura do cartão de crédito", pagina: 1),
            linha("Vencimento: 10/04/2026", pagina: 1),
            linha("MÊS DE REFERÊNCIA: 08/2026", pagina: 2)
        ]

        let resultado = IdentificadorPeriodoFatura.identificar(linhas)

        #expect(resultado == PeriodoFatura(mes: 8, ano: 2026))
    }

    /// Verifica se o primeiro período encontrado é retornado.
    @Test("Retorna a primeira referência encontrada")
    func retornaPrimeiraReferenciaEncontrada() {
        let linhas = [
            linha("REFERENCIA: 02/2026", pagina: 1),
            linha("REFERENCIA: 09/2026", pagina: 2)
        ]

        let resultado = IdentificadorPeriodoFatura.identificar(linhas)

        #expect(resultado == PeriodoFatura(mes: 2, ano: 2026))
    }
}
