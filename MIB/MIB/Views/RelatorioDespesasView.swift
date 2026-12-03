//
//  RelatorioDespesasView.swift
//  MIB
//
//  Created by Mariana Fracaroli Lopes on 30/11/26.
//

import SwiftUI
import SwiftData

struct RelatorioDespesasView: View {

    @Environment(\.modelContext) private var contexto

    @ObservedObject var viewModel: ImportacaoViewModel
    @ObservedObject var relatorioViewModel: RelatorioViewModel

    var onSalvar: () -> Void = {}

    @State private var erroSalvamento: String?

    var body: some View {

        ZStack {

            Color.fundo
                .ignoresSafeArea()

            VStack(spacing: 0) {

                ScrollView(showsIndicators: false) {

                    VStack(alignment: .leading, spacing: 0) {

                        // MARK: - Cabeçalho

                        HStack {

                            BotaoVoltar()

                            Spacer()
                        }
                        .padding(.bottom, 16)

                        Text("Relatório das despesas")
                            .font(.codecExtraBold(size: 28))
                            .foregroundStyle(Color("titulosSubTitulos"))
                            .padding(.bottom, 12)

                        Text("JANEIRO 2026")
                            .font(.soraRegular(size: 18))
                            .foregroundStyle(Color("titulosSubTitulos"))
                            .padding(.bottom, 32)

                        // MARK: - Valor total

                        CardValorTotalFatura(
                            valorTotal: formatarValor(
                                relatorioViewModel.totalFaturaCentavos
                            ),
                            quantidadeLancamentos: relatorioViewModel.lancamentos.count
                        )
                        .padding(.bottom, 24)

                        // MARK: - Despesas por categoria

                        Text("Despesas por categoria")
                            .font(.codecExtraBold(size: 20))
                            .foregroundStyle(Color("titulosSubTitulos"))
                            .padding(.bottom, 24)

                        VStack(spacing: 20) {

                            ForEach(
                                relatorioViewModel.comprasPorCategoria.keys.sorted(),
                                id: \.self
                            ) { categoria in

                                let despesas =
                                    relatorioViewModel.comprasPorCategoria[categoria] ?? []

                                let totalCategoria = despesas.reduce(0) {
                                    $0 + $1.valorCentavos
                                }

                                CardCategoriaRelatorio(
                                    categoria: categoria,
                                    valorTotal: formatarValor(totalCategoria),
                                    nomeIcone: "creditcard",
                                    despesas: despesas.map { lancamento in

                                        .init(
                                            valor: formatarValor(lancamento.valorCentavos),
                                            banco: lancamento.nomeArquivoOrigem,
                                            estabelecimento: lancamento.descricao,
                                            data: lancamento.data
                                        )
                                    }
                                )
                            }

                            // MARK: - Encargos financeiros

                            CardEncargosRelatorio(
                                encargos: relatorioViewModel.encargos,
                                totalCentavos: relatorioViewModel.totalEncargosCentavos
                            )
                        }
                    }
                    .padding(.horizontal, 20)
                    .padding(.top, 24)
                    .padding(.bottom, 24)
                }

                // MARK: - Salvamento

                BotaoPrincipal(titulo: "Salvar relatório") {

                    do {

                        guard viewModel.etapa == .previa,
                              viewModel.relatorioTemporario != nil else {

                            erroSalvamento = "Não existe um relatório pronto para salvar."
                            return
                        }

                        try viewModel.concluirRelatorio(
                            contexto: contexto
                        )

                        onSalvar()

                    } catch {

                        erroSalvamento = error.localizedDescription
                    }
                }
                .padding(.horizontal, 40)
                .padding(.top, 12)
                .padding(.bottom, 15)
            }
        }
        .toolbar(.hidden, for: .navigationBar)

        // MARK: - Carregamento dos dados

        .onAppear {

            if let relatorio = viewModel.relatorioTemporario {

                relatorioViewModel.carregarLancamentos(
                    relatorio.lancamentos
                )
            }
        }

        // MARK: - Tratamento de erros

        .alert(
            "Erro ao salvar relatório",
            isPresented: Binding(
                get: {
                    erroSalvamento != nil
                },
                set: { apresentado in
                    if !apresentado {
                        erroSalvamento = nil
                    }
                }
            )
        ) {

            Button("OK", role: .cancel) {
                erroSalvamento = nil
            }

        } message: {

            Text(erroSalvamento ?? "")
        }
    }

    // MARK: - Formatação

    private func formatarValor(_ valorCentavos: Int) -> String {

        (Double(valorCentavos) / 100)
            .formatted(
                .currency(code: "BRL")
                    .locale(Locale(identifier: "pt_BR"))
            )
    }
}

#Preview {

    NavigationStack {

        RelatorioDespesasView(
            viewModel: ImportacaoViewModel(),
            relatorioViewModel: RelatorioViewModel()
        )
    }
}
