
//
//  ImportacaoViewModel.swift
//  MIB
//
//  Created by Gabriel Groppo on 25/11/26.
//

import Foundation
import SwiftData
import Combine

enum EtapaRelatorio {
    case importacao
    case revisao
    case previa
}

@MainActor
final class ImportacaoViewModel: ObservableObject {

    @Published private(set) var faturas: [FaturaImportada] = []
    @Published var relatorioTemporario: RelatorioTemporario?

    @Published private(set) var etapa: EtapaRelatorio = .importacao
    @Published private(set) var processando = false
    @Published private(set) var mensagem = "Selecione suas faturas."
    @Published private(set) var progresso = 0.0

    @Published var erroSalvamento: String?

    private let leitorPDF = LeitorPDFService()
    private let interpretador = InterpretadorFaturaService()
    private let relatorioRepository = RelatorioRepository()

    private var processamentos: [ResultadoProcessamentoFatura] = []

    func importarPDFs(_ urls: [URL]) {
        guard !processando else { return }

        var novasFaturas: [FaturaImportada] = []
        var novosProcessamentos: [ResultadoProcessamentoFatura] = []

        do {
            for url in urls {
                let texto = try leitorPDF.extrairTexto(de: url)

                let processamento = try ProcessadorFaturaService()
                    .processar(url: url)
                
                
                print("===== DIAGNÓSTICO DA FATURA =====")
                print("Arquivo: \(url.lastPathComponent)")
                print("Total declarado: \(String(describing: processamento.totalDeclarado))")
                print("Total calculado: \(processamento.totalCalculado)")
                print("Conciliada: \(processamento.conciliada)")
                print("Lançamentos encontrados: \(processamento.candidatosAtuais.count)")

                for candidato in processamento.candidatosAtuais {
                    print("""
                    Data: \(candidato.data)
                    Descrição: \(candidato.descricao)
                    Valor: \(candidato.valor)
                    -------------------------
                    """)
                }

                print("===== FIM DO DIAGNÓSTICO =====")

                
                novasFaturas.append(
                    FaturaImportada(
                        nomeArquivo: url.lastPathComponent,
                        textoExtraido: texto
                    )
                )

                novosProcessamentos.append(processamento)
            }

            guard !novasFaturas.isEmpty else {
                mensagem = "Nenhum PDF foi selecionado."
                return
            }

            faturas = novasFaturas
            processamentos = novosProcessamentos

            relatorioTemporario = nil
            progresso = 0
            etapa = .importacao

            let conciliadas = processamentos.filter {
                $0.conciliada
            }.count

            mensagem = """
            \(faturas.count) fatura(s) importada(s).
            \(conciliadas) de \(faturas.count) conciliada(s).
            """

        } catch {
            mensagem = "Erro na importação: \(error.localizedDescription)"
        }
    }

    func analisarFaturas() async {
        guard !processando else { return }

        guard !faturas.isEmpty,
              faturas.count == processamentos.count else {
            mensagem = "Selecione pelo menos uma fatura válida."
            return
        }

        processando = true
        progresso = 0

        defer {
            processando = false
        }

        var lancamentos: [LancamentoTemporario] = []

        do {
            for (indice, fatura) in faturas.enumerated() {
                let processamento = processamentos[indice]

                mensagem = """
                Analisando \(indice + 1) de \(faturas.count):
                \(fatura.nomeArquivo)
                """

                guard processamento.conciliada else {
                    throw ErroRelatorio.faturaNaoConciliada(
                        fatura.nomeArquivo
                    )
                }

                let movimentacoes = processamento.movimentacoes

                let compras = movimentacoes
                    .filter { $0.tipo == .compra }
                    .map(\.candidato)

                let categorias = try await interpretador.categorizar(
                    compras
                )

                guard categorias.count == compras.count else {
                    throw ErroInterpretacao.respostaInvalida
                }

                var indiceCategoria = 0

                for movimentacao in movimentacoes {
                    let candidato = movimentacao.candidato

                    let tipo: String
                    let categoria: String

                    switch movimentacao.tipo {

                    case .compra:
                        tipo = "compra"
                        categoria = categorias[indiceCategoria]
                        indiceCategoria += 1

                    case .estorno:
                        tipo = "estorno"
                        categoria = "Estornos"

                    case .encargo:
                        tipo = "encargo"
                        categoria = "Outros"

                    case .pagamento:
                        continue
                    }

                    let valorAbsoluto = candidato.valor < .zero
                        ? -candidato.valor
                        : candidato.valor

                    let valorCentavos = NSDecimalNumber(
                        decimal: valorAbsoluto * 100
                    ).intValue

                    lancamentos.append(
                        LancamentoTemporario(
                            data: candidato.data,
                            descricao: candidato.descricao,
                            valorCentavos: valorCentavos,
                            tipo: tipo,
                            categoria: categoria,
                            nomeArquivoOrigem: fatura.nomeArquivo
                        )
                    )
                }

                progresso = Double(indice + 1)
                    / Double(faturas.count)
            }

            guard !lancamentos.isEmpty else {
                mensagem = "Nenhum lançamento identificado."
                return
            }

            let dataFormatada = Date.now.formatted(
                .dateTime.month().year()
            )

            relatorioTemporario = RelatorioTemporario(
                nome: "Relatório de \(dataFormatada)",
                lancamentos: lancamentos
            )

            mensagem = "Análise concluída. Revise os gastos."
            etapa = .revisao

        } catch {
            relatorioTemporario = nil
            progresso = 0
            mensagem = "Erro na análise: \(error.localizedDescription)"
        }
    }

