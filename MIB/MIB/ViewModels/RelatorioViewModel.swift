//
//  RelatorioViewModel.swift
//  MIB
//
//  Created by Gabriel Groppo on 28/11/26.
//

import Foundation
import SwiftData
import Combine

/// Gerencia os dados e as operações relacionadas à exibição dos relatórios financeiros.
///
/// Responsável por carregar e organizar os lançamentos temporários,
/// calcular valores financeiros, aplicar filtros por ano e mês,
/// agrupar o histórico de relatórios e realizar a exclusão de relatórios salvos.
///
/// Atua como intermediário entre a interface de usuário e o repositório
/// responsável pelo armazenamento dos relatórios.
@MainActor
final class RelatorioViewModel: ObservableObject {

    /// Mensagem de erro apresentada quando ocorre uma falha
    /// durante alguma operação do relatório.
    @Published var mensagemErro: String?

    /// Lista de lançamentos temporários utilizados na exibição
    /// e nos cálculos financeiros do relatório.
    ///
    /// A alteração dessa propriedade é restrita ao próprio ViewModel.
    @Published private(set) var lancamentos: [LancamentoTemporario] = []

    /// Ano selecionado para filtrar os relatórios históricos.
    ///
    /// Quando o valor é `nil`, nenhum filtro por ano é aplicado.
    @Published var anoSelecionado: Int?

    /// Mês selecionado para filtrar os relatórios históricos.
    ///
    /// Quando o valor é `nil`, nenhum filtro por mês é aplicado.
    @Published var mesSelecionado: Int?

    /// Indica se existe algum filtro de período ativo.
    ///
    /// O filtro é considerado ativo quando um ano ou mês
    /// está selecionado.
    var filtroAtivo: Bool {
        anoSelecionado != nil || mesSelecionado != nil
    }

    /// Substitui os lançamentos atualmente carregados no ViewModel.
    ///
    /// - Parameters:
    ///   - novosLancamentos: Lista de lançamentos que será carregada.
    func carregarLancamentos(_ novosLancamentos: [LancamentoTemporario]) {
        lancamentos = novosLancamentos
    }

    /// Retorna os lançamentos classificados como compras.
    ///
    /// - Returns: Lista contendo apenas os lançamentos do tipo compra.
    var compras: [LancamentoTemporario] {
        lancamentos.filter {
            $0.tipo == "compra"
        }
    }

    /// Retorna os lançamentos classificados como encargos.
    ///
    /// - Returns: Lista contendo apenas os lançamentos do tipo encargo.
    var encargos: [LancamentoTemporario] {
        lancamentos.filter {
            $0.tipo == "encargo"
        }
    }

    /// Retorna os lançamentos classificados como estornos.
    ///
    /// - Returns: Lista contendo apenas os lançamentos do tipo estorno.
    var estornos: [LancamentoTemporario] {
        lancamentos.filter {
            $0.tipo == "estorno"
        }
    }

    /// Calcula o valor total dos estornos em centavos.
    ///
    /// Os valores são considerados em módulo para garantir
    /// que o total represente uma quantia positiva.
    ///
    /// - Returns: Soma absoluta dos valores dos estornos em centavos.
    var totalEstornosCentavos: Int {
        estornos.reduce(0) { total, estorno in
            total + abs(estorno.valorCentavos)
        }
    }

    /// Agrupa compras e estornos de acordo com suas categorias.
    ///
    /// Os lançamentos de estorno são agrupados em uma categoria
    /// específica denominada "Estornos", independentemente da
    /// categoria originalmente atribuída.
    ///
    /// - Returns: Dicionário em que cada chave representa uma categoria
    ///   e seu valor contém os lançamentos correspondentes.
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
    
    // MARK: - Adicionado por CO-OP

