//
//  FaturaImportada.swift
//  MIB
//
//  Created by Gabriel Groppo on 26/11/26.
//

import Foundation

struct FaturaImportada: Identifiable {

    let id = UUID()

    let nomeArquivo: String

    let textoExtraido: String

    let dadosPDF: Data

    let idFaturaSalva: UUID?
    
    var banco: String = "Não identificado"

    init(
        nomeArquivo: String,
        textoExtraido: String,
        dadosPDF: Data,
        idFaturaSalva: UUID? = nil
    ) {
        self.nomeArquivo = nomeArquivo
        self.textoExtraido = textoExtraido
        self.dadosPDF = dadosPDF
        self.idFaturaSalva = idFaturaSalva
    }
}
