//
//  RelatorioRepository.swift
//  MIB
//
//  Created by Gabriel Groppo on 28/11/26.
//

import Foundation
import SwiftData

@MainActor
struct RelatorioRepository {

    func excluir(
        _ relatorio: Relatorio,
        contexto: ModelContext
    ) throws {

        contexto.delete(relatorio)

        do {
            try contexto.save()
        } catch {
            contexto.rollback()
            throw error
        }
    }
    
    func salvar(
        _ relatorio: Relatorio,
        contexto: ModelContext
    ) throws {

        contexto.insert(relatorio)

        do {
            try contexto.save()
        } catch {
            contexto.rollback()
            throw error
        }
    }
    
    func atualizar(
        _ relatorio: Relatorio,
        nome: String,
        lancamentos: [Lancamento],
        faturasPDF: [FaturaPDF],
        contexto: ModelContext
    ) throws {

        // Guarda os registros antigos para substituição.
        let lancamentosAntigos = Array(relatorio.lancamentos)
        let faturasAntigas = Array(relatorio.faturasPDF)

        // Atualiza os dados do relatório existente.
        relatorio.nome = nome
        relatorio.lancamentos = lancamentos
        relatorio.faturasPDF = faturasPDF

        // Remove os registros antigos do contexto.
        for lancamento in lancamentosAntigos {
            contexto.delete(lancamento)
        }

        for fatura in faturasAntigas {
            contexto.delete(fatura)
        }

        do {
            try contexto.save()
        } catch {
            contexto.rollback()
            throw error
        }
    }

}
