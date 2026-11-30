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

    // MARK: - Classificação das movimentações

    static func identificarTipo(
        do candidato: CandidatoLancamento
    ) -> TipoLancamento {

        let descricao = candidato.descricao.normalizado

        if descricao.contains("ESTORNO") ||
           descricao.contains("REEMBOLSO") ||
           descricao.contains("DEVOLUCAO") {
            return .estorno
        }

        if descricao.contains("PAGAMENTO VIA CONTA") ||
           descricao.contains("PAGAMENTO RECEBIDO") ||
           descricao.contains("PAGAMENTO DE FATURA") ||
           descricao.hasPrefix("PAGAMENTO EM ") {

            return .pagamento
        }
        
        if candidato.valor < .zero {
            return .estorno
        }



        if descricao.contains("IOF") ||
           descricao.contains("JUROS") ||
           descricao.contains("MULTA") ||
           descricao.contains("ROTATIVO") {
            return .encargo
        }

        return .compra
    }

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

    // MARK: - Identificação de valores financeiros

    static func identificarIOFInternacional(
        _ linhas: [LinhaPagina]
    ) -> Decimal? {

        let padrao = #"REPASSE\s+DE\s+IOF.*?(\d{1,3}(?:\.\d{3})*,\d{2}|\d+,\d{2})\s*$"#

        guard let regex = try? NSRegularExpression(
            pattern: padrao
        ) else {
            return nil
        }

        for linha in linhas {

            let texto = linha.texto.normalizado

            guard texto.contains("REPASSE DE IOF") else {
                continue
            }

            let intervalo = NSRange(
                texto.startIndex..<texto.endIndex,
                in: texto
            )

            guard let resultado = regex.firstMatch(
                in: texto,
                range: intervalo
            ),
            let valorTexto = capturar(
                1,
                de: resultado,
                no: texto
            ) else {
                continue
            }

            return converterValor(valorTexto)
        }

        return nil
    }

    
    static func identificarTotalDeclarado(
        _ linhas: [LinhaPagina]
    ) -> Decimal? {

       
        let padraoPrincipal = #"^(?:TOTAL\s+DOS\s+LANCAMENTOS\s+ATUAIS|TOTAL\s+DA\s+SUA\s+FATURA|TOTAL\s+DA\s+FATURA|VALOR\s+TOTAL\s+DA\s+FATURA|FATURA\s+ATUAL|SUBTOTAL\s+DE\s+COMPRAS\s+E\s+ESTORNOS)\s+(?:R\$\s*)?((?:\d{1,3}(?:\.\d{3})*|\d+),\d{2})$"#



        let padraoAlternativo = #"^TOTAL\s+A\s+PAGAR\s+(?:R\$\s*)?((?:\d{1,3}(?:\.\d{3})*|\d+),\d{2})$"#

        guard let regexPrincipal = try? NSRegularExpression(
            pattern: padraoPrincipal
        ),
        let regexAlternativo = try? NSRegularExpression(
            pattern: padraoAlternativo
        ) else {
            return nil
        }

        var totalAlternativo: Decimal?

        for linha in linhas {
            let texto = linha.texto.normalizado
                .trimmingCharacters(in: .whitespacesAndNewlines)

            let intervalo = NSRange(
                texto.startIndex..<texto.endIndex,
                in: texto
            )

            if let resultado = regexPrincipal.firstMatch(
                in: texto,
                range: intervalo
            ),
            let valorTexto = capturar(
                1,
                de: resultado,
                no: texto
            ),
            let valor = converterValor(valorTexto) {
                return valor
            }

            if let resultado = regexAlternativo.firstMatch(
                in: texto,
                range: intervalo
            ),
            let valorTexto = capturar(
                1,
                de: resultado,
                no: texto
            ) {
                totalAlternativo = converterValor(valorTexto)
            }
        }
        
        let padraoValorInicial = #"^R\$\s*((?:\d{1,3}(?:\.\d{3})*|\d+),\d{2})(?=\D|$)"#

        if let regexValor = try? NSRegularExpression(
            pattern: padraoValorInicial
        ) {
            for indice in linhas.indices {

                let titulo = linhas[indice].texto.normalizado
                    .trimmingCharacters(in: .whitespacesAndNewlines)

                guard titulo == "VALOR TOTAL",
                      indice + 1 < linhas.count else {
                    continue
                }

                let proximaLinha = linhas[indice + 1].texto
                    .trimmingCharacters(in: .whitespacesAndNewlines)

                let intervalo = NSRange(
                    proximaLinha.startIndex..<proximaLinha.endIndex,
                    in: proximaLinha
                )

                guard let resultado = regexValor.firstMatch(
                    in: proximaLinha,
                    range: intervalo
                ),
                let valorTexto = capturar(
                    1,
                    de: resultado,
                    no: proximaLinha
                ),
                let valor = converterValor(valorTexto) else {
                    continue
                }

                return valor
            }
        }

        
        return totalAlternativo
    }


    // MARK: - Conciliação financeira

    
    static func calcularTotal(
        candidatos: [CandidatoLancamento],
        iofInternacional: Decimal
    ) -> Decimal {

        var total = iofInternacional

        for candidato in candidatos {

            let tipo = identificarTipo(do: candidato)

            switch tipo {

            case .compra, .encargo:
                total += candidato.valor

            case .estorno:
                let valorAbsoluto = candidato.valor < .zero
                    ? -candidato.valor
                    : candidato.valor

                total -= valorAbsoluto

            case .pagamento:
                continue
            }
        }

        return total
    }

    static func conciliar(
        candidatos: [CandidatoLancamento],
        iofInternacional: Decimal,
        totalDeclarado: Decimal
    ) -> Bool {

        let totalCalculado = calcularTotal(
            candidatos: candidatos,
            iofInternacional: iofInternacional
        )

        return totalCalculado == totalDeclarado
    }


    // MARK: - Métodos auxiliares

    private static func capturar(
        _ indice: Int,
        de resultado: NSTextCheckingResult,
        no texto: String
    ) -> String? {

        guard let intervalo = Range(
            resultado.range(at: indice),
            in: texto
        ) else {
            return nil
        }

        return String(texto[intervalo])
    }

    private static func converterValor(
        _ texto: String
    ) -> Decimal? {

        let valorNormalizado = texto
            .replacingOccurrences(of: "R$", with: "")
            .replacingOccurrences(of: "−", with: "-")
            .replacingOccurrences(of: " ", with: "")
            .replacingOccurrences(of: ".", with: "")
            .replacingOccurrences(of: ",", with: ".")

        return Decimal(
            string: valorNormalizado,
            locale: Locale(identifier: "en_US_POSIX")
        )
    }
}
