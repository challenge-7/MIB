//
//  RelatorioDespesasView.swift
//  MIB
//
//  Created by Mariana Fracaroli Lopes on 30/11/26.
//


import SwiftUI

struct RelatorioDespesasView: View {

    @State private var relatorioSalvo = false

    var body: some View {

        ZStack {
            
            Color.fundo
            .ignoresSafeArea()
            
            VStack(spacing: 0) {

                ScrollView(showsIndicators: false) {

                    VStack(alignment: .leading, spacing: 0) {

                        HStack {
                            
                            BotaoVoltar()

                            Spacer()

                            if relatorioSalvo {
                                BotaoOpcoesRelatorio()
                            }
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

                        CardValorTotalFatura(
                            valorTotal: "R$ 180,00",
                            quantidadeLancamentos: 12)
                        .padding(.bottom, 24)

                        Text("Despesas por categoria")
                            .font(.codecExtraBold(size: 20))
                            .foregroundStyle(Color("titulosSubTitulos"))
                            .padding(.bottom, 24)

                        VStack(spacing: 20) {

                            CardCategoriaRelatorio(
                                categoria: "Alimentação",
                                quantidadeFaturas: 2,
                                valorTotal: "R$ 110,40",
                                nomeIcone: "fork.knife",
                                despesas: [
                                    .init(
                                        valor: "R$ 176,00",
                                        banco: "Banco do Brasil",
                                        estabelecimento: "Padaria Redenção",
                                        data: "12/01/2026"),
                                    .init(
                                        valor: "R$ 1.376,00",
                                        banco: "Santander",
                                        estabelecimento: "Padaria Redenção",
                                        data: "12/01/2026")])

                            CardCategoriaRelatorio(
                                categoria: "Lazer",
                                quantidadeFaturas: 3,
                                valorTotal: "R$ 19,40",
                                nomeIcone: "ticket",
                                despesas: [
                                    .init(
                                        valor: "R$ 19,40",
                                        banco: "Santander",
                                        estabelecimento: "Cinema",
                                        data: "15/01/2026")])
                        }
                    }
                    .padding(.horizontal, 20)
                    .padding(.top, 24)
                    .padding(.bottom, 24)
                }

                if !relatorioSalvo {

                    BotaoPrincipal(titulo: "Salvar relatório") {
                        relatorioSalvo = true
                    }
                    .padding(.horizontal, 40)
                    .padding(.top, 12)
                    .padding(.bottom, 15)
                }
            }
        }
        .toolbar(.hidden, for: .navigationBar)
    }
}

#Preview {
    NavigationStack {
        RelatorioDespesasView()
    }
}
