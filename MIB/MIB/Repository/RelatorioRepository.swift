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

        // Verifica se já existe um relatório para o mesmo período.
        let mes = relatorio.mesReferencia
        let ano = relatorio.anoReferencia

        let busca = FetchDescriptor<Relatorio>(
            predicate: #Predicate<Relatorio> { existente in
                existente.mesReferencia == mes &&
                existente.anoReferencia == ano
            }
        )

        let relatoriosExistentes = try contexto.fetch(busca)

        guard relatoriosExistentes.isEmpty else {

            throw ErroRelatorioRepository.periodoJaExistente(
                mes: mes,
                ano: ano
            )
        }

        // Salva o relatório somente se o período estiver disponível.
        contexto.insert(relatorio)

        do {
            try contexto.save()

        } catch {
            contexto.rollback()
            throw error
        }
    }

    
    /// Atualiza os dados de um relatório existente.
    ///
    /// Substitui seus lançamentos e PDFs, preservando
    /// a identidade do relatório no SwiftData.
    ///
    /// Todas as alterações são persistidas em uma
    /// única operação de salvamento.
    func atualizar(
        _ relatorio: Relatorio,
        nome: String,
        mesReferencia: Int,
        anoReferencia: Int,
        periodoProvisorio: Bool,
        lancamentos: [Lancamento],
        faturasPDF: [FaturaPDF],
        contexto: ModelContext
    ) throws {

        // Guarda os registros antigos para substituição.
        let lancamentosAntigos = Array(relatorio.lancamentos)
        let faturasAntigas = Array(relatorio.faturasPDF)

        // Atualiza os dados do relatório existente.
        relatorio.nome = nome
        relatorio.mesReferencia = mesReferencia
        relatorio.anoReferencia = anoReferencia
        relatorio.periodoProvisorio = periodoProvisorio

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

enum ErroRelatorioRepository: LocalizedError {

    case periodoJaExistente(mes: Int, ano: Int)

    var errorDescription: String? {

        switch self {

        case .periodoJaExistente(let mes, let ano):

            let formatador = DateFormatter()
            formatador.locale = Locale(identifier: "pt_BR")

            let nomeMes = formatador.monthSymbols[mes - 1]

            return """
            Já existe um relatório para \(nomeMes) de \(ano).
            Para adicionar outras faturas desse período, edite o relatório existente pelo histórico.
            """
        }
    }
}
