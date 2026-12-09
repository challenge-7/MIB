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
                                    data: formatarData(
                                        lancamento.data,
                                        mesReferencia: viewModel.relatorioTemporario?.mesReferencia,
                                        anoReferencia: viewModel.relatorioTemporario?.anoReferencia
                                    ),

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
        .deslizarParaVoltar() 
    }

    // MARK: - Formatação

    private func formatarValor(_ valorCentavos: Int) -> String {
        (Double(valorCentavos) / 100)
            .formatted(
                .currency(code: "BRL")
                    .locale(Locale(identifier: "pt_BR"))
            )
    }
    
    private func formatarData(
        _ data: String,
        mesReferencia: Int?,
        anoReferencia: Int?
    ) -> String {

        let partes = data.split(separator: "/")

        // Mantém datas que já possuem o ano.
        guard partes.count == 2,
              let mes = Int(partes[1]),
              let anoReferencia,
              (1...12).contains(mes) else {
            return data
        }

        var ano = anoReferencia

        // Uma fatura de janeiro pode conter compras de dezembro
        // do ano anterior.
        if let mesReferencia,
           mes > mesReferencia {
            ano -= 1
        }

        return "\(data)/\(ano)"
    }

}

#Preview {
    NavigationStack {
        RevisaoDespesasView(
            viewModel: ImportacaoViewModel()
        )
    }
}
