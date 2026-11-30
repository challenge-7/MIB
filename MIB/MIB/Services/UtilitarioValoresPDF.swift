//
//  UtilitarioValoresPDF.swift
//  MIB
//
//  Created by Gabriel Groppo on 30/11/26.
//

import Foundation

enum UtilitarioValoresPDF {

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
