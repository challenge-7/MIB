//
//  ImportacaoViewModelTests.swift
//  MIB
//
//  Created by Lucas on 30/11/26.
//

import Foundation
import Testing
@testable import MIB

@MainActor
@Suite("ImportacaoViewModel")
struct ImportacaoViewModelTests {

    // MARK: - Auxiliares

    /// Cria um lançamento temporário para os cenários de teste.
    private func criarLancamento(
        descricao: String = "SUPERMERCADO",
        tipo: String = "compra",
        categoria: String = "Alimentação"
    ) -> LancamentoTemporario {
        LancamentoTemporario(
            data: "10/11",
            descricao: descricao,
            valorCentavos: 15000,
            tipo: tipo,
            categoria: categoria,
            nomeArquivoOrigem: "fatura.pdf"
        )
    }

    /// Cria um relatório temporário para os cenários de teste.
    private func criarRelatorio(
        nome: String = "Relatório de teste",
        lancamentos: [LancamentoTemporario] = []
    ) -> RelatorioTemporario {
        RelatorioTemporario(
            nome: nome,
            lancamentos: lancamentos
        )
    }

    /// Compara as etapas sem exigir que EtapaRelatorio adote Equatable.
    private func estaNaEtapa(
        _ atual: EtapaRelatorio,
        _ esperada: EtapaRelatorio
    ) -> Bool {
        switch (atual, esperada) {
        case (.importacao, .importacao),
             (.revisao, .revisao),
             (.previa, .previa):
            return true
        default:
            return false
        }
    }

    // MARK: - Estado inicial

    @Test("Inicia com estado padrão")
    func estadoInicial() {
        let sut = ImportacaoViewModel()

        #expect(sut.faturas.isEmpty)
        #expect(sut.relatorioTemporario == nil)
        #expect(estaNaEtapa(sut.etapa, .importacao))
        #expect(!sut.processando)
        #expect(sut.progresso == 0)
        #expect(sut.mensagem == "Selecione suas faturas.")
        #expect(sut.erroSalvamento == nil)
    }

    // MARK: - Importação de PDFs

    @Test("Importação sem arquivos selecionados")
    func importarListaVazia() {
        let sut = ImportacaoViewModel()

        sut.importarPDFs([])

        #expect(sut.faturas.isEmpty)
        #expect(sut.mensagem == "Nenhum PDF foi selecionado.")
    }

    @Test("Importação de arquivo inexistente apresenta erro")
    func importarArquivoInexistente() {
        let sut = ImportacaoViewModel()

        let url = URL(
            fileURLWithPath: "/caminho/inexistente/fatura.pdf"
        )

        sut.importarPDFs([url])

        #expect(sut.faturas.isEmpty)
        #expect(sut.mensagem.hasPrefix("Erro na importação:"))
    }

    // MARK: - Análise das faturas

