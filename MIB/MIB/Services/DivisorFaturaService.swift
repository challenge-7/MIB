//
//  DivisorFaturaService.swift
//  MIB
//
//  Created by Gabriel Groppo on 27/11/26.
//

import Foundation

/// Serviço responsável por dividir, organizar e preparar textos extraídos de faturas.
///
/// O `DivisorFaturaService` disponibiliza métodos para separar textos extensos
/// em blocos menores, agrupar linhas pertencentes à mesma transação,
/// identificar o valor do IOF internacional e organizar grupos de transações
/// em lotes.
///
/// Essas operações permitem estruturar o conteúdo extraído das faturas,
/// facilitando seu processamento e análise posterior.
struct DivisorFaturaService {

    /// Divide um texto extenso em blocos menores, respeitando um limite de caracteres.
    ///
    /// O método separa o texto por linhas e adiciona cada linha ao bloco atual
    /// enquanto o limite de caracteres não for ultrapassado.
    ///
    /// Quando uma nova linha excede o limite, o bloco atual é armazenado
    /// e um novo bloco é iniciado.
    ///
    /// - Parameters:
    ///   - texto: Conteúdo textual que será dividido.
    ///   - limiteCaracteres: Quantidade máxima de caracteres desejada por bloco.
    ///     O valor padrão é `1800`.
    ///
    /// - Returns: Uma lista de strings contendo os blocos de texto gerados.
    ///
    /// - Important: O método preserva as linhas completas. Caso uma única
    ///   linha ultrapasse o limite definido, ela poderá formar um bloco
    ///   maior que o limite estabelecido.
    func dividirTexto(
        _ texto: String,
        limiteCaracteres: Int = 1800
    ) -> [String] {

        guard limiteCaracteres > 0 else {
            return []
        }

        let linhas = texto.components(separatedBy: .newlines)

        var blocos: [String] = []
        var blocoAtual = ""

        for linha in linhas {

            let novaLinha = blocoAtual.isEmpty
                ? linha
                : "\n" + linha

            if blocoAtual.count + novaLinha.count > limiteCaracteres,
               !blocoAtual.isEmpty {

                blocos.append(blocoAtual)
                blocoAtual = linha

            } else {
                blocoAtual += novaLinha
            }
        }

        if !blocoAtual.trimmingCharacters(
            in: .whitespacesAndNewlines
        ).isEmpty {

            blocos.append(blocoAtual)
        }

        return blocos
    }

    /// Agrupa linhas de texto que pertencem à mesma transação financeira.
    ///
    /// O método percorre as linhas do texto procurando datas no formato
    /// `dd/MM` ou `dd/MM/yyyy`, utilizadas como identificadores do início
    /// de uma nova transação.
    ///
    /// Durante a organização:
    ///
    /// 1. Remove linhas vazias e linhas contendo apenas `.` ou `1`.
    /// 2. Identifica o início de uma transação por meio de uma expressão regular
    ///    que reconhece datas.
    /// 3. Finaliza o grupo anterior quando uma nova data é encontrada.
    /// 4. Mantém linhas complementares vinculadas ao grupo atual.
    /// 5. Identifica marcadores de outras seções da fatura e finaliza
    ///    o grupo atual quando um deles é encontrado.
    ///
    /// Os marcadores são analisados sem distinção entre letras maiúsculas,
    /// minúsculas ou caracteres acentuados.
    ///
    /// - Parameter texto: Conteúdo textual da fatura que será organizado
    ///   em transações.
    ///
    /// - Returns: Uma lista de strings, cada uma contendo as linhas
    ///   agrupadas de uma transação.
    ///
    /// - Important: Linhas anteriores à primeira data identificada são
    ///   ignoradas. Os marcadores de seção também não são adicionados
    ///   aos grupos retornados.
    func agruparLinhasPorTransacao(
        _ texto: String
    ) -> [String] {

        let linhas = texto.components(separatedBy: .newlines)

        var grupos: [String] = []
        var grupoAtual: [String] = []

        for linha in linhas {

            let linhaLimpa = linha.trimmingCharacters(
                in: .whitespacesAndNewlines
            )

            guard !linhaLimpa.isEmpty,
                  linhaLimpa != ".",
                  linhaLimpa != "1" else {
                continue
            }

            let iniciaComData = linhaLimpa.range(
                of: #"^\d{2}/\d{2}(?:/\d{4})?\s+"#,
                options: .regularExpression
            ) != nil

            if iniciaComData {

                if !grupoAtual.isEmpty {
                    grupos.append(
                        grupoAtual.joined(separator: "\n")
                    )
                }

                grupoAtual = [linhaLimpa]

            } else if !grupoAtual.isEmpty {

                let texto = linhaLimpa.folding(
                    options: [.diacriticInsensitive, .caseInsensitive],
                    locale: Locale(identifier: "pt_BR")
                )

                let marcadores = [
                    "lancamentos no cartao",
                    "lancamentos internacionais",
                    "lancamentos: compras e saques",
                    "total dos pagamentos",
                    "total transacoes inter.",
                    "total dos lancamentos atuais",
                    "continua...",
                    "data estabelecimento"
                ]

                let inicioDeOutraSecao = marcadores.contains {
                    texto.hasPrefix($0)
                }

                if inicioDeOutraSecao {

                    grupos.append(
                        grupoAtual.joined(separator: "\n")
                    )

                    grupoAtual = []

                } else {
                    grupoAtual.append(linhaLimpa)
                }
            }
        }

        if !grupoAtual.isEmpty {
            grupos.append(
                grupoAtual.joined(separator: "\n")
            )
        }

        return grupos
    }

