//
//  SegmentadorLancamentosService.swift
//  MIB
//
//  Created by Gabriel Groppo on 27/11/26.
//

import Foundation

/// Representa um lançamento financeiro identificado nas linhas de uma fatura.
///
/// A estrutura armazena as principais informações extraídas de uma
/// movimentação financeira, permitindo identificar sua origem no documento,
/// sua data, descrição e valor.
///
/// É utilizada pelos métodos do `SegmentadorLancamentos` para representar
/// compras, pagamentos, estornos e outros lançamentos encontrados na fatura.
///
/// - Properties:
///   - pagina: Índice da página em que o lançamento foi identificado.
///   - data: Data associada ao lançamento, representada por uma string.
///   - descricao: Descrição textual do estabelecimento ou da movimentação.
///   - valor: Valor financeiro identificado, representado por `Decimal`.
struct CandidatoLancamento {

    /// Índice da página do PDF em que o lançamento foi identificado.
    let pagina: Int

    /// Data associada ao lançamento financeiro.
    ///
    /// É armazenada como `String`, utilizando o formato reconhecido
    /// durante a identificação do lançamento.
    let data: String

    /// Descrição textual do estabelecimento ou da movimentação financeira.
    let descricao: String

    /// Valor financeiro extraído do lançamento.
    ///
    /// O valor é representado por `Decimal` para trabalhar
    /// com informações monetárias.
    let valor: Decimal

}

/// Serviço responsável por identificar e segmentar lançamentos financeiros de uma fatura.
///
/// O `SegmentadorLancamentos` analisa as linhas reconstruídas de um documento
/// para localizar movimentações financeiras e separar os lançamentos
/// pertencentes à fatura atual daqueles referentes a parcelas futuras.
///
/// A identificação utiliza expressões regulares para reconhecer diferentes
/// formatos de datas, descrições e valores monetários.
///
/// O serviço contempla três formatos de identificação:
///
/// - Datas numéricas no formato `dd/MM`, com possibilidade de ano.
/// - Datas com mês abreviado, como `02 JAN`.
/// - Datas por extenso, como `02 DE JAN. 2026`.
///
/// Também disponibiliza métodos específicos para identificar todos
/// os lançamentos, separar períodos financeiros e utilizar operações
/// auxiliares de captura e conversão de valores.
enum SegmentadorLancamentos {

    // MARK: - Identificação de lançamentos

