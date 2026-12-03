//
//  RelatoriosView.swift
//  MIB
//
//  Created by Mariana Fracaroli Lopes on 27/11/26.
//

import SwiftUI
import SwiftData

struct RelatoriosView: View {

    @Query(
        sort: \Relatorio.dataCriacao,
        order: .reverse
    )
    private var relatorios: [Relatorio]

    @StateObject private var viewModel = RelatorioViewModel()

    var onAdicionar: () -> Void = {}
    var onSelecionarMes: (Int, Int) -> Void = { _, _ in }

    private var historico: [AnoHistorico] {
        viewModel.agruparHistorico(relatorios)
    }

    var body: some View {

        ZStack {

            Image("fundoRelatorios")
                .resizable()
                .scaledToFill()
                .ignoresSafeArea()

            ScrollView(showsIndicators: false) {

                VStack(alignment: .leading, spacing: 34) {

                    HStack {

                        Text("MIB")
                            .font(.codecExtraBold(size: 30))
                            .foregroundStyle(Color.titulosSubTitulos)

                        Spacer()

                        BotaoAdicionar {
                            onAdicionar()
                        }

                        BotaoFiltro()
                    }
                    .padding(.top, 70)

                    if historico.isEmpty {

                        VStack(alignment: .leading, spacing: 12) {

                            Text("Nenhum relatório ainda")
                                .font(.codecBold(size: 20))
                                .foregroundStyle(Color.titulosSubTitulos)

                            Text("Toque no botão + para importar uma fatura e criar seu primeiro relatório.")
                                .font(.soraRegular(size: 14))
                                .foregroundStyle(.secondary)
                        }
                        .padding(.top, 30)

                    } else {

                        VStack(alignment: .leading, spacing: 25) {

                            ForEach(historico) { grupo in

                                VStack(alignment: .leading, spacing: 16) {

                                    Text(verbatim: String(grupo.ano))
                                        .font(.soraBold(size: 20))
                                        .foregroundStyle(Color.titulosSubTitulos)

                                    VStack(spacing: 18) {

                                        ForEach(grupo.meses) { mes in

                                            MesRelatorioCard(
                                                mes: mes.nome,
                                                quantidadeFaturas: mes.quantidade,
                                                valorTotal: formatarValor(mes.valorTotalCentavos),
                                                onSelecionar: {
                                                    onSelecionarMes(grupo.ano, mes.numero)
                                                }
                                            )
                                        }
                                    }
                                }
                            }
                        }
                    }
                }
                .padding(.horizontal, 20)
                .padding(.bottom, 30)
            }
        }
    }

    private func formatarValor(_ valorCentavos: Int) -> String {
        (Double(valorCentavos) / 100)
            .formatted(
                .currency(code: "BRL")
                    .locale(Locale(identifier: "pt_BR"))
            )
    }
}

#Preview {
    RelatoriosView()
        .modelContainer(
            for: [Relatorio.self, Lancamento.self, FaturaPDF.self],
            inMemory: true
        )
}
