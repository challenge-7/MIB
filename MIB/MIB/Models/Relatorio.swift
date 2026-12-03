//
//  Relatorio.swift
//  MIB
//
//  Created by Gabriel Groppo on 25/11/26.
//

import Foundation
import SwiftData

@Model
final class Relatorio {

    var nome: String
    var dataCriacao: Date
    var mesReferencia: Int = 0
    var anoReferencia: Int = 0
    var periodoProvisorio: Bool = false

    @Relationship(deleteRule: .cascade)
    var lancamentos: [Lancamento] = []
    
    @Relationship(deleteRule: .cascade)
    var faturasPDF: [FaturaPDF] = []
    
    init(
        nome: String,
        dataCriacao: Date = .now,
        lancamentos: [Lancamento] = [],
        faturasPDF: [FaturaPDF] = []
    ) {
        self.nome = nome
        self.dataCriacao = dataCriacao
        self.lancamentos = lancamentos
        self.faturasPDF = faturasPDF
    }

}
