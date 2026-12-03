//
//  ConversorMonetario.swift
//  MIB
//
//  Created by Gabriel Groppo on 25/11/26.
//


import Foundation

/// Serviço responsável por converter valores monetários textuais em centavos.
///
/// O `ConversorMonetario` realiza a normalização e validação de valores
/// financeiros extraídos das faturas, convertendo suas representações
/// textuais para números inteiros que representam centavos.
///
/// O processamento considera a remoção de símbolos monetários,
/// espaços convencionais e espaços não separáveis, além da validação
/// do formato numérico antes da conversão.
///
/// A utilização de centavos permite representar valores financeiros
/// por meio de números inteiros, evitando operações diretas com
/// representações decimais em determinadas etapas do processamento.
struct ConversorMonetario {

    /// Converte uma representação textual de valor monetário para centavos.
    ///
    /// O método recebe um valor financeiro em formato textual,
    /// realiza sua normalização e verifica se o conteúdo corresponde
    /// ao formato monetário definido pela expressão regular.
    ///
    /// O processamento segue estas etapas:
    ///
    /// 1. Remove o símbolo monetário `R$`.
    /// 2. Remove espaços convencionais e espaços não separáveis.
    /// 3. Remove espaços em branco excedentes nas extremidades.
    /// 4. Valida o formato do valor utilizando a expressão regular definida.
    /// 5. Remove os pontos utilizados como separadores de milhares.
    /// 6. Substitui a vírgula decimal por um ponto.
    /// 7. Converte o valor normalizado para `Decimal`.
    /// 8. Multiplica o valor por 100 para obter sua representação em centavos.
    /// 9. Verifica se o resultado pode ser representado como um número inteiro
    ///    dentro dos limites aceitos.
    ///
    /// - Parameter texto: Representação textual do valor monetário
    ///   que será normalizada, validada e convertida.
    ///
    /// - Returns: Valor financeiro convertido para um número inteiro
    ///   de centavos ou `nil` quando o conteúdo não corresponde ao formato
    ///   esperado ou não pode ser representado exatamente como um inteiro.
    ///
    /// - Important: A validação do formato e a ordem das operações
    ///   de normalização fazem parte do comportamento atual do método.
    ///   Valores inválidos, não numéricos ou fora do intervalo
    ///   representável são rejeitados.
    static func converterParaCentavos(_ texto: String) -> Int? {

        let valorLimpo = texto
            .replacingOccurrences(of: "R$", with: "")
            .replacingOccurrences(of: " ", with: "")
            .replacingOccurrences(of: "\u{00A0}", with: "")
            .trimmingCharacters(in: .whitespacesAndNewlines)

        let formato = #"^-?(?:\d{1,3}(?:\.\d{3})+|\d+),\d{2}$"#

        guard valorLimpo.range(
            of: formato,
            options: .regularExpression
        ) != nil else {
            return nil
        }

        let valorNormalizado = valorLimpo
            .replacingOccurrences(of: ".", with: "")
            .replacingOccurrences(of: ",", with: ".")

        guard let valor = Decimal(
            string: valorNormalizado,
            locale: Locale(identifier: "en_US_POSIX")
        ) else {
            return nil
        }

        let numero = NSDecimalNumber(decimal: valor * 100)

        let inteiro = numero.int64Value

        guard numero != .notANumber,
              numero == NSDecimalNumber(value: inteiro),
              inteiro != Int64.min else {
            return nil
        }

        return Int(exactly: inteiro)
    }
}
