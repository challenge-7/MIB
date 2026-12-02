//
//  BotaoAdicionar.swift
//  MIB
//
//  Created by Mariana Fracaroli Lopes on 02/12/26.
//

import SwiftUI

struct BotaoAdicionar: View {

    var acao: () -> Void = {}

    var body: some View {
        Button {
            acao()
        } label: {
            Image(systemName: "plus")
                .font(.system(size: 20, weight: .bold))
                .foregroundStyle(.secundaria)
                .frame(width: 44, height: 44)
                .background(Color("botaoPrimario"))
                .clipShape(Circle())
        }
        .buttonStyle(.plain)
    }
}

#Preview {
    BotaoAdicionar()
}
