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

    private var mensagemErroAtual: String? {
        erroSalvamento ?? relatorioViewModel.mensagemErro
    }

    var body: some View {
        NavigationStack{
            Group {
                switch viewModel.etapa {
                case .importacao:
                    telaImportacao

                case .revisao:
                    RevisaoView(viewModel: viewModel)

                case .previa:
                    if let temporario = viewModel.relatorioTemporario {
                        RelatorioView(
                            nome: temporario.nome,
                            lancamentos: temporario.lancamentos,
                            onConcluir: {
                                viewModel.salvarRelatorio(contexto: contexto)
                            },
                            onVoltar: { viewModel.voltarParaRevisao() }
                        )
                    }
                }
            }
            .navigationTitle("MIB")
            .fileImporter(
                isPresented: $mostrarArquivos,
                allowedContentTypes: [.pdf],
                allowsMultipleSelection: true
            ) { resultado in
                do {
                    let urls = try resultado.get()
                    viewModel.importarPDFs(urls)
                } catch {
                    erroSalvamento = error.localizedDescription
                }
            }
            .alert(
                "Erro",
                isPresented: Binding(
                    get: { mensagemErroAtual != nil },
                    set: {
                        if !$0 {
                            erroSalvamento = nil
                            relatorioViewModel.mensagemErro = nil
                        }
                    }
                )
            ) {
                Button("OK", role: .cancel) {
                    erroSalvamento = nil
                    relatorioViewModel.mensagemErro = nil
                }
            } message: {
                Text(mensagemErroAtual ?? "")
            }
            .toolbar {
                if viewModel.etapa != .importacao ||
                   viewModel.relatorioEmEdicao != nil {
                    ToolbarItem(placement: .topBarTrailing) {
                        Button("Descartar", role: .destructive) {
                            mostrarDescarte = true
                        }
                    }
                }
            }
            .confirmationDialog(
                "Descartar relatório?",
                isPresented: $mostrarDescarte
            ) {
                Button("Descartar", role: .destructive) {
                    viewModel.descartar()
                }
            } message: {
                Text("As alterações não serão salvas.")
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

                                        print("===== EDIÇÃO INICIADA =====")
                                        print("Relatório: \(relatorio.nome)")
                                        print("Faturas carregadas: \(viewModel.faturas.count)")

                                        return true

                                    } catch {
                                        erroSalvamento = error.localizedDescription

                                        print("===== ERRO AO INICIAR EDIÇÃO =====")
                                        print(error.localizedDescription)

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
