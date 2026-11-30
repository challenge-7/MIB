//
//  SegmentadorLancamentosService.swift
//  MIB
//
//  Created by Gabriel Groppo on 27/11/26.
//

import Foundation

struct CandidatoLancamento {
    let pagina: Int
    let data: String
    let descricao: String
    let valor: Decimal
}

enum SegmentadorLancamentos {
    
    // MARK: - Identificação de lançamentos
    static func identificar(
        _ linhas: [LinhaPagina]
    ) -> [CandidatoLancamento] {

        let padrao = #"^(\d{2}/\d{2})(?:/\d{4})?\s+(.+?)\s+(-?(?:\d{1,3}(?:\.\d{3})*|\d+),\d{2})$"#

        guard let regex = try? NSRegularExpression(
            pattern: padrao
        ) else {
            return []
        }

        var candidatos: [CandidatoLancamento] = []

        for linha in linhas {

            let texto = linha.texto.trimmingCharacters(
                in: .whitespacesAndNewlines
            )

            let intervalo = NSRange(
                texto.startIndex..<texto.endIndex,
                in: texto
            )

            guard let resultado = regex.firstMatch(
                in: texto,
                range: intervalo
            ),
            let data = capturar(1, de: resultado, no: texto),
            let descricao = capturar(2, de: resultado, no: texto),
            let valorTexto = capturar(3, de: resultado, no: texto),
            let valor = converterValor(valorTexto) else {
                continue
            }

            // Impede que valores do cabeçalho sejam tratados como compras
            guard descricao.trimmingCharacters(
                in: .whitespacesAndNewlines
            ) != "R$" else {
                continue
            }

            candidatos.append(
                CandidatoLancamento(
                    pagina: linha.pagina,
                    data: data,
                    descricao: descricao,
                    valor: valor
                )
            )
        }

        return candidatos
    }
    static func identificarComMesAbreviado(
        _ linhas: [LinhaPagina]
    ) -> [CandidatoLancamento] {

        let meses: [String: Int] = [
            "JAN": 1, "FEV": 2, "MAR": 3,
            "ABR": 4, "MAI": 5, "JUN": 6,
            "JUL": 7, "AGO": 8, "SET": 9,
            "OUT": 10, "NOV": 11, "DEZ": 12
        ]

        let padrao = #"^(\d{2})\s+(JAN|FEV|MAR|ABR|MAI|JUN|JUL|AGO|SET|OUT|NOV|DEZ)\s+(?:[•●·]+\s*\d{4}\s+)?(.+?)\s+([−-]?R\$\s*((?:\d{1,3}(?:\.\d{3})*|\d+),\d{2}))$"#

        guard let regex = try? NSRegularExpression(
            pattern: padrao,
            options: [.caseInsensitive]
        ) else {
            return []
        }

        var candidatos: [CandidatoLancamento] = []

        for linha in linhas {

            let texto = linha.texto.trimmingCharacters(
                in: .whitespacesAndNewlines
            )

            let intervalo = NSRange(
                texto.startIndex..<texto.endIndex,
                in: texto
            )

            guard let resultado = regex.firstMatch(
                in: texto,
                range: intervalo
            ),
            let dia = capturar(1, de: resultado, no: texto),
            let mesTexto = capturar(2, de: resultado, no: texto),
            let mes = meses[mesTexto.uppercased()],
            let descricao = capturar(3, de: resultado, no: texto),
            let valorTexto = capturar(4, de: resultado, no: texto),
            let valor = converterValor(valorTexto) else {
                continue
            }

            let data = "\(dia)/\(String(format: "%02d", mes))"

            candidatos.append(
                CandidatoLancamento(
                    pagina: linha.pagina,
                    data: data,
                    descricao: descricao,
                    valor: valor
                )
            )
        }

        return candidatos
    }
    
    
    static func identificarComDataPorExtenso(
        _ linhas: [LinhaPagina]
    ) -> [CandidatoLancamento] {

        let meses: [String: Int] = [
            "JAN": 1, "FEV": 2, "MAR": 3,
            "ABR": 4, "MAI": 5, "JUN": 6,
            "JUL": 7, "AGO": 8, "SET": 9,
            "OUT": 10, "NOV": 11, "DEZ": 12
        ]

        let padrao = #"^(\d{1,2})\s+DE\s+(JAN|FEV|MAR|ABR|MAI|JUN|JUL|AGO|SET|OUT|NOV|DEZ)\.?\s+\d{4}\s+(.+?)\s+-\s+([+]?\s*R\$\s*(?:\d{1,3}(?:\.\d{3})*|\d+),\d{2})$"#

        guard let regex = try? NSRegularExpression(
            pattern: padrao,
            options: [.caseInsensitive]
        ) else {
            return []
        }

        var candidatos: [CandidatoLancamento] = []

        for linha in linhas {

            let texto = linha.texto.trimmingCharacters(
                in: .whitespacesAndNewlines
            )

            let intervalo = NSRange(
                texto.startIndex..<texto.endIndex,
                in: texto
            )

            guard let resultado = regex.firstMatch(
                in: texto,
                range: intervalo
            ),
            let dia = capturar(1, de: resultado, no: texto),
            let mesTexto = capturar(2, de: resultado, no: texto),
            let mes = meses[mesTexto.uppercased()],
            let descricao = capturar(3, de: resultado, no: texto),
            let valorTexto = capturar(4, de: resultado, no: texto)
            else {
                continue
            }

            let valorLimpo = valorTexto
                .replacingOccurrences(of: "+", with: "")

            guard let valor = converterValor(valorLimpo) else {
                continue
            }

            let data = String(
                format: "%02d/%02d",
                Int(dia) ?? 0,
                mes
            )

            candidatos.append(
                CandidatoLancamento(
                    pagina: linha.pagina,
                    data: data,
                    descricao: descricao,
                    valor: valor
                )
            )
        }

        return candidatos
    }
    
