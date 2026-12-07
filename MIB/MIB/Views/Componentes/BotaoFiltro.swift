//
//  BotaoFiltro.swift
//  MIB
//
//  Created by Mariana Fracaroli Lopes on 27/11/26.
//

import SwiftUI

struct BotaoFiltro<Opcoes: View>: View {

    var ativo: Bool = false
    @ViewBuilder var opcoes: () -> Opcoes

    var body: some View {
        Menu {
            opcoes()
        } label: {
            Image(systemName: "line.3.horizontal.decrease")
                .font(.system(size: 20, weight: .bold))
                .foregroundStyle(.black)
                .frame(width: 44, height: 44)
                .background(Color.botaoIcone)
                .clipShape(Circle())
                .overlay(alignment: .topTrailing) {
                    if ativo {
                        Circle()
                            .fill(Color.accentColor)
                            .frame(width: 12, height: 12)
                    }
                }
        }
    }
}

#Preview {
    BotaoFiltro(ativo: true) {
        Button("Opção") {}
    }
    .padding()
}
