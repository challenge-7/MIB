//
//  RelatorioViewModel.swift
//  MIB
//
//  Created by Gabriel Groppo on 28/11/26.
//

import Foundation
import SwiftData
import Combine

@MainActor
final class RelatorioViewModel: ObservableObject {

    @Published var mensagemErro: String?
    @Published private(set) var lancamentos: [LancamentoTemporario] = []
    @Published var anoSelecionado: Int?
    @Published var mesSelecionado: Int?

    var filtroAtivo: Bool {
        anoSelecionado != nil || mesSelecionado != nil
    }

    func carregarLancamentos(_ novosLancamentos: [LancamentoTemporario]) {
        lancamentos = novosLancamentos
    }
    var compras: [LancamentoTemporario] {
        lancamentos.filter {
            $0.tipo == "compra"
        }
    }

    var encargos: [LancamentoTemporario] {
        lancamentos.filter {
            $0.tipo == "encargo"
        }
    }
    
    var estornos: [LancamentoTemporario] {
        lancamentos.filter {
            $0.tipo == "estorno"
        }
    }
    
    var totalEstornosCentavos: Int {
        estornos.reduce(0) { total, estorno in
            total + abs(estorno.valorCentavos)
        }
    }
    
    var comprasPorCategoria: [String: [LancamentoTemporario]] {

        let lancamentosExibidos = lancamentos.filter {
            $0.tipo == "compra" || $0.tipo == "estorno"
        }

        return Dictionary(grouping: lancamentosExibidos) { lancamento in

            if lancamento.tipo == "estorno" {
                return "Estornos"
            }

            return lancamento.categoria
        }
    }
    
    var totalEncargosCentavos: Int {
        encargos.reduce(0) { total, encargo in
            total + encargo.valorCentavos
        }
    }
    var totalFaturaCentavos: Int {
        lancamentos.reduce(0) { total, lancamento in
            switch lancamento.tipo {
            case "compra", "encargo":
                return total + lancamento.valorCentavos

            case "estorno":
                return total - abs(lancamento.valorCentavos)

            default:
                return total
            }
        }
    }

    private let repository = RelatorioRepository()

    func excluir(
        _ relatorio: Relatorio,
        contexto: ModelContext
    ) -> Bool {

        do {
            try repository.excluir(
                relatorio,
                contexto: contexto
            )

            return true

        } catch {
            mensagemErro = """
            Não foi possível excluir o relatório:
            \(error.localizedDescription)
            """

            return false
        }
    }
    
    // Anos existentes nos relatórios salvos.
    func anosDisponiveis(_ relatorios: [Relatorio]) -> [Int] {
        Set(periodosValidos(relatorios).map(\.anoReferencia))
            .sorted(by: >)
    }

    // Meses existentes nos relatórios (do ano escolhido, se houver).
    func mesesDisponiveis(_ relatorios: [Relatorio]) -> [Int] {
        Set(
            periodosValidos(relatorios)
                .filter { anoSelecionado == nil || $0.anoReferencia == anoSelecionado }
                .map(\.mesReferencia)
        )
        .sorted()
    }

    func nomeMes(_ numero: Int) -> String {
        let formatador = DateFormatter()
        formatador.locale = Locale(identifier: "pt_BR")
        return formatador.monthSymbols[numero - 1].capitalized
    }

    private func periodosValidos(_ relatorios: [Relatorio]) -> [Relatorio] {
        relatorios.filter {
            (1...12).contains($0.mesReferencia) && $0.anoReferencia > 0
        }
    }

    private func aplicarFiltro(_ relatorios: [Relatorio]) -> [Relatorio] {
        periodosValidos(relatorios).filter {
            (anoSelecionado == nil || $0.anoReferencia == anoSelecionado)
                && (mesSelecionado == nil || $0.mesReferencia == mesSelecionado)
        }
    }
    
    func agruparHistorico(_ relatorios: [Relatorio]) -> [AnoHistorico] {

        // Considera apenas relatórios com período válido.
        let relatoriosValidos = aplicarFiltro(relatorios)
        
        // Agrupa os relatórios pelo ano de referência.
        let gruposPorAno = Dictionary(grouping: relatoriosValidos) {
            $0.anoReferencia
        }

        return gruposPorAno.keys.sorted(by: >).map { ano in

            let relatoriosDoAno = gruposPorAno[ano] ?? []

            // Agrupa os relatórios pelo mês de referência.
            let gruposPorMes = Dictionary(grouping: relatoriosDoAno) {
                $0.mesReferencia
            }

            let meses = gruposPorMes.keys.sorted(by: >).map { numeroMes in

                let relatoriosDoMes = gruposPorMes[numeroMes] ?? []

                let formatador = DateFormatter()
                formatador.locale = Locale(identifier: "pt_BR")

                let nomeMes = formatador.monthSymbols[numeroMes - 1]
                    .capitalized

                // Calcula o total financeiro do mês.
                let totalCentavos = relatoriosDoMes.reduce(0) { total, relatorio in

                    total + relatorio.lancamentos.reduce(0) { subtotal, lancamento in

                        switch lancamento.tipo {

                        case "compra", "encargo":
                            return subtotal + lancamento.valorCentavos

                        case "estorno":
                            return subtotal - abs(lancamento.valorCentavos)

                        default:
                            return subtotal
                        }
                    }
                }

                return MesHistorico(
                    numero: numeroMes,
                    nome: nomeMes,
                    quantidade: relatoriosDoMes.reduce(0) { total, relatorio in
                        total + relatorio.faturasPDF.count
                    },
                    valorTotalCentavos: totalCentavos
                )
            }

            return AnoHistorico(
                ano: ano,
                meses: meses
            )
        }
    }
}
struct MesHistorico: Identifiable {
    let numero: Int
    let nome: String
    let quantidade: Int
    let valorTotalCentavos: Int

    var id: Int { numero }
}

struct AnoHistorico: Identifiable {
    let ano: Int
    let meses: [MesHistorico]

    var id: Int { ano }
}
