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
                    print("===== PDF IMPORTADO =====")
                    print("Nome: \(url.lastPathComponent)")

                    // Lê os bytes do PDF diretamente para a memória.
                    let dadosPDF = try ArmazenamentoPDFService
                        .lerDadosPDF(de: url)

                    // Extrai o texto diretamente dos dados binários.
                    let texto = try leitorPDF.extrairTexto(
                        de: dadosPDF
                    )

                    // Processa os lançamentos sem utilizar arquivos físicos.
                    let processamento = try ProcessadorFaturaService()
                        .processar(dadosPDF: dadosPDF)

                    novasFaturas.append(
                        FaturaImportada(
                            nomeArquivo: url.lastPathComponent,
                            textoExtraido: texto,
                            dadosPDF: dadosPDF
                        )
                    )

                    novosProcessamentos.append(processamento)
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
                    
                    let movimentacoes = processamento.movimentacoes
                    
                    let compras = movimentacoes
                        .filter { $0.tipo == .compra }
                        .map(\.candidato)
                    
                    print("===== INICIANDO CATEGORIZAÇÃO COM IA =====")
                    print("Quantidade de compras: \(compras.count)")

                    let categorias = try await interpretador.categorizar(
                        compras
                    )
                    
                    print("===== CATEGORIZAÇÃO COM IA CONCLUÍDA =====")
                    print("Categorias recebidas: \(categorias.count)")
                    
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
                
                // Reúne os períodos identificados nas faturas.
                let periodosIdentificados = processamentos.compactMap {
                    $0.periodoIdentificado
                }

                // Remove períodos repetidos.
                let periodosDistintos = Set(
                    periodosIdentificados.map {
                        "\($0.ano)-\($0.mes)"
                    }
                )

                // Impede a consolidação de períodos diferentes.
                guard periodosDistintos.count <= 1 else {
                    throw ErroRelatorio.periodosDivergentes
                }

                // Define o período de referência do relatório.
                let calendario = Calendar.current
                let dataAtual = Date.now

                var mesReferencia = calendario.component(.month, from: dataAtual)
                var anoReferencia = calendario.component(.year, from: dataAtual)

                var periodoProvisorio = true

                if let periodo = periodosIdentificados.first {
                    mesReferencia = periodo.mes
                    anoReferencia = periodo.ano

                    // Será provisório se alguma fatura não tiver
                    // seu período identificado.
                    periodoProvisorio =
                        periodosIdentificados.count != processamentos.count
                }

                // Preserva o período original durante a edição.
                if let relatorioEmEdicao,
                   (1...12).contains(relatorioEmEdicao.mesReferencia),
                   relatorioEmEdicao.anoReferencia > 0 {

                    // Evita adicionar uma fatura de outro período.
                    if let periodo = periodosIdentificados.first,
                       (periodo.mes != relatorioEmEdicao.mesReferencia ||
                        periodo.ano != relatorioEmEdicao.anoReferencia) {

                        throw ErroRelatorio.periodosDivergentes
                    }

                    mesReferencia = relatorioEmEdicao.mesReferencia
                    anoReferencia = relatorioEmEdicao.anoReferencia

                    periodoProvisorio =
                        relatorioEmEdicao.periodoProvisorio ||
                        periodosIdentificados.count != processamentos.count
                }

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

                print("===== PERÍODO DO RELATÓRIO =====")
                print("Mês: \(mesReferencia)")
                print("Ano: \(anoReferencia)")
                print("Provisório: \(periodoProvisorio)")

                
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
        
        private func prepararFaturasPermanentes() -> [FaturaPDF] {

            var registros: [FaturaPDF] = []

            for fatura in faturas {

                let registro = FaturaPDF(
                    nomeArquivo: fatura.nomeArquivo,
                    dadosPDF: fatura.dadosPDF
                )

                registros.append(registro)
            }

            return registros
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
            
            let registrosPDF = prepararFaturasPermanentes()
            
            if let relatorioEmEdicao {

                // Atualiza o relatório existente.
                try relatorioRepository.atualizar(
                    relatorioEmEdicao,
                    nome: temporario.nome,
                    lancamentos: lancamentos,
                    faturasPDF: registrosPDF,
                    contexto: contexto
                )
                relatorioEmEdicao.mesReferencia = temporario.mesReferencia
                relatorioEmEdicao.anoReferencia = temporario.anoReferencia
                relatorioEmEdicao.periodoProvisorio = temporario.periodoProvisorio

                try contexto.save()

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
        
        func iniciarEdicao(_ relatorio: Relatorio) throws {

            guard !processando else { return }

            var faturasCarregadas: [FaturaImportada] = []
            var processamentosCarregados: [ResultadoProcessamentoFatura] = []

            for faturaPDF in relatorio.faturasPDF {

                let dadosPDF = faturaPDF.dadosPDF

                let texto = try leitorPDF.extrairTexto(
                    de: dadosPDF
                )

                let processamento = try ProcessadorFaturaService()
                    .processar(dadosPDF: dadosPDF)

                faturasCarregadas.append(
                    FaturaImportada(
                        nomeArquivo: faturaPDF.nomeArquivo,
                        textoExtraido: texto,
                        dadosPDF: dadosPDF,
                        idFaturaSalva: faturaPDF.id
                    )
                )

                processamentosCarregados.append(processamento)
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
        
        enum ErroRelatorio: LocalizedError {
            case valorInvalido(String, String)
            case faturaNaoConciliada(String)
            case periodosDivergentes
            
            var errorDescription: String? {
                switch self {
                    
                case .valorInvalido(let descricao, let valor):
                    return "Valor inválido em \(descricao): \(valor)"
                    
                case .faturaNaoConciliada(let arquivo):
                    return "A fatura \(arquivo) apresenta divergências financeiras e precisa ser revisada."
                    
                case .periodosDivergentes:
                    return "As faturas apresentam períodos de referência diferentes. Verifique os documentos antes de gerar o relatório."
                }
            }
        }

