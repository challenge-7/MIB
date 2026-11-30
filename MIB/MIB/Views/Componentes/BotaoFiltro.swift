//
//  BotaoFiltro.swift
//  MIB
//
//  Created by Mariana Fracaroli Lopes on 27/11/26.
//

import SwiftUI

struct BotaoFiltro: View {

    var body: some View {
        Image(systemName: "line.3.horizontal.decrease")
            .font(.system(size: 20, weight: .bold))
            .foregroundStyle(.titulosSubTitulos)
            .frame(width: 44, height: 44)
            .background(Color("botaoIcone"))
            .clipShape(Circle())
    }
}

#Preview {
    BotaoFiltro()
        .padding()
}

