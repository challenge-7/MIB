//
//  RelatoriosView.swift
//  MIB
//
//  Created by Mariana Fracaroli Lopes on 27/11/26.
//

import SwiftUI
import SwiftData

struct RelatoriosView: View {
    
    @Environment(\.modelContext)
    private var contexto
    
    @Query(
        sort: \Relatorio.dataCriacao,
        order: .reverse
    )
    private var relatorios: [Relatorio]
    
    @StateObject private var viewModel = RelatorioViewModel()
    
    var onAdicionar: () -> Void = {}
    var onSelecionarMes: (Int, Int) -> Void = { _, _ in }
    
    /// Mês que aguarda a confirmação do usuário para ser excluído.
    @State private var mesParaExcluir: MesParaExcluir?
    
    private struct MesParaExcluir {
        let ano: Int
        let mes: Int
    }
    
    private var historico: [AnoHistorico] {
        viewModel.agruparHistorico(relatorios)
    }
    
    var body: some View {
        
        ZStack {
            
            Image("fundoRelatorios")
                .resizable()
                .scaledToFill()
                .ignoresSafeArea()
            
            VStack(alignment: .center, spacing: 34) {
                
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
                    
                    Spacer()
                    
                    VStack(alignment: .center) {
                        
                        Text("Nenhum relatório")
                            .font(.codecBold(size: 24))
                            .foregroundStyle(Color.titulosSubTitulos)
                        
                        Text("""
                            Toque no botão de + para
                            importar uma fatura e criar
                            o seu primeiro relatório
                            """)
                        .font(.soraRegular(size: 16))
                        .foregroundStyle(.secondary)
                        .multilineTextAlignment(.center)
                        
                    }
                    .padding(.bottom, 24)
                    
                    Spacer()
                    
                } else {
                    ScrollView(showsIndicators: false) {
                        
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
                                                },
                                                onExcluir: {
                                                    mesParaExcluir = MesParaExcluir(
                                                        ano: grupo.ano,
                                                        mes: mes.numero
                                                    )
                                                }
                                            )
                                        }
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
        .alert(
            "Excluir relatório?",
            isPresented: Binding(
                get: { mesParaExcluir != nil },
                set: { apresentado in
                    if !apresentado {
                        mesParaExcluir = nil
                    }
                }
            ),
            presenting: mesParaExcluir
        ) { alvo in
            
            Button("Cancelar", role: .cancel) {}
            
            Button("Excluir", role: .destructive) {
                excluirMes(ano: alvo.ano, mes: alvo.mes)
            }
            
        } message: { _ in
            Text(
                "Esta ação excluirá permanentemente o relatório e suas faturas. Não será possível desfazê-la."
            )
        }
    }
    
    /// Localiza o relatório do mês e chama a exclusão do ViewModel.
    private func excluirMes(ano: Int, mes: Int) {
        guard let relatorio = relatorios.first(where: {
            $0.anoReferencia == ano &&
            $0.mesReferencia == mes
        }) else { return }
        
        _ = viewModel.excluir(relatorio, contexto: contexto)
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