    /// Prepara os dados consolidados de compras por categoria para exibição em gráficos.
    ///
    /// Considera apenas lançamentos do tipo `"compra"` com valor positivo,
    /// garantindo que estornos ou valores inválidos não distorçam as proporções.
    ///
    /// As categorias são retornadas em ordem decrescente de valor,
    /// com desempate alfabético pelo nome da categoria.
    ///
    /// - Returns: Lista ordenada de `DadoGraficoCategoria` contendo valor em centavos,
    ///   valor em reais, percentual em relação ao total de compras e ícone da categoria.
    var distribuicaoPorCategoria: [DadoGraficoCategoria] {
        let comprasValidas = compras.filter { $0.valorCentavos > 0 }

        let grupos = Dictionary(grouping: comprasValidas) { $0.categoria }

        let totaisPorCategoria: [(categoria: String, valorCentavos: Int)] = grupos.compactMap { categoria, itens in
            let total = itens.reduce(0) { $0 + $1.valorCentavos }
            guard total > 0 else { return nil }
            return (categoria, total)
        }

        let totalGeralCentavos = totaisPorCategoria.reduce(0) { $0 + $1.valorCentavos }
        guard totalGeralCentavos > 0 else { return [] }

        return totaisPorCategoria
            .map { item in
                let percentual = (Double(item.valorCentavos) / Double(totalGeralCentavos)) * 100.0
                return DadoGraficoCategoria(
                    categoria: item.categoria,
                    valorCentavos: item.valorCentavos,
                    percentual: percentual,
                    nomeIcone: IconeCategoria.nome(para: item.categoria)
                )
            }
            .sorted {
                if $0.valorCentavos != $1.valorCentavos {
                    return $0.valorCentavos > $1.valorCentavos
                }
                return $0.categoria < $1.categoria
            }
    }
    
    // MARK: - Adicionado por CO-OP

    /// Calcula o valor total dos encargos em centavos.
    ///
    /// - Returns: Soma dos valores dos lançamentos classificados como encargos.
    var totalEncargosCentavos: Int {
        encargos.reduce(0) { total, encargo in
            total + encargo.valorCentavos
        }
    }

    /// Calcula o valor total da fatura em centavos.
    ///
    /// Compras e encargos são adicionados ao total,
    /// enquanto estornos são subtraídos.
    /// Outros tipos de lançamento não alteram o resultado.
    ///
    /// - Returns: Valor final da fatura em centavos.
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

    /// Repositório responsável pelas operações de persistência dos relatórios.
    private let repository = RelatorioRepository()

    /// Exclui um relatório armazenado utilizando o repositório.
    ///
    /// Caso a exclusão falhe, a mensagem de erro é disponibilizada
    /// pela propriedade `mensagemErro`.
    ///
    /// - Parameters:
    ///   - relatorio: Relatório que será excluído.
    ///   - contexto: Contexto do SwiftData utilizado na operação.
    ///
    /// - Returns: `true` quando a exclusão é concluída com sucesso
    ///   ou `false` quando ocorre algum erro.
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

    /// Obtém os anos disponíveis nos relatórios com períodos válidos.
    ///
    /// Os anos são organizados em ordem decrescente,
    /// sem repetição de valores.
    ///
    /// - Parameters:
    ///   - relatorios: Lista de relatórios utilizados na consulta.
    ///
    /// - Returns: Lista de anos disponíveis, ordenados do mais recente
    ///   para o mais antigo.
    func anosDisponiveis(_ relatorios: [Relatorio]) -> [Int] {
        Set(periodosValidos(relatorios).map(\.anoReferencia))
            .sorted(by: >)
    }

    /// Obtém os meses disponíveis nos relatórios com períodos válidos.
    ///
    /// Quando existe um ano selecionado, considera apenas os meses
    /// pertencentes aos relatórios daquele ano.
    /// Os meses são retornados em ordem crescente, sem repetições.
    ///
    /// - Parameters:
    ///   - relatorios: Lista de relatórios utilizados na consulta.
    ///
    /// - Returns: Lista dos números dos meses disponíveis.
    func mesesDisponiveis(_ relatorios: [Relatorio]) -> [Int] {
        Set(
            periodosValidos(relatorios)
                .filter { anoSelecionado == nil || $0.anoReferencia == anoSelecionado }
                .map(\.mesReferencia)
        )
        .sorted()
    }

    /// Converte o número de um mês em seu respectivo nome.
    ///
    /// Utiliza a localização brasileira (`pt_BR`) para obter
    /// o nome do mês em português.
    ///
    /// - Parameters:
    ///   - numero: Número do mês, de 1 a 12.
    ///
    /// - Returns: Nome do mês com a primeira letra em maiúscula.
    func nomeMes(_ numero: Int) -> String {
        let formatador = DateFormatter()
        formatador.locale = Locale(identifier: "pt_BR")
        return formatador.monthSymbols[numero - 1].capitalized
    }

