//
//  RelatorioViewModelTests.swift
//  MIB
//
//  Created by Lucas on 07/12/26.
//

import Foundation
import SwiftData
import Testing
@testable import MIB

/// Testes do `RelatorioViewModel`.
@MainActor
@Suite("RelatorioViewModel")
struct RelatorioViewModelTests {

    // MARK: - Auxiliares

    /// Cria um lançamento temporário com valores padrão.
    private func lancamento(
        tipo: String,
        valor: Int,
        categoria: String = "Outros"
    ) -> LancamentoTemporario {
        LancamentoTemporario(
            data: "01/01",
            descricao: "Teste",
            valorCentavos: valor,
            tipo: tipo,
            categoria: categoria,
            nomeArquivoOrigem: "fatura.pdf"
        )
    }

    /// Cria um relatório salvo com período, lançamentos e PDFs.
    private func relatorio(
        mes: Int,
        ano: Int,
        lancamentos: [(tipo: String, valor: Int)] = [],
        quantidadePDFs: Int = 0
    ) -> Relatorio {
        let relatorio = Relatorio(
            nome: "Teste",
            lancamentos: lancamentos.map {
                Lancamento(
                    data: "01/01",
                    descricao: "Teste",
                    valorCentavos: $0.valor,
                    tipo: $0.tipo,
                    categoria: "Outros",
                    nomeArquivoOrigem: "fatura.pdf"
                )
            },
            faturasPDF: (0..<quantidadePDFs).map {
                FaturaPDF(nomeArquivo: "fatura\($0).pdf", dadosPDF: Data())
            }
        )
        relatorio.mesReferencia = mes
        relatorio.anoReferencia = ano
        return relatorio
    }

    // MARK: - Filtro ativo

    @Test("Filtro começa inativo")
    func filtroInicial() {
        let viewModel = RelatorioViewModel()

        #expect(!viewModel.filtroAtivo)
    }

    @Test("Filtro fica ativo com ano ou mês selecionado")
    func filtroAtivo() {
        let viewModel = RelatorioViewModel()

        viewModel.anoSelecionado = 2026
        #expect(viewModel.filtroAtivo)

        viewModel.anoSelecionado = nil
        viewModel.mesSelecionado = 3
        #expect(viewModel.filtroAtivo)
    }

    // MARK: - Separação por tipo

    @Test("Separa compras, encargos e estornos")
    func separaPorTipo() {
        let viewModel = RelatorioViewModel()

        viewModel.carregarLancamentos([
            lancamento(tipo: "compra", valor: 1000),
            lancamento(tipo: "compra", valor: 2000),
            lancamento(tipo: "encargo", valor: 300),
            lancamento(tipo: "estorno", valor: 400)
        ])

        #expect(viewModel.compras.count == 2)
        #expect(viewModel.encargos.count == 1)
        #expect(viewModel.estornos.count == 1)
    }

    // MARK: - Totais

    @Test("Total de estornos usa valor absoluto")
    func totalEstornos() {
        let viewModel = RelatorioViewModel()

        viewModel.carregarLancamentos([
            lancamento(tipo: "estorno", valor: -500),
            lancamento(tipo: "estorno", valor: 300)
        ])

        #expect(viewModel.totalEstornosCentavos == 800)
    }

    @Test("Total de encargos soma os valores")
    func totalEncargos() {
        let viewModel = RelatorioViewModel()

        viewModel.carregarLancamentos([
            lancamento(tipo: "encargo", valor: 150),
            lancamento(tipo: "encargo", valor: 250),
            lancamento(tipo: "compra", valor: 9999)
        ])

        #expect(viewModel.totalEncargosCentavos == 400)
    }

    @Test("Total da fatura soma compras e encargos e subtrai estornos")
    func totalFatura() {
        let viewModel = RelatorioViewModel()

        viewModel.carregarLancamentos([
            lancamento(tipo: "compra", valor: 10000),
            lancamento(tipo: "encargo", valor: 500),
            lancamento(tipo: "estorno", valor: -2000)
        ])

        #expect(viewModel.totalFaturaCentavos == 8500)
    }

    @Test("Total da fatura ignora outros tipos")
    func totalFaturaIgnoraOutros() {
        let viewModel = RelatorioViewModel()

        viewModel.carregarLancamentos([
            lancamento(tipo: "compra", valor: 1000),
            lancamento(tipo: "pagamento", valor: 5000)
        ])

        #expect(viewModel.totalFaturaCentavos == 1000)
    }

    // MARK: - Agrupamento por categoria

    @Test("Agrupa compras por categoria e estornos em Estornos")
    func comprasPorCategoria() {
        let viewModel = RelatorioViewModel()

        viewModel.carregarLancamentos([
            lancamento(tipo: "compra", valor: 1000, categoria: "Mercado"),
            lancamento(tipo: "compra", valor: 2000, categoria: "Mercado"),
            lancamento(tipo: "compra", valor: 3000, categoria: "Lazer"),
            lancamento(tipo: "estorno", valor: -500, categoria: "Mercado"),
            lancamento(tipo: "encargo", valor: 100, categoria: "Juros")
        ])

        let grupos = viewModel.comprasPorCategoria

        #expect(grupos["Mercado"]?.count == 2)
        #expect(grupos["Lazer"]?.count == 1)
        #expect(grupos["Estornos"]?.count == 1)
        #expect(grupos["Juros"] == nil)
    }

