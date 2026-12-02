//
//  ArmazenamentoPDFService.swift
//  MIB
//
//  Created by Gabriel Groppo on 30/11/26.
//
import Foundation

enum ArmazenamentoPDFService {

    static func lerDadosPDF(de urlOriginal: URL) throws -> Data {

        let acessoLiberado = urlOriginal
            .startAccessingSecurityScopedResource()

        defer {
            if acessoLiberado {
                urlOriginal.stopAccessingSecurityScopedResource()
            }
        }

        return try Data(contentsOf: urlOriginal)
    }
}
