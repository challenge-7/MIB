import SwiftUI
import SwiftData
import UniformTypeIdentifiers

struct ContentView: View {

    @Environment(\.modelContext)
    private var contexto

    @Query(sort: \Relatorio.dataCriacao, order: .reverse)
    private var relatoriosSalvos: [Relatorio]
    @StateObject private var viewModel = ImportacaoViewModel()
    @StateObject private var relatorioViewModel = RelatorioViewModel()
    @State private var mostrarArquivos = false
    @State private var mostrarDescarte = false
    @State private var erroSalvamento: String?
    @State private var caminhoNavegacao: [RotaMIB] = []

    private var mensagemErroAtual: String? {
        erroSalvamento ?? relatorioViewModel.mensagemErro
    }

    var body: some View {

        NavigationStack(path: $caminhoNavegacao) {

            RelatoriosView(
                onAdicionar: {
                    caminhoNavegacao.append(.importacao)
                },
                onSelecionarMes: { ano, mes in
                    caminhoNavegacao.append(
                        .relatorioSalvo(ano: ano, mes: mes)
                    )
                }
            )
            .navigationDestination(for: RotaMIB.self) { rota in

                switch rota {

                case .importacao:

                    ImportarFaturaView(
                        viewModel: viewModel,
                        onRevisar: {
                            caminhoNavegacao.append(.revisao)
                        }
                    )

                case .revisao:
                    RevisaoDespesasView(
                        viewModel: viewModel,
                        onGerarRelatorio: {
                            caminhoNavegacao.append(.previa)
                        }
                    )
                    
                case .previa:
                    RelatorioDespesasView(
                        viewModel: viewModel,
                        relatorioViewModel: relatorioViewModel,
                        onSalvar: {
                            caminhoNavegacao = []
                        }
                    )
                
                case .relatorioSalvo(let ano, let mes):

                    if let relatorio = relatoriosSalvos.first(where: {
                        $0.anoReferencia == ano &&
                        $0.mesReferencia == mes
                    }) {

                        RelatorioDespesasView(
                            viewModel: viewModel,
                            relatorioViewModel: relatorioViewModel,
                            relatorioSalvo: relatorio,

                            onEditar: {
                                do {
                                    // Carrega os PDFs e os dados do relatório salvo.
                                    try viewModel.iniciarEdicao(relatorio)

                                    // Substitui a navegação atual pelo fluxo de edição.
                                    caminhoNavegacao = [.importacao]

                                } catch {
                                    erroSalvamento = error.localizedDescription
                                }
                            },

                            
                            onExcluir: {
                                let excluido = relatorioViewModel.excluir(
                                    relatorio,
                                    contexto: contexto
                                )

                                if excluido {
                                    caminhoNavegacao = []
                                } else {
                                    erroSalvamento = relatorioViewModel.mensagemErro
                                }
                            }
                        )

                    } else {
                        
                        ContentUnavailableView(
                            "Relatório não encontrado",
                            systemImage: "doc.text.magnifyingglass",
                            description: Text(
                                "Não foi possível localizar o relatório deste período."
                            )
                        )
                    }
                    
                    
                }
            }
        }
        .onChange(of: caminhoNavegacao) { caminhoAnterior, caminhoAtual in

            // Verifica se o usuário retornou à tela inicial.
            let retornouAoInicio = !caminhoAnterior.isEmpty
                && caminhoAtual.isEmpty

            // Descarta os dados temporários somente
            // quando existe uma edição em andamento.
            if retornouAoInicio && viewModel.relatorioEmEdicao != nil {
                viewModel.descartar()
            }
        }

    }

    private var telaImportacao: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {

                Text("Suas faturas, uma só visão.")
                    .font(.title2.bold())

                Text(viewModel.mensagem)
                    .foregroundStyle(.secondary)

                Button {
                    mostrarArquivos = true
                } label: {
                    Label(
                        "Importar faturas",
                        systemImage: "doc.badge.plus"
                    )
                }
                .buttonStyle(.borderedProminent)
                .disabled(viewModel.processando)

                ForEach(viewModel.faturas) { fatura in

                    HStack {

                        Label(
                            fatura.nomeArquivo,
                            systemImage: "doc.text"
                        )
                        .font(.subheadline)

                        Spacer()

                        Button(role: .destructive) {
                            viewModel.removerFatura(id: fatura.id)
                        } label: {
                            Image(systemName: "minus.circle")
                                .foregroundStyle(.red)
                        }
                        .disabled(viewModel.processando)

                    }
                }

                if !viewModel.faturas.isEmpty {
                    Button {
                        Task {
                            await viewModel.analisarFaturas()
                        }
                    } label: {
                        Text("Gerar relatório")
                            .frame(maxWidth: .infinity)
                    }
                    .buttonStyle(.borderedProminent)
                    .disabled(viewModel.processando)
                }

                if viewModel.processando {
                    VStack(alignment: .leading, spacing: 8) {
                        ProgressView(value: viewModel.progresso)

                        Text("Interpretando as faturas...")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                }

                Divider()

                Text("Histórico de relatórios")
                    .font(.title2.bold())

                if relatoriosSalvos.isEmpty {
                    ContentUnavailableView(
                        "Nenhum relatório salvo",
                        systemImage: "doc.text",
                        description: Text(
                            "Seus relatórios concluídos aparecerão aqui."
                        )
                    )
                } else {
                    ForEach(relatoriosSalvos) { relatorio in
                        NavigationLink {
                            RelatorioView(
                                nome: relatorio.nome,
                                lancamentos: relatorio.lancamentos.map {
                                    LancamentoTemporario(
                                        data: $0.data,
                                        descricao: $0.descricao,
                                        valorCentavos: $0.valorCentavos,
                                        tipo: $0.tipo,
                                        categoria: $0.categoria,
                                        nomeArquivoOrigem: $0.nomeArquivoOrigem
                                    )
                                },
                                onExcluir: {
                                    relatorioViewModel.excluir(
                                        relatorio,
                                        contexto: contexto
                                    )
                                },
                                onEditar: {
                                    do {
                                        try viewModel.iniciarEdicao(relatorio)

                                        return true

                                    } catch {
                                        erroSalvamento = error.localizedDescription
                                        return false
                                    }
                                })
                        } label: {
                            HStack {
                                Image(systemName: "doc.text")

                                VStack(alignment: .leading) {
                                    Text(relatorio.nome)
                                        .font(.headline)

                                    Text(relatorio.dataCriacao, style: .date)
                                        .font(.caption)
                                }

                                Spacer()

                                Image(systemName: "chevron.right")
                            }
                            .padding()
                        }
                        .buttonStyle(.plain)
                    }
                }
            }
            .padding()
        }
    }
}
private enum RotaMIB: Hashable {
    case importacao
    case revisao
    case previa
    case relatorioSalvo(ano: Int, mes: Int)
}
