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

                        BotaoFiltro(ativo: viewModel.filtroAtivo) {

                            Picker("Ano", selection: $viewModel.anoSelecionado) {
                                Text("Todos os anos").tag(Int?.none)

                                ForEach(viewModel.anosDisponiveis(relatorios), id: \.self) { ano in
                                    Text(verbatim: String(ano)).tag(Int?.some(ano))
                                }
                            }

                            Picker("Mês", selection: $viewModel.mesSelecionado) {
                                Text("Todos os meses").tag(Int?.none)

                                ForEach(viewModel.mesesDisponiveis(relatorios), id: \.self) { mes in
                                    Text(viewModel.nomeMes(mes)).tag(Int?.some(mes))
                                }
                            }
                        }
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
//teste
#Preview("Mock filtros ano/mês") {
    RelatoriosView()
        .modelContainer(RelatorioMock.container())
}

#if DEBUG
@MainActor
enum RelatorioMock {

    static func container() -> ModelContainer {

        let container = try! ModelContainer(
            for: Relatorio.self, Lancamento.self, FaturaPDF.self,
            configurations: ModelConfiguration(isStoredInMemoryOnly: true)
        )

        let periodos: [(mes: Int, ano: Int, faturas: Int)] = [
            (11, 2026, 2),
            (3, 2026, 1),
            (1, 2026, 1),
            (12, 2025, 1),
            (11, 2025, 3),
            (10, 2025, 1)
        ]

        for periodo in periodos {

            let relatorio = Relatorio(
                nome: "Fatura \(periodo.mes)/\(periodo.ano)"
            )

            relatorio.mesReferencia = periodo.mes
            relatorio.anoReferencia = periodo.ano

            relatorio.lancamentos = [
                Lancamento(
                    data: "10/\(periodo.mes)/\(periodo.ano)",
                    descricao: "Supermercado",
                    valorCentavos: 25_000 + periodo.mes * 1_000,
                    tipo: "compra",
                    categoria: "Mercado",
                    nomeArquivoOrigem: "mock.pdf"
                ),
                Lancamento(
                    data: "15/\(periodo.mes)/\(periodo.ano)",
                    descricao: "Corrida de app",
                    valorCentavos: 4_500,
                    tipo: "compra",
                    categoria: "Transporte",
                    nomeArquivoOrigem: "mock.pdf"
                ),
                Lancamento(
                    data: "20/\(periodo.mes)/\(periodo.ano)",
                    descricao: "IOF",
                    valorCentavos: 350,
                    tipo: "encargo",
                    categoria: "Outros",
                    nomeArquivoOrigem: "mock.pdf"
                )
            ]

            relatorio.faturasPDF = (1...periodo.faturas).map {
                FaturaPDF(
                    nomeArquivo: "fatura\($0).pdf",
                    dadosPDF: Data()
                )
            }

            container.mainContext.insert(relatorio)
        }

        return container
    }
}
#endif