    /// Extrai o valor do IOF internacional presente no texto da fatura.
    ///
    /// O método procura uma linha que contenha a expressão `repasse de iof`,
    /// desconsiderando diferenças entre letras maiúsculas, minúsculas
    /// e caracteres acentuados.
    ///
    /// Após localizar essa expressão, verifica a linha imediatamente seguinte
    /// para identificar um valor monetário que corresponda ao formato
    /// definido pela expressão regular utilizada no método.
    ///
    /// - Parameter texto: Conteúdo textual da fatura utilizado na busca
    ///   pelo valor do IOF internacional.
    ///
    /// - Returns: Uma string contendo o valor identificado ou `nil`
    ///   quando a descrição não é encontrada, não existe uma próxima linha
    ///   ou o valor não corresponde ao formato esperado.
    ///
    /// - Important: O método retorna o valor como `String`, sem convertê-lo
    ///   para `Decimal` ou realizar cálculos financeiros.
    func extrairIOFInternacional(
        _ texto: String
    ) -> String? {

        let linhas = texto.components(
            separatedBy: .newlines
        )

        for (indice, linha) in linhas.enumerated() {

            let linhaNormalizada = linha.folding(
                options: [.caseInsensitive, .diacriticInsensitive],
                locale: Locale(identifier: "pt_BR")
            )

            if linhaNormalizada.contains("repasse de iof") {

                let proximoIndice = indice + 1

                guard proximoIndice < linhas.count else {
                    return nil
                }

                let valor = linhas[proximoIndice]
                    .trimmingCharacters(in: .whitespacesAndNewlines)

                let formatoMonetario = #"^\d{1,3}(?:\\.\d{3})\*,\d{2}$"#

                guard valor.range(
                    of: formatoMonetario,
                    options: .regularExpression
                ) != nil else {
                    return nil
                }

                return valor
            }
        }

        return nil
    }

    /// Agrupa transações em lotes menores, respeitando um limite de caracteres.
    ///
    /// O método percorre os grupos de transações recebidos e os organiza
    /// em lotes, adicionando uma separação entre os grupos.
    ///
    /// Quando a inclusão de um novo grupo ultrapassa o limite definido,
    /// o lote atual é armazenado e um novo lote é iniciado.
    ///
    /// - Parameters:
    ///   - grupos: Lista de textos contendo grupos de transações previamente
    ///     organizados.
    ///   - limiteCaracteres: Quantidade máxima de caracteres desejada por lote.
    ///     O valor padrão é `1500`.
    ///
    /// - Returns: Uma lista de strings contendo os lotes de transações gerados.
    ///
    /// - Important: Os grupos são mantidos inteiros durante a divisão.
    ///   Portanto, um grupo individual que ultrapasse o limite poderá
    ///   formar um lote maior que o tamanho estabelecido.
    func criarLotes(
        grupos: [String],
        limiteCaracteres: Int = 1500
    ) -> [String] {

        guard limiteCaracteres > 0 else {
            return []
        }

        var lotes: [String] = []
        var loteAtual = ""

        for grupo in grupos {

            let separador = loteAtual.isEmpty ? "" : "\n\n"

            let tamanhoNovo = loteAtual.count
                + separador.count
                + grupo.count

            if tamanhoNovo > limiteCaracteres,
               !loteAtual.isEmpty {

                lotes.append(loteAtual)
                loteAtual = grupo

            } else {
                loteAtual += separador + grupo
            }
        }

        if !loteAtual.isEmpty {
            lotes.append(loteAtual)
        }

        return lotes
    }
}