    // MARK: - Anos e meses disponíveis

    @Test("Anos disponíveis ficam em ordem decrescente e sem repetição")
    func anosDisponiveis() {
        let viewModel = RelatorioViewModel()

        let anos = viewModel.anosDisponiveis([
            relatorio(mes: 1, ano: 2025),
            relatorio(mes: 2, ano: 2026),
            relatorio(mes: 3, ano: 2026)
        ])

        #expect(anos == [2026, 2025])
    }

    @Test("Anos disponíveis ignoram relatórios com período inválido")
    func anosIgnoramInvalidos() {
        let viewModel = RelatorioViewModel()

        let anos = viewModel.anosDisponiveis([
            relatorio(mes: 0, ano: 2026),
            relatorio(mes: 13, ano: 2024),
            relatorio(mes: 5, ano: 0),
            relatorio(mes: 5, ano: 2025)
        ])

        #expect(anos == [2025])
    }

    @Test("Meses disponíveis ficam em ordem crescente")
    func mesesDisponiveis() {
        let viewModel = RelatorioViewModel()

        let meses = viewModel.mesesDisponiveis([
            relatorio(mes: 6, ano: 2026),
            relatorio(mes: 2, ano: 2026),
            relatorio(mes: 6, ano: 2025)
        ])

        #expect(meses == [2, 6])
    }

    @Test("Meses disponíveis respeitam o ano selecionado")
    func mesesComAnoSelecionado() {
        let viewModel = RelatorioViewModel()
        viewModel.anoSelecionado = 2025

        let meses = viewModel.mesesDisponiveis([
            relatorio(mes: 6, ano: 2026),
            relatorio(mes: 2, ano: 2025),
            relatorio(mes: 4, ano: 2025)
        ])

        #expect(meses == [2, 4])
    }

    // MARK: - Nome do mês

    @Test("Converte número do mês em nome em português")
    func nomeMes() {
        let viewModel = RelatorioViewModel()

        #expect(viewModel.nomeMes(1) == "Janeiro")
        #expect(viewModel.nomeMes(3) == "Março")
        #expect(viewModel.nomeMes(12) == "Dezembro")
    }

    // MARK: - Histórico

    @Test("Agrupa histórico por ano e mês em ordem decrescente")
    func historicoOrdenado() {
        let viewModel = RelatorioViewModel()

        let historico = viewModel.agruparHistorico([
            relatorio(mes: 1, ano: 2025),
            relatorio(mes: 3, ano: 2026),
            relatorio(mes: 5, ano: 2026)
        ])

        #expect(historico.map(\.ano) == [2026, 2025])
        #expect(historico[0].meses.map(\.numero) == [5, 3])
        #expect(historico[0].meses[0].nome == "Maio")
    }

    @Test("Histórico calcula total e quantidade de PDFs do mês")
    func historicoTotais() {
        let viewModel = RelatorioViewModel()

        let historico = viewModel.agruparHistorico([
            relatorio(
                mes: 4,
                ano: 2026,
                lancamentos: [
                    (tipo: "compra", valor: 10000),
                    (tipo: "encargo", valor: 500),
                    (tipo: "estorno", valor: -2000)
                ],
                quantidadePDFs: 2
            ),
            relatorio(
                mes: 4,
                ano: 2026,
                lancamentos: [(tipo: "compra", valor: 1500)],
                quantidadePDFs: 1
            )
        ])

        let abril = historico[0].meses[0]

        #expect(abril.valorTotalCentavos == 10000)
        #expect(abril.quantidade == 3)
    }

    @Test("Histórico aplica filtros de ano e mês")
    func historicoComFiltro() {
        let viewModel = RelatorioViewModel()
        viewModel.anoSelecionado = 2026
        viewModel.mesSelecionado = 3

        let historico = viewModel.agruparHistorico([
            relatorio(mes: 3, ano: 2026),
            relatorio(mes: 4, ano: 2026),
            relatorio(mes: 3, ano: 2025)
        ])

        #expect(historico.count == 1)
        #expect(historico[0].ano == 2026)
        #expect(historico[0].meses.map(\.numero) == [3])
    }

    @Test("Histórico ignora relatórios com período inválido")
    func historicoIgnoraInvalidos() {
        let viewModel = RelatorioViewModel()

        let historico = viewModel.agruparHistorico([
            relatorio(mes: 0, ano: 0)
        ])

        #expect(historico.isEmpty)
    }

    // MARK: - Exclusão

    @Test("Exclui um relatório salvo")
    func excluirRelatorio() throws {
        let container = try ModelContainer(
            for: Relatorio.self, Lancamento.self, FaturaPDF.self,
            configurations: ModelConfiguration(isStoredInMemoryOnly: true)
        )
        let contexto = container.mainContext

        let relatorioSalvo = relatorio(mes: 1, ano: 2026)
        contexto.insert(relatorioSalvo)
        try contexto.save()

        let viewModel = RelatorioViewModel()
        let sucesso = viewModel.excluir(relatorioSalvo, contexto: contexto)

        let restantes = try contexto.fetch(FetchDescriptor<Relatorio>())

        #expect(sucesso)
        #expect(restantes.isEmpty)
        #expect(viewModel.mensagemErro == nil)
    }
}
