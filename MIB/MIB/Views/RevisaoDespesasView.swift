//
//  RevisaoDespesasView.swift
//  MIB
//
//  Created by Mariana Fracaroli Lopes on 30/11/26.
//

import SwiftUI

struct RevisaoDespesasView: View {

    @ObservedObject var viewModel: ImportacaoViewModel
    var onGerarRelatorio: () -> Void = {}

    // Lançamentos classificados como compras
//    private var compras: [LancamentoTemporario] {
//        viewModel.relatorioTemporario?.lancamentos.filter {
//            $0.tipo == "compra"
//        } ?? []
//    }

    // Lançamentos identificados como encargos financeiros
    private var encargos: [LancamentoTemporario] {
        viewModel.relatorioTemporario?.lancamentos.filter {
            $0.tipo == "encargo"
        } ?? []
    }

    var body: some View {

        ZStack {

            Color.fundo
                .ignoresSafeArea()

            VStack(spacing: 0) {

                ScrollView(showsIndicators: false) {

                    VStack(alignment: .leading, spacing: 5) {

                        HStack {
                            BotaoVoltar()

                            Spacer()

                            BotaoFiltro(ativo: viewModel.categoriaFiltro != nil) {

                                Picker("Categoria", selection: $viewModel.categoriaFiltro) {
                                    Text("Todas").tag(String?.none)

                                    ForEach(viewModel.categoriasDisponiveis, id: \.self) { categoria in
                                        Label(categoria, systemImage: IconeCategoria.nome(para: categoria))
                                            .tag(String?.some(categoria))
                                    }
                                }
                            }
                        }
                        .padding(.top, 10)
                        .padding(.bottom, 12)

                        Text("Revisar despesas")
                            .font(.codecExtraBold(size: 28))
                            .foregroundStyle(Color("titulosSubTitulos"))
                            .padding(.bottom, 12)

                        Text("Ajuste categorias se necessário.")
                            .font(.codecRegular(size: 18))
                            .foregroundStyle(Color("titulosSubTitulos"))
                            .padding(.bottom, 32)

                        // MARK: - Compras

                        VStack(spacing: 20) {

                            ForEach(viewModel.comprasFiltradas) { lancamento in

                                CardDespesa(
                                    valor: formatarValor(lancamento.valorCentavos),
                                    estabelecimento: lancamento.descricao,
                                    data: lancamento.data,

                                    categoria: Binding(
                                        get: {
                                            viewModel.relatorioTemporario?
                                                .lancamentos
                                                .first(where: {
                                                    $0.id == lancamento.id
                                                })?
                                                .categoria ?? lancamento.categoria
                                        },

                                        set: { novaCategoria in
                                            viewModel.atualizarCategoria(
                                                id: lancamento.id,
                                                categoria: novaCategoria
                                            )
                                        }
                                    )
                                )
                            }

                            // MARK: - Encargos financeiros

                            if !encargos.isEmpty {

                                VStack(alignment: .leading, spacing: 12) {

                                    Text("Encargos da fatura")
                                        .font(.codecExtraBold(size: 18))

                                    Text(
                                        "São cobranças adicionais do banco, como juros, multas e impostos. Não representam compras realizadas por você."
                                    )
                                    .font(.soraRegular(size: 12))
                                    .foregroundStyle(.secondary)

                                    ForEach(encargos) { encargo in

                                        HStack(spacing: 12) {

                                            Text(encargo.descricao)
                                                .font(.soraRegular(size: 12))
                                                .foregroundStyle(.primary)

                                            Spacer(minLength: 8)

                                            Text(formatarValor(encargo.valorCentavos))
                                                .font(.soraSemiBold(size: 12))
                                                .foregroundStyle(.primary)
                                        }
                                    }
                                }
                                .padding(16)
                                .frame(
                                    maxWidth: .infinity,
                                    alignment: .leading
                                )
                                .background(Color.cardRelatorios)
                                .clipShape(
                                    RoundedRectangle(cornerRadius: 16)
                                )
                            }
                        }
                    }
                    .padding(.horizontal, 20)
                    .padding(.top, 6)
                    .padding(.bottom, 24)
                }

                BotaoPrincipal(titulo: "Gerar Relatório") {

                    viewModel.visualizarRelatorio()

                    if viewModel.etapa == .previa {
                        onGerarRelatorio()
                    }
                }
                .padding(.horizontal, 40)
                .padding(.top, 12)
                .padding(.bottom, 10)
            }
        }
        .toolbar(.hidden, for: .navigationBar)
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
        RevisaoDespesasView(
            viewModel: ImportacaoViewModel()
        )
    }
}
