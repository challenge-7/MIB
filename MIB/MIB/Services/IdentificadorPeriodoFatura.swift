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

/// Responsável por identificar o período de referência
/// de uma fatura de cartão de crédito.
///
/// Prioriza cabeçalhos explícitos e evita interpretar
/// declarações históricas como o período atual.
enum IdentificadorPeriodoFatura {

    private static let nomesMeses: [String: Int] = [
        "JAN": 1, "JANEIRO": 1,
        "FEV": 2, "FEVEREIRO": 2,
        "MAR": 3, "MARCO": 3,
        "ABR": 4, "ABRIL": 4,
        "MAI": 5, "MAIO": 5,
        "JUN": 6, "JUNHO": 6,
        "JUL": 7, "JULHO": 7,
        "AGO": 8, "AGOSTO": 8,
        "SET": 9, "SETEMBRO": 9,
        "OUT": 10, "OUTUBRO": 10,
        "NOV": 11, "NOVEMBRO": 11,
        "DEZ": 12, "DEZEMBRO": 12
    ]

    /// Identifica o mês e o ano de referência da fatura.
    ///
    /// A busca ocorre por prioridade, para evitar que
    /// datas históricas sejam confundidas com o período atual.
    ///
    /// - Parameter linhas: Linhas extraídas do PDF.
    /// - Returns: Período identificado ou nil.
    static func identificar(
        _ linhas: [LinhaPagina]
    ) -> PeriodoFatura? {

        let textos = linhas.map {
            $0.texto.normalizado
                .trimmingCharacters(in: .whitespacesAndNewlines)
        }

        // MARK: - 1. Cabeçalho explícito da fatura

        // Exemplo Nubank: FATURA 16 NOV 2026
        let padraoCabecalho = #"\bFATURA\s+\d{1,2}\s+([A-Z]+)\s+(20\d{2})\b"#

        for texto in textos {

            if let periodo = identificarPeriodoExtenso(
                no: texto,
                padrao: padraoCabecalho
            ) {
                return periodo
            }
        }

        // MARK: - 2. Referência numérica

        // Exemplos:
        // REFERENCIA 11/2026
        // MES DE REFERENCIA: 11/2026
        let padraoNumerico = #"(?:MES\s+DE\s+REFERENCIA|REFERENCIA|FATURA\s+(?:DE|DO\s+MES\s+DE))\s*:?\s*(0?[1-9]|1[0-2])\s*/\s*(20\d{2})"#

        for texto in textos {

            guard !ehTextoHistorico(texto) else {
                continue
            }

            guard let resultado = buscar(
                padrao: padraoNumerico,
                no: texto
            ),
            let mesTexto = capturar(1, resultado, texto),
            let anoTexto = capturar(2, resultado, texto),
            let mes = Int(mesTexto),
            let ano = Int(anoTexto) else {
                continue
            }

            return PeriodoFatura(
                mes: mes,
                ano: ano
            )
        }

        // MARK: - 3. Referência por extenso

        // Exemplos:
        // FATURA DE NOVEMBRO DE 2026
        // REFERENCIA NOVEMBRO/2026
        let padraoExtenso = #"(?:MES\s+DE\s+REFERENCIA|REFERENCIA|FATURA\s+(?:DE|DO\s+MES\s+DE))\s*:?\s*([A-Z]+)\s*(?:DE|/|\s)\s*(20\d{2})"#

        for texto in textos {

            guard !ehTextoHistorico(texto) else {
                continue
            }

            if let periodo = identificarPeriodoExtenso(
                no: texto,
                padrao: padraoExtenso
            ) {
                return periodo
            }
        }

        // Nenhuma referência confiável foi encontrada.
        return nil
    }

    // MARK: - Identificação por nome do mês

    private static func identificarPeriodoExtenso(
        no texto: String,
        padrao: String
    ) -> PeriodoFatura? {

        guard let resultado = buscar(
            padrao: padrao,
            no: texto
        ),
        let nomeMes = capturar(1, resultado, texto),
        let anoTexto = capturar(2, resultado, texto),
        let mes = nomesMeses[nomeMes],
        let ano = Int(anoTexto) else {
            return nil
        }

        return PeriodoFatura(
            mes: mes,
            ano: ano
        )
    }

    // MARK: - Identificação de textos históricos

    /// Evita utilizar declarações sobre pagamentos
    /// de anos anteriores como referência da fatura atual.
    private static func ehTextoHistorico(
        _ texto: String
    ) -> Bool {

        let indicadores = [
            "DEBITOS REFERENTES",
            "FORAM DEVIDAMENTE QUITADOS",
            "PAGAMENTOS REALIZADOS",
            "COMPROVANTES DOS PAGAMENTOS",
            "DECLARACAO SUBSTITUI"
        ]

        return indicadores.contains {
            texto.contains($0)
        }
    }

    // MARK: - Expressões regulares

    private static func buscar(
        padrao: String,
        no texto: String
    ) -> NSTextCheckingResult? {

        guard let regex = try? NSRegularExpression(
            pattern: padrao
        ) else {
            return nil
        }

        let intervalo = NSRange(
            texto.startIndex..<texto.endIndex,
            in: texto
        )

        return regex.firstMatch(
            in: texto,
            range: intervalo
        )
    }

    /// Extrai o conteúdo de um grupo da expressão regular.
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
