//
//  FaturaPDF.swift
//  MIB
//
//  Created by Gabriel Groppo on 30/11/26.
//

import Foundation
import SwiftData

@Model
final class FaturaPDF {

    @Attribute(.unique)
    var id: UUID

    var nomeArquivo: String

    var dadosPDF: Data

    var dataImportacao: Date
    
    var banco: String = "Não identificado"

    init(
        id: UUID = UUID(),
        nomeArquivo: String,
        dadosPDF: Data,
        dataImportacao: Date = .now
    ) {
        self.id = id
        self.nomeArquivo = nomeArquivo
        self.dadosPDF = dadosPDF
        self.dataImportacao = dataImportacao
    }
}
