//
//  ImportarFaturaView.swift
//  MIB
//
//  Created by Mariana Fracaroli Lopes on 29/11/26.
//

import SwiftUI

struct ImportarFaturaView: View {

    var arquivosSelecionados: [String] = []

    @State private var mostrarRevisao = false

    var body: some View {

        ZStack {

            Image("fundoImportarPDF")
                .resizable()
                .scaledToFill()
                .ignoresSafeArea()

            VStack(spacing: 0) {

                ScrollView(showsIndicators: false) {

                    VStack(alignment: .leading, spacing: 0) {

                        BotaoVoltar()
                            .padding(.top, 10)
                            .padding(.bottom, 12)

                        Text("Importar fatura")
                            .font(.system(size: 30, weight: .bold))
                            .foregroundStyle(Color("titulosSubTitulos"))
                            .padding(.bottom, 12)

                        Text("Selecione o PDF da sua fatura")
                            .font(.system(size: 20, weight: .regular))
                            .foregroundStyle(Color("titulosSubTitulos"))
                            .padding(.bottom, 20)

                        Text("O processamento das suas faturas acontece no próprio dispositivo. Seus arquivos não são enviados ou compartilhados com terceiros.")
                            .font(.system(size: 14, weight: .regular))
                            .foregroundStyle(.black)
                            .padding(14)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .background(Color("botaoIcone").opacity(0.55))
                            .clipShape(RoundedRectangle(cornerRadius: 10))
                            .padding(.bottom, 26)

                        if !arquivosSelecionados.isEmpty {

                            CardFaturaAdicionada(
                                arquivos: arquivosSelecionados
                            )
                            .padding(.bottom, 16)
                        }

                        CardImportarPDF()
                    }
                    .padding(.horizontal, 28)
                    .padding(.top, 40)
                    .padding(.bottom, 24)
                }

                BotaoPrincipal {
                    mostrarRevisao = true
                }
                .padding(.horizontal, 32)
                .padding(.top, 12)
                .padding(.bottom, 50)
            }
        }
        .toolbar(.hidden, for: .navigationBar)
        .navigationDestination(isPresented: $mostrarRevisao) {
            RevisaoDespesasView()
        }
    }
}

#Preview {
    NavigationStack {
        ImportarFaturaView()
    }
}

