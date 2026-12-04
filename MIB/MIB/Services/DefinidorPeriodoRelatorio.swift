//
//  DefinidorPeriodoRelatorio.swift
//  MIB
//
//  Created by Gabriel Groppo on 03/12/26.
//

import Foundation

/// Representa o período definido para um relatório financeiro.
///
/// O período pode ter sido identificado nas faturas
/// ou atribuído provisoriamente.
struct PeriodoRelatorioDefinido {

    let mes: Int
    let ano: Int
    let provisorio: Bool
}

/// Define o período de referência de um relatório.
///
/// Considera os períodos identificados nos PDFs,
/// verifica divergências e preserva o período
/// original quando o relatório está sendo editado.
@MainActor
enum DefinidorPeriodoRelatorio {

    /// Determina o mês e o ano de referência do relatório.
    ///
    /// - Parameters:
    ///   - processamentos: Resultados das faturas analisadas.
    ///   - relatorioEmEdicao: Relatório existente, quando aplicável.
    ///
    /// - Returns: Período definido e indicação de origem provisória.
    ///
    /// - Throws: `ErroRelatorio.periodosDivergentes`
    ///   quando existem períodos incompatíveis.
    static func definir(
        processamentos: [ResultadoProcessamentoFatura],
        relatorioEmEdicao: Relatorio?
    ) throws -> PeriodoRelatorioDefinido {

        let periodosIdentificados = processamentos.compactMap {
            $0.periodoIdentificado
        }

        // Verifica se os PDFs possuem períodos diferentes.
        let periodosDistintos = Set(
            periodosIdentificados.map {
                "\($0.ano)-\($0.mes)"
            }
        )

        guard periodosDistintos.count <= 1 else {
            throw ErroRelatorio.periodosDivergentes
        }

        // Define o período provisório com base na data atual.
        let calendario = Calendar.current
        let dataAtual = Date.now

        var mes = calendario.component(.month, from: dataAtual)
        var ano = calendario.component(.year, from: dataAtual)

        var provisorio = true

        // Utiliza o período identificado no PDF, quando disponível.
        if let periodo = periodosIdentificados.first {

            mes = periodo.mes
            ano = periodo.ano

            provisorio =
                periodosIdentificados.count != processamentos.count
        }

        // Preserva o período original durante a edição.
        if let relatorioEmEdicao,
           (1...12).contains(relatorioEmEdicao.mesReferencia),
           relatorioEmEdicao.anoReferencia > 0 {

            if let periodo = periodosIdentificados.first,
               (periodo.mes != relatorioEmEdicao.mesReferencia ||
                periodo.ano != relatorioEmEdicao.anoReferencia) {

                throw ErroRelatorio.periodosDivergentes
            }

            mes = relatorioEmEdicao.mesReferencia
            ano = relatorioEmEdicao.anoReferencia

            provisorio =
                relatorioEmEdicao.periodoProvisorio ||
                periodosIdentificados.count != processamentos.count
        }

        return PeriodoRelatorioDefinido(
            mes: mes,
            ano: ano,
            provisorio: provisorio
        )
    }
}
