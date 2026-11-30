//
//  IdentificadorTotaisService.swift
//  MIB
//
//  Created by Gabriel Groppo on 30/11/26.
//

import Foundation

enum IdentificadorTotais {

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
            let valorTexto = UtilitarioValoresPDF.capturar(
                1,
                de: resultado,
                no: texto
            ) else {
                continue
            }

            return UtilitarioValoresPDF.converterValor(valorTexto)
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
            let valorTexto = UtilitarioValoresPDF.capturar(
                1,
                de: resultado,
                no: texto
            ),
            let valor = UtilitarioValoresPDF.converterValor(valorTexto) {
                return valor
            }

            if let resultado = regexAlternativo.firstMatch(
                in: texto,
                range: intervalo
            ),
            let valorTexto = UtilitarioValoresPDF.capturar(
                1,
                de: resultado,
                no: texto
            ) {
                totalAlternativo = UtilitarioValoresPDF.converterValor(
                    valorTexto
                )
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
                let valorTexto = UtilitarioValoresPDF.capturar(
                    1,
                    de: resultado,
                    no: proximaLinha
                ),
                let valor = UtilitarioValoresPDF.converterValor(
                    valorTexto
                ) else {
                    continue
                }

                return valor
            }
        }

        return totalAlternativo
    }   
}
