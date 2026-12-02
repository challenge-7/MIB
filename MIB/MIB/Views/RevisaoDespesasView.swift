//
//  RevisaoDespesasView.swift
//  MIB
//
//  Created by Mariana Fracaroli Lopes on 30/11/26.
//

import SwiftUI

struct RevisaoDespesasView: View {

    //dados temporarios ta galerinha pode tirar
    @State private var categoria1 = "Lazer"
    @State private var categoria2 = "Alimentação"
    @State private var categoria3 = "Transporte"
    @State private var categoria4 = "Outros"

    var body: some View {

        ZStack {
            
            Color.fundo
            .ignoresSafeArea()

            VStack(spacing: 0) {

                ScrollView(showsIndicators: false) {

                    VStack(alignment: .leading, spacing: 5) {
                        
                        HStack{
                            
                            BotaoVoltar()
                                 
                            Spacer()
                            
                            BotaoFiltro()
                            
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

                        VStack(spacing: 20) {

                            CardDespesa(
                                valor: "R$ 1.890,60",
                                estabelecimento: "Americanas",
                                data: "10/01/2026",
                                nomeIcone: "ticket",
                                categoria: $categoria1
                            )

                            CardDespesa(
                                valor: "R$ 1.890,60",
                                estabelecimento: "Osnir",
                                data: "04/01/2026",
                                nomeIcone: "fork.knife",
                                categoria: $categoria2
                            )

                            CardDespesa(
                                valor: "R$ 1.890,60",
                                estabelecimento: "SP T",
                                data: "24/01/2026",
                                nomeIcone: "car",
                                categoria: $categoria3
                            )

                            CardDespesa(
                                valor: "R$ 1.890,60",
                                estabelecimento: "Rodrigo Silva",
                                data: "01/01/2026",
                                nomeIcone: "globe",
                                categoria: $categoria4)
                        }
                    }
                    .padding(.horizontal, 20)
                    .padding(.top, 6)
                    .padding(.bottom, 24)
                }

                BotaoPrincipal(titulo: "Gerar Relatório") {
                }
                .padding(.horizontal, 40)
                .padding(.top, 12)
                .padding(.bottom, 10)
            }
        }
        .toolbar(.hidden, for: .navigationBar)
    }
}

#Preview {
    NavigationStack {
        RevisaoDespesasView()
    }
}
