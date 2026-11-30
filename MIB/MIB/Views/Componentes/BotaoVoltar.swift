//
//  BotaoVoltar.swift
//  MIB
//
//  Created by Mariana Fracaroli Lopes on 29/11/26.
//

import SwiftUI

struct BotaoVoltar: View {

    @Environment(\.dismiss) private var dismiss

    var body: some View {

        Button {
            dismiss()
        } label: {

            Image(systemName: "arrow.left")
                .font(.system(size: 20, weight: .semibold))
                .foregroundStyle(.titulosSubTitulos)
                .frame(width: 44, height: 44)
                .background(Color("botaoIcone"))
                .clipShape(Circle())
        }
        .buttonStyle(.plain)
    }
}

#Preview {
    BotaoVoltar()
}