    /// Identifica lançamentos financeiros que utilizam datas em formato numérico.
    ///
    /// O método percorre as linhas recebidas procurando movimentações
    /// que correspondam ao padrão de data, descrição e valor monetário.
    ///
    /// O formato de identificação considera:
    ///
    /// 1. Data no formato `dd/MM`.
    /// 2. Possibilidade de apresentação do ano no formato `yyyy`.
    /// 3. Descrição textual do estabelecimento ou da movimentação.
    /// 4. Valor monetário com possibilidade de sinal negativo.
    ///
    /// Após localizar uma correspondência, o método captura os dados
    /// utilizando a função auxiliar `capturar` e converte o valor
    /// monetário para `Decimal`.
    ///
    /// Linhas que não correspondem ao padrão esperado são ignoradas.
    ///
    /// Também existe uma validação para impedir que descrições contendo
    /// exclusivamente `R$` sejam interpretadas como lançamentos financeiros.
    ///
    /// - Parameter linhas: Linhas reconstruídas da fatura que serão analisadas.
    ///
    /// - Returns: Uma lista de objetos `CandidatoLancamento` contendo
    ///   os lançamentos identificados. Retorna uma lista vazia
    ///   quando não existem correspondências válidas.
    ///
    /// - Important: O método identifica somente o formato numérico
    ///   definido pela expressão regular utilizada nesta implementação.
    static func identificar(
        _ linhas: [LinhaPagina]
    ) -> [CandidatoLancamento] {

        
        let padrao = #"^(\d{2}/\d{2})(?:/\d{4})?\s+(?!\d{2}/\d{2}(?:/\d{4})?\b)(.+?)\s+(?:R\$\s*)?(-?(?:\d{1,3}(?:\.\d{3})*|\d+),\d{2})$"#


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

    /// Identifica lançamentos financeiros que apresentam o mês abreviado na data.
    ///
    /// O método reconhece datas compostas por dia numérico e abreviação
    /// do mês em português, como `02 JAN`, `15 FEV` e `30 NOV`.
    ///
    /// A implementação utiliza um dicionário para relacionar as abreviações
    /// dos meses aos seus respectivos valores numéricos.
    ///
    /// O padrão também permite a presença de determinados marcadores
    /// gráficos e informações de ano antes da descrição do estabelecimento.
    ///
    /// Durante a identificação:
    ///
    /// 1. Analisa cada linha recebida.
    /// 2. Procura uma data composta por dia e mês abreviado.
    /// 3. Identifica a descrição do lançamento.
    /// 4. Captura o valor monetário, considerando os sinais reconhecidos
    ///    pela expressão regular.
    /// 5. Converte a abreviação do mês para seu número correspondente.
    /// 6. Padroniza a data no formato `dd/MM`.
    /// 7. Converte o valor monetário para `Decimal`.
    ///
    /// - Parameter linhas: Linhas reconstruídas da fatura que serão analisadas.
    ///
    /// - Returns: Uma lista de objetos `CandidatoLancamento` contendo
    ///   os lançamentos identificados com meses abreviados.
    ///
    /// - Important: O ano presente no padrão opcional não é armazenado
    ///   no candidato. A data retornada é normalizada para `dd/MM`.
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

    /// Identifica lançamentos financeiros que apresentam a data com o mês por extenso.
    ///
    /// O método reconhece datas organizadas com o dia numérico,
    /// a expressão `DE`, a abreviação do mês e o ano.
    ///
    /// Um exemplo do formato considerado é `02 DE JAN. 2026`.
    ///
    /// Após a identificação da data, o método extrai a descrição
    /// e o valor monetário associado ao lançamento.
    ///
    /// Durante o processamento:
    ///
    /// 1. Reconhece o dia e o mês abreviado.
    /// 2. Consulta o dicionário de meses para identificar seu número.
    /// 3. Captura a descrição do estabelecimento.
    /// 4. Extrai o valor monetário presente na linha.
    /// 5. Remove o sinal de adição quando presente no texto capturado.
    /// 6. Converte o valor para `Decimal`.
    /// 7. Normaliza a data para o formato `dd/MM`.
    ///
    /// - Parameter linhas: Linhas reconstruídas da fatura que serão analisadas.
    ///
    /// - Returns: Uma lista de objetos `CandidatoLancamento` contendo
    ///   os lançamentos identificados nesse formato de data.
    ///
    /// - Important: O ano reconhecido pela expressão regular não é
    ///   armazenado no resultado. A data é retornada no formato `dd/MM`.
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

    /// Identifica lançamentos utilizando todos os formatos de data disponíveis.
    ///
    /// O método executa os três métodos de identificação e reúne
    /// os resultados em uma única lista.
    ///
    /// São considerados:
    ///
    /// 1. Lançamentos com datas numéricas por meio de `identificar`.
    /// 2. Lançamentos com meses abreviados por meio de
    ///    `identificarComMesAbreviado`.
    /// 3. Lançamentos com datas por extenso por meio de
    ///    `identificarComDataPorExtenso`.
    ///
    /// - Parameter linhas: Linhas reconstruídas da fatura que serão analisadas.
    ///
    /// - Returns: Uma lista contendo os candidatos encontrados
    ///   pelos três métodos de identificação.
    ///
    /// - Important: Os resultados são concatenados na ordem de execução
    ///   dos métodos. Não é realizada uma verificação adicional
    ///   de duplicidade entre os candidatos encontrados.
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

    /// Identifica as parcelas futuras presentes nas linhas da fatura.
    ///
    /// O método procura a seção que contém simultaneamente
    /// os indicadores `COMPRAS PARCELADAS` e `PROXIMAS FATURAS`.
    ///
    /// Após identificar o início dessa seção, passa a armazenar
    /// as linhas seguintes como possíveis parcelas futuras.
    ///
    /// A coleta é encerrada quando encontra o indicador
    /// `LIMITES DE CREDITO`.
    ///
    /// Ao finalizar a separação, as linhas armazenadas são encaminhadas
    /// para o método `identificar`, responsável por extrair os candidatos.
    ///
    /// - Parameter linhas: Linhas reconstruídas da fatura que serão analisadas.
    ///
    /// - Returns: Uma lista de objetos `CandidatoLancamento`
    ///   identificados na seção de parcelas futuras.
    ///
    /// - Important: A identificação dos candidatos utiliza o método
    ///   `identificar`, que reconhece exclusivamente o formato numérico
    ///   definido por sua expressão regular.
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

    /// Identifica os lançamentos financeiros pertencentes à fatura atual.
    ///
    /// O método percorre as linhas recebidas para separar os lançamentos
    /// atuais das informações pertencentes à seção de parcelas futuras.
    ///
    /// A identificação utiliza os mesmos indicadores de separação
    /// empregados pelo método `identificarParcelasFuturas`.
    ///
    /// Durante o processamento:
    ///
    /// 1. Analisa as linhas normalizadas.
    /// 2. Identifica o início da seção de próximas faturas.
    /// 3. Ignora as linhas pertencentes às parcelas futuras.
    /// 4. Encerra a separação quando encontra `LIMITES DE CREDITO`.
    /// 5. Reúne as linhas pertencentes à fatura atual.
    /// 6. Encaminha essas linhas para `identificarTodos`.
    ///
    /// - Parameter linhas: Linhas reconstruídas da fatura que serão analisadas.
    ///
    /// - Returns: Uma lista de objetos `CandidatoLancamento`
    ///   contendo os lançamentos identificados como pertencentes
    ///   à fatura atual.
    ///
    /// - Important: A identificação final utiliza os três formatos
    ///   de data disponibilizados pelo método `identificarTodos`.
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

    /// Captura um grupo específico de uma correspondência de expressão regular.
    ///
    /// O método delega a extração do conteúdo ao `UtilitarioValoresPDF`,
    /// centralizando a operação de captura dos grupos identificados
    /// durante a análise das linhas da fatura.
    ///
    /// - Parameters:
    ///   - indice: Número do grupo que será capturado na expressão regular.
    ///   - resultado: Resultado da correspondência fornecido por
    ///     `NSTextCheckingResult`.
    ///   - texto: Texto original utilizado na análise da expressão regular.
    ///
    /// - Returns: O conteúdo textual do grupo solicitado ou `nil`
    ///   quando não for possível realizar a captura.
    ///
    /// - Note: Este método é privado e utilizado internamente
    ///   pelos métodos de identificação de lançamentos.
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

    /// Converte uma representação textual de valor monetário para Decimal.
    ///
    /// O método delega a conversão ao `UtilitarioValoresPDF`,
    /// mantendo centralizada a interpretação dos valores monetários
    /// encontrados nas descrições das movimentações.
    ///
    /// - Parameter texto: Representação textual do valor monetário
    ///   que será convertida.
    ///
    /// - Returns: Valor convertido para `Decimal` ou `nil`
    ///   quando não for possível realizar a conversão.
    ///
    /// - Note: Este método é privado e utilizado internamente
    ///   pelos métodos de identificação de lançamentos.
    private static func converterValor(
        _ texto: String
    ) -> Decimal? {

        return UtilitarioValoresPDF.converterValor(texto)
    }
}
