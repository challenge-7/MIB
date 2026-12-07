//
//  IdentificadorPeriodoFatura.swift
//  MIB
//
//  Created by Gabriel Groppo on 03/12/26.
//

import Foundation

/// Representa o mês e o ano identificados em uma fatura.
struct PeriodoFatura: Equatable {

    /// Mês de referência da fatura.
    let mes: Int

    /// Ano de referência da fatura.
    let ano: Int
}

/// Responsável por identificar o período de referência de uma fatura.
///
/// Analisa as linhas extraídas do PDF e identifica o mês e o ano
/// utilizando expressões regulares, reconhecendo formatos numéricos
/// e nomes de meses por extenso.
enum IdentificadorPeriodoFatura {

    /// Identifica o mês e o ano de referência nas linhas da fatura.
    ///
    /// Procura informações de referência em formatos numéricos
    /// ou com o nome do mês por extenso.
    ///
    /// - Parameters:
    ///   - linhas: Linhas de texto extraídas das páginas da fatura.
    ///
    /// - Returns: Período identificado com mês e ano ou `nil`
    ///   quando nenhuma referência válida é encontrada.
    static func identificar(
        _ linhas: [LinhaPagina]
    ) -> PeriodoFatura? {

        let nomesMeses = [
            "JANEIRO": 1,
            "FEVEREIRO": 2,
            "MARCO": 3,
            "ABRIL": 4,
            "MAIO": 5,
            "JUNHO": 6,
            "JULHO": 7,
            "AGOSTO": 8,
            "SETEMBRO": 9,
            "OUTUBRO": 10,
            "NOVEMBRO": 11,
            "DEZEMBRO": 12
        ]

        let padraoNumerico =
            #"(?:MES\s+DE\s+REFERENCIA|REFERENCIA|FATURA\s+(?:DE|DO\s+MES\s+DE))\s*:?\s*(0?[1-9]|1[0-2])\s*/\s*(20\d{2})"#

        let padraoExtenso =
            #"(?:MES\s+DE\s+REFERENCIA|REFERENCIA|FATURA\s+(?:DE|DO\s+MES\s+DE))\s*:?\s*([A-Z]+)\s*(?:DE|/|\s)\s*(20\d{2})"#

        guard
            let regexNumerico = try? NSRegularExpression(
                pattern: padraoNumerico
            ),
            let regexExtenso = try? NSRegularExpression(
                pattern: padraoExtenso
            )
        else {
            return nil
        }

        for linha in linhas {

            let texto = linha.texto.normalizado
                .trimmingCharacters(in: .whitespacesAndNewlines)

            let intervalo = NSRange(
                texto.startIndex..<texto.endIndex,
                in: texto
            )

            if let resultado = regexNumerico.firstMatch(
                in: texto,
                range: intervalo
            ),
            let mesTexto = capturar(1, resultado, texto),
            let anoTexto = capturar(2, resultado, texto),
            let mes = Int(mesTexto),
            let ano = Int(anoTexto) {

                return PeriodoFatura(
                    mes: mes,
                    ano: ano
                )
            }

            if let resultado = regexExtenso.firstMatch(
                in: texto,
                range: intervalo
            ),
            let nomeMes = capturar(1, resultado, texto),
            let anoTexto = capturar(2, resultado, texto),
            let mes = nomesMeses[nomeMes],
            let ano = Int(anoTexto) {

                return PeriodoFatura(
                    mes: mes,
                    ano: ano
                )
            }
        }

        return nil
    }

    /// Extrai o conteúdo de um grupo específico de uma expressão regular.
    ///
    /// - Parameters:
    ///   - grupo: Índice do grupo que será capturado.
    ///   - resultado: Resultado da correspondência da expressão regular.
    ///   - texto: Texto original utilizado na busca.
    ///
    /// - Returns: Texto correspondente ao grupo informado ou `nil`
    ///   caso o intervalo não seja válido.
    private static func capturar(
        _ grupo: Int,
        _ resultado: NSTextCheckingResult,
        _ texto: String
    ) -> String? {

        guard let intervalo = Range(
            resultado.range(at: grupo),
            in: texto
        ) else {
            return nil
        }

        return String(texto[intervalo])
    }
}