    func atualizarCategoria(
        id: UUID,
        categoria: String
    ) {
        guard let indice = relatorioTemporario?
            .lancamentos.firstIndex(where: { $0.id == id }) else {
            return
        }

        relatorioTemporario?
            .lancamentos[indice].categoria = categoria
    }

    func atualizarTipo(
        id: UUID,
        tipo: String
    ) {
        guard let indice = relatorioTemporario?
            .lancamentos.firstIndex(where: { $0.id == id }) else {
            return
        }

        relatorioTemporario?
            .lancamentos[indice].tipo = tipo

        if tipo == "estorno" {
            relatorioTemporario?
                .lancamentos[indice].categoria = "Estornos"

        } else if relatorioTemporario?
            .lancamentos[indice].categoria == "Estornos" {

            relatorioTemporario?
                .lancamentos[indice].categoria = "Outros"
        }
    }

    func atualizarNome(_ nome: String) {
        relatorioTemporario?.nome = nome
    }

    func visualizarRelatorio() {
        guard let relatorioTemporario,
              !relatorioTemporario.nome
                .trimmingCharacters(in: .whitespaces)
                .isEmpty else {

            mensagem = "Informe um nome para o relatório."
            return
        }

        etapa = .previa
    }

    func voltarParaRevisao() {
        etapa = .revisao
    }

    func concluirRelatorio(contexto: ModelContext) throws {
        guard etapa == .previa,
              let temporario = relatorioTemporario else {
            return
        }

        let lancamentos = temporario.lancamentos.map { item in
            Lancamento(
                data: item.data,
                descricao: item.descricao,
                valorCentavos: item.valorCentavos,
                tipo: item.tipo,
                categoria: item.categoria,
                nomeArquivoOrigem: item.nomeArquivoOrigem
            )
        }

        let relatorio = Relatorio(
            nome: temporario.nome,
            lancamentos: lancamentos
        )

        try relatorioRepository.salvar(
            relatorio,
            contexto: contexto
        )

        // Limpa os dados temporários após salvar.
        faturas = []
        processamentos = []
        relatorioTemporario = nil
        progresso = 0
        etapa = .importacao

        mensagem = "Relatório salvo com sucesso!"
    }

    func salvarRelatorio(contexto: ModelContext) {
        erroSalvamento = nil

        do {
            try concluirRelatorio(contexto: contexto)
        } catch {
            erroSalvamento = error.localizedDescription
        }
    }

    func descartar() {
        guard !processando else { return }

        faturas = []
        processamentos = []
        relatorioTemporario = nil
        progresso = 0
        etapa = .importacao

        mensagem = "Selecione suas faturas."
    }
}

enum ErroRelatorio: LocalizedError {
    case valorInvalido(String, String)
    case faturaNaoConciliada(String)

    var errorDescription: String? {
        switch self {

        case .valorInvalido(let descricao, let valor):
            return "Valor inválido em \(descricao): \(valor)"

        case .faturaNaoConciliada(let arquivo):
            return "A fatura \(arquivo) apresenta divergências financeiras e precisa ser revisada."
        }
    }
}

