//
//  IdentificadorTotaisService.swift
//  MIB
//
//  Created by Gabriel Groppo on 30/11/26.
//

import Foundation

/// Serviço responsável por identificar valores financeiros presentes nas faturas.
///
/// O `IdentificadorTotais` analisa as linhas extraídas das páginas de uma fatura
/// para localizar informações financeiras importantes, como o valor do IOF
/// internacional e o total declarado do documento.
///
/// A identificação utiliza expressões regulares para reconhecer descrições
/// e formatos monetários, enquanto o `UtilitarioValoresPDF` realiza a captura
/// e a conversão dos valores encontrados para `Decimal`.
enum IdentificadorTotais {

    /// Identifica o valor do IOF internacional presente nas linhas da fatura.
    ///
    /// O método percorre as linhas recebidas procurando a expressão
    /// `REPASSE DE IOF`.
    ///
    /// Após localizar uma linha correspondente, utiliza uma expressão regular
    /// para extrair o valor monetário associado à descrição.
    ///
    /// O valor identificado é capturado pelo `UtilitarioValoresPDF`
    /// e convertido para `Decimal`.
    ///
    /// - Parameter linhas: Linhas extraídas das páginas da fatura,
    ///   representadas por `LinhaPagina`.
    ///
    /// - Returns: Valor do IOF internacional convertido para `Decimal`
    ///   ou `nil` quando nenhuma ocorrência válida é identificada.
    ///
    /// - Important: O método retorna o primeiro valor válido encontrado
    ///   nas linhas analisadas. Caso uma ocorrência não apresente um valor
    ///   reconhecível, a busca continua nas próximas linhas.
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

    /// Identifica o total declarado de uma fatura a partir de suas linhas extraídas.
    ///
    /// O método procura descrições e valores que indiquem o total financeiro
    /// da fatura, utilizando diferentes padrões de identificação.
    ///
    /// A busca considera três possibilidades:
    ///
    /// 1. **Padrões principais:** identifica valores associados a descrições
    ///    como `TOTAL DOS LANCAMENTOS ATUAIS`, `TOTAL DA SUA FATURA`,
    ///    `TOTAL DA FATURA`, `VALOR TOTAL DA FATURA`, `FATURA ATUAL`
    ///    e `SUBTOTAL DE COMPRAS E ESTORNOS`.
    /// 2. **Padrão alternativo:** procura a descrição `TOTAL A PAGAR`
    ///    e armazena o valor identificado como alternativa.
    /// 3. **Padrão de valor inicial:** procura uma linha contendo
    ///    `VALOR TOTAL` e verifica se a linha seguinte apresenta
    ///    um valor monetário iniciado por `R$`.
    ///
    /// Os valores encontrados são extraídos utilizando o
    /// `UtilitarioValoresPDF.capturar` e convertidos para `Decimal`
    /// por meio do `UtilitarioValoresPDF.converterValor`.
    ///
    /// - Parameter linhas: Linhas extraídas das páginas da fatura,
    ///   utilizadas para localizar o total declarado.
    ///
    /// - Returns: Valor total declarado convertido para `Decimal`
    ///   ou `nil` quando nenhum dos padrões de identificação encontra
    ///   um valor válido.
    ///
    /// - Important: Os padrões principais possuem prioridade e retornam
    ///   imediatamente quando encontram um valor válido. Caso não sejam
    ///   encontrados, o método procura o padrão `VALOR TOTAL`.
    ///   Por último, utiliza o valor armazenado pelo padrão alternativo
    ///   `TOTAL A PAGAR`.
    static func identificarTotalDeclarado(
        _ linhas: [LinhaPagina]
    ) -> Decimal? {

        let padraoPrincipal = #"^(?:TOTAL\s+DOS\s+LANCAMENTOS\s+ATUAIS|TOTAL\s+DA\s+SUA\s+FATURA|TOTAL\s+DA\s+FATURA|VALOR\s+TOTAL\s+DA\s+FATURA|FATURA\s+ATUAL|SUBTOTAL\s+DE\s+COMPRAS\s+E\s+ESTORNOS)\s+(?:R\$\s*)?((?:\d{1,3}(?:\.\d{3})*|\d+),\d{2})$"#

        let padraoAlternativo = #"^TOTAL\s+A\s+PAGAR\s+(?:R\$\s*)?((?:\d{1,3}(?:\.\d{3})*|\d+),\d{2})$"#

        let padraoTotalGenerico =
            #"^TOTAL\s+(?:R\$\s*)?((?:\d{1,3}(?:\.\d{3})*|\d+),\d{2})$"#
        
        guard let regexPrincipal = try? NSRegularExpression(
            pattern: padraoPrincipal
        ),
        let regexAlternativo = try? NSRegularExpression(
            pattern: padraoAlternativo
        ),
           let regexTotalGenerico = try? NSRegularExpression(
               pattern: padraoTotalGenerico
            ) else {
            return nil
        }

        var totalAlternativo: Decimal?
        var totalGenerico: Decimal?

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
            
             // Identifica totais apresentados apenas como "TOTAL".
             // Mantém prioridade menor que os padrões específicos.
             if let resultado = regexTotalGenerico.firstMatch(
                 in: texto,
                 range: intervalo
             ),
             let valorTexto = UtilitarioValoresPDF.capturar(
                 1,
                 de: resultado,
                 no: texto
             ) {
                 totalGenerico = UtilitarioValoresPDF.converterValor(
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

        return totalAlternativo ?? totalGenerico
    }
}
