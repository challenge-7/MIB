//
//  RelatoriosView.swift
//  MIB
//
//  Created by Mariana Fracaroli Lopes on 27/11/26.
//


import SwiftUI

struct RelatoriosView: View {
  
    //dados temporarios ta gente pode tirar
    private let historico = [
        (ano: 2026, meses: [
            (nome: "Março", quantidade: 3, valor: "R$ 1.980,40"),
            (nome: "Fevereiro", quantidade: 2, valor: "R$ 1.307,60"),
            (nome: "Janeiro", quantidade: 2, valor: "R$ 1.290,20")
        ]),
        (ano: 2025, meses: [
            (nome: "Dezembro", quantidade: 3, valor: "R$ 1.980,40"),
            (nome: "Novembro", quantidade: 2, valor: "R$ 1.307,60")
        ])
    ]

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
                            .font(.codecExtraBold(size: 30))                          .foregroundStyle(Color.titulosSubTitulos)
                        Spacer()
                        
                        BotaoAdicionar()
                        
                        BotaoFiltro()
                    }
                    .padding(.top, 70)

                    VStack(alignment: .leading, spacing: 25) {

                        ForEach(historico, id: \.ano) { grupo in
                            VStack(alignment: .leading, spacing: 16) {

                                Text(verbatim: String(grupo.ano))
                                    .font(.soraBold(size: 20))                                .foregroundStyle(Color.titulosSubTitulos)

                                VStack(spacing: 18) {
                                ForEach(grupo.meses, id: \.nome) { mes in
                                MesRelatorioCard(mes: mes.nome, quantidadeFaturas: mes.quantidade, valorTotal: mes.valor)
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
}

#Preview {
    RelatoriosView()
}