    static func identificarTodos(
        _ linhas: [LinhaPagina]
    ) -> [CandidatoLancamento] {

        let candidatosNumericos = identificar(linhas)

        let candidatosMesAbreviado =
            identificarComMesAbreviado(linhas)

        let candidatosDataPorExtenso =
            identificarComDataPorExtenso(linhas)

        return candidatosNumericos
            + candidatosMesAbreviado
            + candidatosDataPorExtenso
    }


    // MARK: - Separação de períodos

    static func identificarParcelasFuturas(
        _ linhas: [LinhaPagina]
    ) -> [CandidatoLancamento] {

        var estaEmParcelasFuturas = false
        var linhasFuturas: [LinhaPagina] = []

        for linha in linhas {

            let texto = linha.texto.normalizado

            if texto.contains("COMPRAS PARCELADAS") &&
               texto.contains("PROXIMAS FATURAS") {

                estaEmParcelasFuturas = true
                continue
            }

            if estaEmParcelasFuturas {

                if texto.contains("LIMITES DE CREDITO") {
                    estaEmParcelasFuturas = false
                    continue
                }

                linhasFuturas.append(linha)
            }
        }

        return identificar(linhasFuturas)
    }

    static func identificarLancamentosAtuais(
        _ linhas: [LinhaPagina]
    ) -> [CandidatoLancamento] {

        var estaEmParcelasFuturas = false
        var linhasAtuais: [LinhaPagina] = []

        for linha in linhas {

            let texto = linha.texto.normalizado

            if texto.contains("COMPRAS PARCELADAS") &&
               texto.contains("PROXIMAS FATURAS") {

                estaEmParcelasFuturas = true
                continue
            }

            if estaEmParcelasFuturas {

                if texto.contains("LIMITES DE CREDITO") {
                    estaEmParcelasFuturas = false
                }

                continue
            }

            linhasAtuais.append(linha)
        }

        return identificarTodos(linhasAtuais)
    }
    
    // MARK: - Métodos auxiliares
    private static func capturar(
        _ indice: Int,
        de resultado: NSTextCheckingResult,
        no texto: String
    ) -> String? {

        return UtilitarioValoresPDF.capturar(
            indice,
            de: resultado,
            no: texto
        )
    }

    private static func converterValor(
        _ texto: String
    ) -> Decimal? {

        return UtilitarioValoresPDF.converterValor(texto)
    }

}
