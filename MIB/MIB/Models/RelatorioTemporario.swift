//
//  RelatorioTemporario.swift
//  MIB
//
//  Created by Gabriel Groppo on 26/11/26.
//

import Foundation

struct LancamentoTemporario: Identifiable {

    let id: UUID

    var data: String
    var descricao: String
    var valorCentavos: Int
    var tipo: String
    var categoria: String
    var nomeArquivoOrigem: String

    init(
        id: UUID = UUID(),
        data: String,
        descricao: String,
        valorCentavos: Int,
        tipo: String,
        categoria: String,
        nomeArquivoOrigem: String
    ) {
        self.id = id
        self.data = data
        self.descricao = descricao
        self.valorCentavos = valorCentavos
        self.tipo = tipo
        self.categoria = categoria
        self.nomeArquivoOrigem = nomeArquivoOrigem
    }
}

struct RelatorioTemporario {

    var nome: String

    var mesReferencia: Int
    var anoReferencia: Int

    var periodoProvisorio: Bool = false

    var lancamentos: [LancamentoTemporario]

    init(
        nome: String,
        mesReferencia: Int = Calendar.current.component(.month, from: .now),
        anoReferencia: Int = Calendar.current.component(.year, from: .now),
        lancamentos: [LancamentoTemporario]
    ) {
        self.nome = nome
        self.mesReferencia = mesReferencia
        self.anoReferencia = anoReferencia
        self.lancamentos = lancamentos
    }
}
