//
//  CardValorTotalFatura.swift
//  MIB
//
//  Created by Mariana Fracaroli Lopes on 30/11/26.
//

import SwiftUI

struct CardValorTotalFatura: View {

    let valorTotal: String
    let quantidadeLancamentos: Int

    var body: some View {

        VStack(alignment: .leading, spacing: 8) {

            Text("Valor total da fatura")
                .font(.codecRegular(size: 13))
                .foregroundStyle(.white)

            Text(valorTotal)
                .font(.soraMedium(size: 30))
                .foregroundStyle(.white)

            Text("\(quantidadeLancamentos) lançamentos identificados")
                .font(.soraRegular(size: 11))
                .foregroundStyle(.white.opacity(0.8))
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(16)
        .background(Color.valorFatura)
        .clipShape(RoundedRectangle(cornerRadius: 13))
    }
}

#Preview {
    CardValorTotalFatura(
        valorTotal: "R$ 180,00",
        quantidadeLancamentos: 12)
    .padding()
}

