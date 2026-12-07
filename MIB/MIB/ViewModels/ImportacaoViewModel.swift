
//
//  ImportacaoViewModel.swift
//  MIB
//
//  Created by Gabriel Groppo on 25/11/26.
//

import Foundation
import SwiftData
import Combine

/// Etapas do fluxo de criação de um relatório.
enum EtapaRelatorio {
    /// Seleção dos PDFs das faturas.
    case importacao
    /// Revisão dos lançamentos identificados.
    case revisao
    /// Prévia do relatório antes de salvar.
    case previa
}

/// Controla o fluxo de importação, análise, revisão e salvamento de um relatório.
@MainActor
final class ImportacaoViewModel: ObservableObject {

    /// Faturas selecionadas pelo usuário.
    @Published private(set) var faturas: [FaturaImportada] = []
    /// Relatório gerado após a análise, ainda não salvo.
    @Published var relatorioTemporario: RelatorioTemporario?
    /// Relatório salvo que está sendo editado, se houver.
    @Published private(set) var relatorioEmEdicao: Relatorio?
    /// Etapa atual do fluxo.
    @Published private(set) var etapa: EtapaRelatorio = .importacao
    /// Indica se a análise está em andamento.
    @Published private(set) var processando = false
    /// Mensagem de status exibida ao usuário.
    @Published private(set) var mensagem = "Selecione suas faturas."
    /// Progresso da análise, de 0 a 1.
    @Published private(set) var progresso = 0.0
    /// Categoria usada para filtrar as compras na revisão.
    @Published var categoriaFiltro: String?

    /// Mensagem de erro ao salvar o relatório.
    @Published var erroSalvamento: String?

    private let preparadorFaturas = PreparadorFaturasService()
    private let geradorLancamentos = GeradorLancamentosService()
    private let relatorioRepository = RelatorioRepository()
    private let identificadorBanco = IdentificadorBancoService()

    private var processamentos: [ResultadoProcessamentoFatura] = []

    // MARK: - Importação de PDFs

    /// Importa os PDFs selecionados e prepara as faturas.
    ///
    /// Na edição, os PDFs são adicionados aos existentes.
    /// Na criação, substituem a seleção anterior.
    /// - Parameter urls: Endereços dos PDFs escolhidos.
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

    /// Analisa as faturas importadas e gera o relatório temporário.
    ///
    /// Identifica o banco, gera os lançamentos e define o período.
    /// Em caso de sucesso, avança para a etapa de revisão.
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

    /// Altera a categoria de um lançamento do relatório temporário.
    /// - Parameters:
    ///   - id: Identificador do lançamento.
    ///   - categoria: Nova categoria.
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

    /// Categorias presentes nas compras do relatório, em ordem alfabética.
    var categoriasDisponiveis: [String] {
        let compras = relatorioTemporario?.lancamentos.filter { $0.tipo == "compra" } ?? []
        return Set(compras.map(\.categoria)).sorted()
    }

    /// Compras do relatório filtradas por `categoriaFiltro`.
    ///
    /// Sem filtro, retorna todas as compras.
    var comprasFiltradas: [LancamentoTemporario] {
        let compras = relatorioTemporario?.lancamentos.filter { $0.tipo == "compra" } ?? []

        guard let categoriaFiltro else { return compras }
        return compras.filter { $0.categoria == categoriaFiltro }
    }
    
    /// Altera o tipo de um lançamento (por exemplo, compra ou estorno).
    ///
    /// Estornos recebem a categoria "Estornos". Ao deixar de ser estorno,
    /// a categoria volta para "Outros".
    /// - Parameters:
    ///   - id: Identificador do lançamento.
    ///   - tipo: Novo tipo.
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

    /// Altera o nome do relatório temporário.
    /// - Parameter nome: Novo nome.
    func atualizarNome(_ nome: String) {
        relatorioTemporario?.nome = nome
    }

    // MARK: - Prévia do relatório

    /// Avança para a prévia, desde que o relatório tenha um nome.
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

    /// Volta da prévia para a revisão.
    func voltarParaRevisao() {
        etapa = .revisao
    }

    // MARK: - Preparação dos PDFs permanentes

    /// Converte as faturas importadas em registros para salvar no banco.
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

    /// Salva o relatório temporário, criando um novo ou atualizando o que está em edição.
    ///
    /// Só funciona na etapa de prévia. Ao terminar, limpa o estado e volta para a importação.
    /// - Parameter contexto: Contexto do SwiftData usado para salvar.
    /// - Throws: Erros do salvamento.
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

    /// Salva o relatório e guarda a mensagem em `erroSalvamento` se falhar.
    /// - Parameter contexto: Contexto do SwiftData usado para salvar.
    func salvarRelatorio(contexto: ModelContext) {

        erroSalvamento = nil

        do {
            try concluirRelatorio(contexto: contexto)

        } catch {
            erroSalvamento = error.localizedDescription
        }
    }

    // MARK: - Descarte

    /// Descarta tudo e volta ao início do fluxo.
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

    /// Carrega um relatório salvo para edição.
    ///
    /// O estado só é atualizado depois que todas as faturas são carregadas.
    /// - Parameter relatorio: Relatório a ser editado.
    /// - Throws: Erros ao preparar as faturas do relatório.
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

    /// Remove uma fatura da seleção e descarta o relatório temporário.
    /// - Parameter id: Identificador da fatura.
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

    /// Busca os lançamentos já classificados de uma fatura salva.
    ///
    /// Retorna `nil` se a fatura não pertence ao relatório em edição
    /// ou se há PDFs diferentes com o mesmo nome.
    /// - Parameter fatura: Fatura que será analisada.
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

/// Erros que podem ocorrer ao gerar um relatório.
enum ErroRelatorio: LocalizedError {

    /// Valor que não pôde ser lido (descrição, valor).
    case valorInvalido(String, String)
    /// Fatura com divergência financeira (nome do arquivo).
    case faturaNaoConciliada(String)
    /// Faturas com períodos de referência diferentes.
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