    /// Filtra relatórios que possuem referências válidas de ano e mês.
    ///
    /// São considerados válidos apenas relatórios cujo mês esteja
    /// entre 1 e 12 e cujo ano seja maior que zero.
    ///
    /// - Parameters:
    ///   - relatorios: Lista de relatórios que será validada.
    ///
    /// - Returns: Lista contendo somente relatórios com períodos válidos.
    private func periodosValidos(_ relatorios: [Relatorio]) -> [Relatorio] {
        relatorios.filter {
            (1...12).contains($0.mesReferencia) && $0.anoReferencia > 0
        }
    }

    /// Aplica os filtros de ano e mês aos relatórios recebidos.
    ///
    /// Antes da aplicação dos filtros selecionados,
    /// remove os relatórios que possuem períodos inválidos.
    /// Quando um dos filtros não está selecionado, considera
    /// todos os valores correspondentes.
    ///
    /// - Parameters:
    ///   - relatorios: Lista de relatórios que será filtrada.
    ///
    /// - Returns: Lista de relatórios válidos que correspondem
    ///   aos filtros selecionados.
    private func aplicarFiltro(_ relatorios: [Relatorio]) -> [Relatorio] {
        periodosValidos(relatorios).filter {
            (anoSelecionado == nil || $0.anoReferencia == anoSelecionado)
                && (mesSelecionado == nil || $0.mesReferencia == mesSelecionado)
        }
    }

    /// Agrupa os relatórios históricos por ano e mês de referência.
    ///
    /// Considera apenas relatórios com períodos válidos e aplica
    /// os filtros de ano e mês atualmente selecionados.
    ///
    /// Para cada mês, calcula a quantidade de arquivos PDF associados
    /// e o valor financeiro total dos lançamentos.
    ///
    /// Compras e encargos são adicionados ao total, enquanto
    /// estornos são subtraídos.
    ///
    /// Os anos e meses são organizados em ordem decrescente.
    ///
    /// - Parameters:
    ///   - relatorios: Lista de relatórios que será organizada no histórico.
    ///
    /// - Returns: Lista de históricos anuais, contendo seus respectivos
    ///   meses, quantidades de faturas e valores totais em centavos.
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

/// Representa um agrupamento mensal do histórico de relatórios.
///
/// Armazena o número e o nome do mês, a quantidade de faturas
/// associadas e o valor financeiro total correspondente.
struct MesHistorico: Identifiable {

    /// Número de identificação do mês, de 1 a 12.
    let numero: Int

    /// Nome do mês correspondente.
    let nome: String

    /// Quantidade de arquivos PDF associados aos relatórios do mês.
    let quantidade: Int

    /// Valor financeiro total do mês, armazenado em centavos.
    let valorTotalCentavos: Int

    /// Identificador único do agrupamento mensal.
    ///
    /// Utiliza o número do mês como identificador.
    var id: Int { numero }
}

/// Representa um agrupamento anual do histórico de relatórios.
///
/// Armazena o ano de referência e a lista de agrupamentos
/// mensais correspondentes.
struct AnoHistorico: Identifiable {

    /// Ano de referência do agrupamento.
    let ano: Int

    /// Lista de agrupamentos mensais pertencentes ao ano.
    let meses: [MesHistorico]

    /// Identificador único do agrupamento anual.
    ///
    /// Utiliza o ano de referência como identificador.
    var id: Int { ano }
}

// MARK: - Adicionado por CO-OP

/// Representa um item consolidado de categoria para exibição em gráficos.
///
/// Armazena o nome da categoria, o valor total em centavos e em reais,
/// o percentual correspondente em relação ao total considerado
/// e o ícone associado à categoria.
struct DadoGraficoCategoria: Identifiable, Equatable {

    /// Nome da categoria financeira.
    let categoria: String

    /// Valor total da categoria em centavos.
    let valorCentavos: Int

    /// Percentual da categoria em relação ao total (de `0.0` a `100.0`).
    let percentual: Double

    /// Nome do SF Symbol correspondente à categoria.
    let nomeIcone: String

    /// Valor total da categoria convertido para reais (`Double`), pronto para o Swift Charts.
    var valorReais: Double {
        Double(valorCentavos) / 100.0
    }

    /// Identificador único do item no gráfico.
    ///
    /// Utiliza o nome da categoria como identificador.
    var id: String { categoria }
}

// MARK: - Adicionado por CO-OP
