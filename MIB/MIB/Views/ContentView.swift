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
            
            // Limpa a importação (faturas, relatório temporário e edição)
            // sempre que o usuário volta para a tela inicial.
            if retornouAoInicio {
                viewModel.descartar()
            }
        }
    }
}

private enum RotaMIB: Hashable {
    case importacao
    case revisao
    case previa
    case relatorioSalvo(ano: Int, mes: Int)
}
