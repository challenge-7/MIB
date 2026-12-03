//
//  UtilitarioValoresPDF.swift
//  MIB
//
//  Created by Gabriel Groppo on 30/11/26.
//

import Foundation

/// Utilitário responsável por capturar e converter valores extraídos de documentos PDF.
///
/// O `UtilitarioValoresPDF` centraliza operações auxiliares utilizadas
/// durante a interpretação das informações financeiras das faturas.
///
/// Disponibiliza métodos para extrair grupos específicos de expressões
/// regulares e converter representações textuais de valores monetários
/// para o tipo `Decimal`.
///
/// É utilizado por outros serviços do MIB para evitar a duplicação
/// de operações de captura e conversão de valores.
enum UtilitarioValoresPDF {

    /// Captura o conteúdo de um grupo específico de uma expressão regular.
    ///
    /// O método utiliza o intervalo correspondente ao grupo informado
    /// em `NSTextCheckingResult` para localizar o trecho equivalente
    /// dentro do texto original.
    ///
    /// Após localizar o intervalo, converte o conteúdo identificado
    /// em uma `String`.
    ///
    /// - Parameters:
    ///   - indice: Índice do grupo da expressão regular que será capturado.
    ///   - resultado: Resultado da correspondência retornado por
    ///     `NSRegularExpression`.
    ///   - texto: Texto original utilizado durante a análise da expressão regular.
    ///
    /// - Returns: Conteúdo textual do grupo identificado ou `nil`
    ///   quando não for possível converter o intervalo encontrado
    ///   para um intervalo válido de `String`.
    static func capturar(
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

    /// Converte uma representação textual de valor monetário para Decimal.
    ///
    /// O método normaliza o texto recebido por meio de substituições
    /// sucessivas para preparar o conteúdo para conversão numérica.
    ///
    /// As operações realizadas são:
    ///
    /// 1. Remove a representação textual de `R$`.
    /// 2. Substitui o sinal de menos Unicode (`−`) pelo hífen (`-`).
    /// 3. Remove os espaços existentes no texto.
    /// 4. Remove os pontos utilizados como separadores de milhares.
    /// 5. Substitui a vírgula decimal por um ponto.
    /// 6. Converte o resultado para `Decimal`, utilizando a configuração
    ///    regional `en_US_POSIX`.
    ///
    /// - Parameter texto: Representação textual do valor monetário
    ///   que será normalizada e convertida.
    ///
    /// - Returns: Valor numérico convertido para `Decimal` ou `nil`
    ///   quando a conversão não puder ser realizada.
    ///
    /// - Important: A ordem das substituições faz parte do comportamento
    ///   atual do método e influencia a interpretação do valor recebido.
    static func converterValor(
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
