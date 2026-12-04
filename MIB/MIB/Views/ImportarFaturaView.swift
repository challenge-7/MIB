//
//  ImportarFaturaView.swift
//  MIB
//
//  Created by Mariana Fracaroli Lopes on 29/11/26.
//

import SwiftUI
import UniformTypeIdentifiers

struct ImportarFaturaView: View {

    @ObservedObject var viewModel: ImportacaoViewModel
    var onRevisar: () -> Void = {}

    @State private var mostrarArquivos = false
    @State private var erroImportacao: String?

    var body: some View {

        ZStack {

            Image("fundoImportarPDF")
                .resizable()
                .scaledToFill()
                .ignoresSafeArea()

            VStack(spacing: 0) {

                ScrollView(showsIndicators: false) {

                    VStack(alignment: .leading, spacing: 0) {

                        BotaoFechar()
                            .padding(.top, 10)
                            .padding(.bottom, 12)

                        Text(
                            viewModel.relatorioEmEdicao != nil
                                ? "Editar relatório"
                                : "Criar relatório"
                        )
                            .font(.codecExtraBold(size: 28))
                            .foregroundStyle(Color("titulosSubTitulos"))
                            .padding(.bottom, 12)

                        Text("Selecione o PDF da sua fatura")
                            .font(.codecRegular(size: 18))
                            .foregroundStyle(Color("titulosSubTitulos"))
                            .padding(.bottom, 20)

                        Text("O processamento das suas faturas acontece no próprio dispositivo. Seus arquivos não são enviados ou compartilhados com terceiros.")
                            .font(.codecRegular(size: 12))
                            .foregroundStyle(.black)
                            .padding(14)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .background(Color.aviso)
                            .clipShape(RoundedRectangle(cornerRadius: 10))
                            .padding(.bottom, 26)

                        if !viewModel.faturas.isEmpty {

                            CardFaturaAdicionada(
                                arquivos: viewModel.faturas,
                                onRemover: { id in
                                    viewModel.removerFatura(id: id)
                                }
                            )
                            .padding(.bottom, 16)
                        }

                        Button {
                            mostrarArquivos = true
                        } label: {
                            CardImportarPDF()
                        }
                        .buttonStyle(.plain)

                        // Exibe mensagens de erro do processamento.
                        if viewModel.mensagem.hasPrefix("Erro") {

                            Text(viewModel.mensagem)
                                .font(.soraRegular(size: 14))
                                .foregroundStyle(.red)
                                .padding(.top, 16)
                        }
                    }
                    .padding(.horizontal, 20)
                    .padding(.top, 40)
                    .padding(.bottom, 24)
                }

                if viewModel.processando {

                    VStack(spacing: 8) {

                        ProgressView(value: viewModel.progresso)

                        Text("Analisando suas faturas...")
                            .font(.soraRegular(size: 14))
                            .foregroundStyle(.secondary)
                    }
                    .padding(.horizontal, 32)
                    .padding(.bottom, 12)
                }

                BotaoPrincipal(titulo: "Revisar") {
                    Task { @MainActor in

                        print("===== BOTÃO REVISAR =====")

                        await viewModel.analisarFaturas()
                        if let relatorio = viewModel.relatorioTemporario {

                            print("===== LANÇAMENTOS DO RELATÓRIO =====")
                            print("Total: \(relatorio.lancamentos.count)")

                            for lancamento in relatorio.lancamentos {

                                print("""
                                ------------------------
                                Descrição: \(lancamento.descricao)
                                Valor: \(lancamento.valorCentavos)
                                Tipo: \(lancamento.tipo)
                                Categoria: \(lancamento.categoria)
                                """)
                            }
                        }

                        
                        guard viewModel.etapa == .revisao else {
                            return
                        }

                        onRevisar()
                    }
                }
                .disabled(
                    viewModel.faturas.isEmpty ||
                    viewModel.processando
                )
                .padding(.horizontal, 32)
                .padding(.top, 12)
                .padding(.bottom, 50)
            }
        }
        .toolbar(.hidden, for: .navigationBar)
        .fileImporter(
            isPresented: $mostrarArquivos,
            allowedContentTypes: [.pdf],
            allowsMultipleSelection: true
        ) { resultado in

            do {
                let urls = try resultado.get()

                viewModel.importarPDFs(urls)

            } catch {
                erroImportacao = error.localizedDescription
            }
        }
        .alert(
            "Erro ao selecionar PDF",
            isPresented: Binding(
                get: { erroImportacao != nil },
                set: {
                    if !$0 {
                        erroImportacao = nil
                    }
                }
            )
        ) {
            Button("OK", role: .cancel) {
                erroImportacao = nil
            }
        } message: {
            Text(erroImportacao ?? "")
        }
    }
}

#Preview {
    NavigationStack {
        ImportarFaturaView(
            viewModel: ImportacaoViewModel()
        )
    }
}
