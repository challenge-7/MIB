//
//  BotaoConfig.swift
//  MIB
//
//  Created by Mariana Fracaroli Lopes on 30/11/26.
//

import SwiftUI

struct BotaoOpcoesRelatorio: View {

    var acaoEditar: () -> Void = {}
    var acaoExcluir: () -> Void = {}

    var body: some View {

        Menu {

            Button {
                acaoEditar()
            } label: {
                Label("Editar relatório", systemImage: "pencil")
            }

            Button(role: .destructive) {
                acaoExcluir()
            } label: {
                Label("Excluir relatório", systemImage: "trash")
            }

        } label: {

            Image(systemName: "ellipsis")
                .font(.system(size: 20, weight: .bold))
                .foregroundStyle(Color.black)
                .frame(width: 44, height: 44)
                .background(Color("botaoIcone"))
                .clipShape(Circle())
        }
    }
}

#Preview {
    BotaoOpcoesRelatorio()
        .padding()
}