    @Test("Análise sem faturas solicita uma importação válida")
    func analisarSemFaturas() async {
        let sut = ImportacaoViewModel()

        await sut.analisarFaturas()

        #expect(!sut.processando)
        #expect(
            sut.mensagem == "Selecione pelo menos uma fatura válida."
        )
        #expect(sut.progresso == 0)
        #expect(sut.relatorioTemporario == nil)
    }

    // MARK: - Atualização de categorias

    @Test("Atualiza categoria de um lançamento")
    func atualizarCategoria() {
        let sut = ImportacaoViewModel()
        let lancamento = criarLancamento()

        sut.relatorioTemporario = criarRelatorio(
            lancamentos: [lancamento]
        )

        sut.atualizarCategoria(
            id: lancamento.id,
            categoria: "Mercado"
        )

        #expect(
            sut.relatorioTemporario?.lancamentos.first?.categoria
                == "Mercado"
        )
    }

    @Test("Não altera categoria quando o ID não existe")
    func atualizarCategoriaIDInexistente() {
        let sut = ImportacaoViewModel()
        let lancamento = criarLancamento()

        sut.relatorioTemporario = criarRelatorio(
            lancamentos: [lancamento]
        )

        sut.atualizarCategoria(
            id: UUID(),
            categoria: "Transporte"
        )

        #expect(
            sut.relatorioTemporario?.lancamentos.first?.categoria
                == "Alimentação"
        )
    }

    // MARK: - Atualização de tipos

    @Test("Alterar tipo para estorno define categoria Estornos")
    func atualizarTipoParaEstorno() {
        let sut = ImportacaoViewModel()
        let lancamento = criarLancamento()

        sut.relatorioTemporario = criarRelatorio(
            lancamentos: [lancamento]
        )

        sut.atualizarTipo(
            id: lancamento.id,
            tipo: "estorno"
        )

        #expect(
            sut.relatorioTemporario?.lancamentos.first?.tipo
                == "estorno"
        )

        #expect(
            sut.relatorioTemporario?.lancamentos.first?.categoria
                == "Estornos"
        )
    }

    @Test("Alterar estorno para outro tipo redefine categoria para Outros")
    func atualizarTipoRemoveCategoriaDeEstorno() {
        let sut = ImportacaoViewModel()
        let lancamento = criarLancamento(
            tipo: "estorno",
            categoria: "Estornos"
        )

        sut.relatorioTemporario = criarRelatorio(
            lancamentos: [lancamento]
        )

        sut.atualizarTipo(
            id: lancamento.id,
            tipo: "compra"
        )

        #expect(
            sut.relatorioTemporario?.lancamentos.first?.tipo
                == "compra"
        )

        #expect(
            sut.relatorioTemporario?.lancamentos.first?.categoria
                == "Outros"
        )
    }

    @Test("Preserva categoria personalizada ao alterar tipo")
    func atualizarTipoPreservaCategoria() {
        let sut = ImportacaoViewModel()
        let lancamento = criarLancamento(
            categoria: "Transporte"
        )

        sut.relatorioTemporario = criarRelatorio(
            lancamentos: [lancamento]
        )

        sut.atualizarTipo(
            id: lancamento.id,
            tipo: "encargo"
        )

        #expect(
            sut.relatorioTemporario?.lancamentos.first?.categoria
                == "Transporte"
        )
    }

    // MARK: - Atualização do relatório

    @Test("Atualiza nome do relatório")
    func atualizarNome() {
        let sut = ImportacaoViewModel()

        sut.relatorioTemporario = criarRelatorio()

        sut.atualizarNome("Relatório novembro")

        #expect(
            sut.relatorioTemporario?.nome == "Relatório novembro"
        )
    }

    // MARK: - Visualização do relatório

    @Test("Não permite visualizar relatório sem nome")
    func visualizarRelatorioSemNome() {
        let sut = ImportacaoViewModel()

        sut.relatorioTemporario = criarRelatorio(nome: "")

        sut.visualizarRelatorio()

        #expect(estaNaEtapa(sut.etapa, .importacao))
        #expect(
            sut.mensagem == "Informe um nome para o relatório."
        )
    }

    @Test(
        "Não permite visualizar relatório com nome contendo apenas espaços",
        arguments: ["   ", "        "]
    )
    func visualizarRelatorioNomeComEspacos(nome: String) {
        let sut = ImportacaoViewModel()

        sut.relatorioTemporario = criarRelatorio(nome: nome)

        sut.visualizarRelatorio()

        #expect(estaNaEtapa(sut.etapa, .importacao))
        #expect(
            sut.mensagem == "Informe um nome para o relatório."
        )
    }

    @Test("Permite visualizar relatório com nome válido")
    func visualizarRelatorioValido() {
        let sut = ImportacaoViewModel()

        sut.relatorioTemporario = criarRelatorio()

        sut.visualizarRelatorio()

        #expect(estaNaEtapa(sut.etapa, .previa))
    }

    @Test("Retorna da prévia para a revisão")
    func voltarParaRevisao() {
        let sut = ImportacaoViewModel()

        sut.relatorioTemporario = criarRelatorio()

        sut.visualizarRelatorio()
        sut.voltarParaRevisao()

        #expect(estaNaEtapa(sut.etapa, .revisao))
    }

    // MARK: - Descarte

    @Test("Descartar limpa os dados temporários")
    func descartar() {
        let sut = ImportacaoViewModel()
        let lancamento = criarLancamento()

        sut.relatorioTemporario = criarRelatorio(
            lancamentos: [lancamento]
        )

        sut.visualizarRelatorio()
        sut.voltarParaRevisao()
        sut.descartar()

        #expect(sut.faturas.isEmpty)
        #expect(sut.relatorioTemporario == nil)
        #expect(estaNaEtapa(sut.etapa, .importacao))
        #expect(sut.progresso == 0)
        #expect(sut.mensagem == "Selecione suas faturas.")
    }

    // MARK: - ErroRelatorio

    @Test("ErroRelatorio apresenta mensagem de valor inválido")
    func mensagemValorInvalido() {
        let erro = ErroRelatorio.valorInvalido(
            "SUPERMERCADO",
            "abc"
        )

        #expect(
            erro.errorDescription
                == "Valor inválido em SUPERMERCADO: abc"
        )
    }

    @Test("ErroRelatorio apresenta mensagem de fatura não conciliada")
    func mensagemFaturaNaoConciliada() {
        let erro = ErroRelatorio.faturaNaoConciliada(
            "fatura.pdf"
        )

        #expect(
            erro.errorDescription
                == "A fatura fatura.pdf apresenta divergências financeiras e precisa ser revisada."
        )
    }
}
