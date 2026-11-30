//
//  BotaoPrincipal.swift
//  MIB
//
//  Created by Mariana Fracaroli Lopes on 29/11/26.
//


import SwiftUI

struct BotaoPrincipal: View {

    var titulo: String = "Revisar"
    var acao: () -> Void = {}

    var body: some View {

        Button {
            acao()
        } label: {

            Text(titulo)
                .font(.system(size: 16, weight: .bold))
                .foregroundStyle(.secundaria)
                .frame(maxWidth: .infinity)
                .frame(height: 44)
                .background(Color("botaoPrimario"))
                .clipShape(Capsule())
        }
        .buttonStyle(.plain)
    }
}

#Preview {
        BotaoPrincipal()
        .padding(.horizontal, 24)
    .padding()
}
