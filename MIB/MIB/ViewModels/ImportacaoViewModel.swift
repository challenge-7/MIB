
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
    @Published private(set) var relatorioEmEdicao: Relatorio?
    @Published private(set) var etapa: EtapaRelatorio = .importacao
    @Published private(set) var processando = false
    @Published private(set) var mensagem = "Selecione suas faturas."
    @Published private(set) var progresso = 0.0
    @Published var categoriaFiltro: String?

    @Published var erroSalvamento: String?

    private let preparadorFaturas = PreparadorFaturasService()
    private let geradorLancamentos = GeradorLancamentosService()
    private let relatorioRepository = RelatorioRepository()
    private let identificadorBanco = IdentificadorBancoService()

    private var processamentos: [ResultadoProcessamentoFatura] = []

    // MARK: - Importação de PDFs

    func importarPDFs(_ urls: [URL]) {

        guard !processando else { return }

        var novasFaturas: [FaturaImportada] = []
        var novosProcessamentos: [ResultadoProcessamentoFatura] = []

        do {
            for url in urls {

                let resultado = try preparadorFaturas.preparar(
                    url: url
                )

                novasFaturas.append(resultado.fatura)
                novosProcessamentos.append(resultado.processamento)
            }
            
            guard !novasFaturas.isEmpty else {
                mensagem = "Nenhum PDF foi selecionado."
                return
            }

            // Na edição, adiciona os novos PDFs aos existentes.
            // Na criação, substitui a seleção anterior.
            if relatorioEmEdicao != nil {

                faturas.append(contentsOf: novasFaturas)
                processamentos.append(contentsOf: novosProcessamentos)

            } else {

                faturas = novasFaturas
                processamentos = novosProcessamentos
            }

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

    // MARK: - Análise das faturas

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
            for indice in faturas.indices {

                let processamento = processamentos[indice]
                let fatura = faturas[indice]

                mensagem = """
                Analisando \(indice + 1) de \(faturas.count):
                \(fatura.nomeArquivo)
                """

                // Verifica se o documento contém dados de uma fatura reconhecível.
                guard !processamento.candidatosAtuais.isEmpty,
                      processamento.totalDeclarado != nil else {

                    throw ErroRelatorio.faturaNaoReconhecida(
                        fatura.nomeArquivo
                    )
                }

                // Verifica se os valores financeiros estão conciliados.
                guard processamento.conciliada else {

                    throw ErroRelatorio.faturaNaoConciliada(
                        fatura.nomeArquivo
                    )
                }

                // MARK: - Identificação do banco

                // Identifica o banco somente quando ainda não foi reconhecido.
                if faturas[indice].banco == "Não identificado" {

                    do {
                        let bancoIdentificado = try await identificadorBanco
                            .identificarBanco(
                                dadosPDF: fatura.dadosPDF
                            )

                        let nomeBanco = bancoIdentificado
                            .trimmingCharacters(in: .whitespacesAndNewlines)

                        if !nomeBanco.isEmpty {
                            faturas[indice].banco = nomeBanco
                        }
                    } catch {
                        print(error.localizedDescription)
                    }
                }

                // Reutiliza os lançamentos das faturas já salvas.
                if let lancamentosSalvos = recuperarLancamentosSalvos(
                    da: fatura
                ), !lancamentosSalvos.isEmpty {

                    lancamentos.append(
                        contentsOf: lancamentosSalvos
                    )

                    progresso = Double(indice + 1)
                        / Double(faturas.count)

                    continue
                }

                // MARK: - Geração dos lançamentos

                let novosLancamentos = try await geradorLancamentos.gerar(
                    processamento: processamento,
                    nomeArquivo: fatura.nomeArquivo
                )

                lancamentos.append(contentsOf: novosLancamentos)
            }

            guard !lancamentos.isEmpty else {
                mensagem = "Nenhum lançamento identificado."
                return
            }

            // MARK: - Definição do período

            // Solicita ao serviço o período correspondente às faturas.
            let periodo = try DefinidorPeriodoRelatorio.definir(
                processamentos: processamentos,
                relatorioEmEdicao: relatorioEmEdicao
            )

            let mesReferencia = periodo.mes
            let anoReferencia = periodo.ano
            let periodoProvisorio = periodo.provisorio

            // MARK: - Criação do relatório temporário

            // Gera o nome a partir do período de referência.
            let formatador = DateFormatter()
            formatador.locale = Locale(identifier: "pt_BR")

            let nomeMes = formatador.monthSymbols[mesReferencia - 1]

            let nomeRelatorio = relatorioEmEdicao?.nome
                ?? "Relatório de \(nomeMes) de \(anoReferencia)"

            relatorioTemporario = RelatorioTemporario(
                nome: nomeRelatorio,
                mesReferencia: mesReferencia,
                anoReferencia: anoReferencia,
                lancamentos: lancamentos
            )

            relatorioTemporario?.periodoProvisorio = periodoProvisorio
            mensagem = "Análise concluída. Revise os gastos."
            etapa = .revisao

        } catch {

            relatorioTemporario = nil
            progresso = 0
            mensagem = "Erro na análise: \(error.localizedDescription)"
        }
    }

    // MARK: - Revisão dos lançamentos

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

    // categorias que existem nas compras do relatorio
    var categoriasDisponiveis: [String] {
        let compras = relatorioTemporario?.lancamentos.filter { $0.tipo == "compra" } ?? []
        return Set(compras.map(\.categoria)).sorted()
    }

    // compras ja filtradas pela categoria escolhida
    var comprasFiltradas: [LancamentoTemporario] {
        let compras = relatorioTemporario?.lancamentos.filter { $0.tipo == "compra" } ?? []

        guard let categoriaFiltro else { return compras }
        return compras.filter { $0.categoria == categoriaFiltro }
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

    // MARK: - Prévia do relatório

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

    // MARK: - Preparação dos PDFs permanentes

    private func prepararFaturasPermanentes() -> [FaturaPDF] {

        var registros: [FaturaPDF] = []

        for fatura in faturas {

            let registro = FaturaPDF(
                nomeArquivo: fatura.nomeArquivo,
                dadosPDF: fatura.dadosPDF
            )

            // Preserva o banco identificado.
            registro.banco = fatura.banco

            registros.append(registro)
        }

        return registros
    }

    // MARK: - Salvamento do relatório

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

        let registrosPDF = prepararFaturasPermanentes()

        if let relatorioEmEdicao {

            // Atualiza o relatório existente.
            try relatorioRepository.atualizar(
                relatorioEmEdicao,
                nome: temporario.nome,
                mesReferencia: temporario.mesReferencia,
                anoReferencia: temporario.anoReferencia,
                periodoProvisorio: temporario.periodoProvisorio,
                lancamentos: lancamentos,
                faturasPDF: registrosPDF,
                contexto: contexto
            )

        } else {
            // Cria um novo relatório.
            let relatorio = Relatorio(
                nome: temporario.nome,
                lancamentos: lancamentos,
                faturasPDF: registrosPDF
            )

            relatorio.mesReferencia = temporario.mesReferencia
            relatorio.anoReferencia = temporario.anoReferencia
            relatorio.periodoProvisorio = temporario.periodoProvisorio

            try relatorioRepository.salvar(
                relatorio,
                contexto: contexto
            )
        }

        let estavaEditando = relatorioEmEdicao != nil

        faturas = []
        processamentos = []
        relatorioTemporario = nil
        relatorioEmEdicao = nil

        progresso = 0
        etapa = .importacao

        mensagem = estavaEditando
            ? "Relatório atualizado com sucesso!"
            : "Relatório salvo com sucesso!"
    }

    func salvarRelatorio(contexto: ModelContext) {

        erroSalvamento = nil

        do {
            try concluirRelatorio(contexto: contexto)

        } catch {
            erroSalvamento = error.localizedDescription
        }
    }

    // MARK: - Descarte

    func descartar() {

        guard !processando else { return }

        faturas = []
        processamentos = []
        relatorioTemporario = nil
        relatorioEmEdicao = nil

        progresso = 0
        etapa = .importacao

        mensagem = "Selecione suas faturas."
    }

    // MARK: - Edição de relatório salvo

    func iniciarEdicao(_ relatorio: Relatorio) throws {

        guard !processando else { return }

        var faturasCarregadas: [FaturaImportada] = []
        var processamentosCarregados: [ResultadoProcessamentoFatura] = []

        for faturaPDF in relatorio.faturasPDF {

            let resultado = try preparadorFaturas.preparar(
                faturaPDF: faturaPDF
            )

            faturasCarregadas.append(resultado.fatura)
            processamentosCarregados.append(resultado.processamento)
        }

        // Atualiza o estado somente após carregar todas as faturas.
        faturas = faturasCarregadas
        processamentos = processamentosCarregados

        relatorioEmEdicao = relatorio
        relatorioTemporario = nil

        progresso = 0
        etapa = .importacao

        mensagem = """
        Editando: \(relatorio.nome)
        \(faturas.count) fatura(s) carregada(s).
        """
    }

    // MARK: - Remoção de fatura

    func removerFatura(id: UUID) {

        guard !processando else { return }

        guard let indice = faturas.firstIndex(
            where: { $0.id == id }
        ) else {

            return
        }

        faturas.remove(at: indice)
        processamentos.remove(at: indice)

        relatorioTemporario = nil
        progresso = 0

        let conciliadas = processamentos.filter {
            $0.conciliada
        }.count

        mensagem = """
        \(faturas.count) fatura(s) selecionada(s).
        \(conciliadas) de \(faturas.count) conciliada(s).
        """
    }

    // MARK: - Recuperação de lançamentos salvos

    private func recuperarLancamentosSalvos(
        da fatura: FaturaImportada
    ) -> [LancamentoTemporario]? {

        guard let relatorio = relatorioEmEdicao,
              let idFatura = fatura.idFaturaSalva else {

            return nil
        }

        // Confirma que a fatura pertence ao relatório original.
        guard relatorio.faturasPDF.contains(
            where: { $0.id == idFatura }
        ) else {

            return nil
        }

        // Evita associações incorretas quando existem
        // PDFs diferentes com o mesmo nome.
        let nomesOriginais = relatorio.faturasPDF.filter {
            $0.nomeArquivo == fatura.nomeArquivo
        }

        guard nomesOriginais.count == 1 else {
            return nil
        }

        let nomesSelecionados = faturas.filter {
            $0.nomeArquivo == fatura.nomeArquivo
        }

        guard nomesSelecionados.count == 1 else {
            return nil
        }

        // Recupera os lançamentos já classificados.
        return relatorio.lancamentos
            .filter {
                $0.nomeArquivoOrigem == fatura.nomeArquivo
            }
            .map { item in

                LancamentoTemporario(
                    data: item.data,
                    descricao: item.descricao,
                    valorCentavos: item.valorCentavos,
                    tipo: item.tipo,
                    categoria: item.categoria,
                    nomeArquivoOrigem: item.nomeArquivoOrigem
                )
            }
    }
}

// MARK: - Erros do relatório

enum ErroRelatorio: LocalizedError {

    case valorInvalido(String, String)
    case faturaNaoConciliada(String)
    case periodosDivergentes
    case faturaNaoReconhecida(String)

    var errorDescription: String? {

        switch self {

        case .valorInvalido(let descricao, let valor):
            return "Valor inválido em \(descricao): \(valor)"

        case .faturaNaoConciliada(let arquivo):
            return "A fatura \(arquivo) apresenta divergências financeiras e precisa ser revisada."

        case .periodosDivergentes:
            return "As faturas apresentam períodos de referência diferentes. Verifique os documentos antes de gerar o relatório."
            
        case .faturaNaoReconhecida(let arquivo):
            return "Não foi possível identificar uma fatura válida no arquivo \(arquivo). Verifique se o PDF contém uma fatura de cartão de crédito."
        }
    }
}
