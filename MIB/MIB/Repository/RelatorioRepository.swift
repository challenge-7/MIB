//
//  RelatorioRepository.swift
//  MIB
//
//  Created by Gabriel Groppo on 28/11/26.
//

import Foundation
import SwiftData

/// Responsável por gerenciar a persistência dos relatórios financeiros.
///
/// Realiza operações de salvamento, atualização e exclusão
/// utilizando SwiftData, garantindo o tratamento de erros
/// e a reversão das alterações quando uma operação falha.
@MainActor
struct RelatorioRepository {

    /// Exclui um relatório do armazenamento.
    ///
    /// Remove o relatório do contexto e tenta persistir a alteração.
    /// Caso ocorra uma falha durante o salvamento, reverte as alterações
    /// realizadas no contexto.
    ///
    /// - Parameters:
    ///   - relatorio: Relatório que será excluído.
    ///   - contexto: Contexto do SwiftData utilizado na operação.
    ///
    /// - Throws: Erro caso a exclusão não possa ser persistida.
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

    /// Salva um novo relatório no armazenamento.
    ///
    /// Antes de inserir o relatório, verifica se já existe
    /// outro registro com o mesmo mês e ano de referência.
    /// Caso o período esteja disponível, realiza a inserção
    /// e persiste as alterações.
    ///
    /// - Parameters:
    ///   - relatorio: Relatório que será salvo.
    ///   - contexto: Contexto do SwiftData utilizado na operação.
    ///
    /// - Throws: `ErroRelatorioRepository.periodoJaExistente`
    ///   caso já exista um relatório para o período informado,
    ///   ou erro caso a consulta ou o salvamento falhe.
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
    ///
    /// - Parameters:
    ///   - relatorio: Relatório que será atualizado.
    ///   - nome: Novo nome do relatório.
    ///   - mesReferencia: Novo mês de referência.
    ///   - anoReferencia: Novo ano de referência.
    ///   - periodoProvisorio: Indica se o período é provisório.
    ///   - lancamentos: Lista atualizada de lançamentos financeiros.
    ///   - faturasPDF: Lista atualizada de faturas associadas ao relatório.
    ///   - contexto: Contexto do SwiftData utilizado na operação.
    ///
    /// - Throws: Erro caso a atualização não possa ser persistida.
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

/// Define os erros relacionados às operações do repositório de relatórios.
enum ErroRelatorioRepository: LocalizedError {

    /// Indica que já existe um relatório para o mês e ano informados.
    case periodoJaExistente(mes: Int, ano: Int)

    /// Descrição legível do erro para apresentação ao usuário.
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
