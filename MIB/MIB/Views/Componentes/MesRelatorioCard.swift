//
//  MesRelatorioCard.swift
//  MIB
//
//  Created by Mariana Fracaroli Lopes on 27/11/26.
//

import SwiftUI

struct MesRelatorioCard: View {
    
    let mes: String
    let quantidadeFaturas: Int
    let valorTotal: String
    
    var body: some View {
        HStack(alignment: .center) {

            VStack(alignment: .leading, spacing: 22) {
                Text(mes)
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundStyle(Color.titulosSubTitulos)

                Text("\(quantidadeFaturas) faturas")
                    .font(.system(size: 12, weight: .regular))
                    .foregroundStyle(.primaria)
            }

            Spacer()

            HStack(spacing: 10) {
                Text(valorTotal)
                    .font(.system(size: 12, weight: .bold))
                    .foregroundStyle(.primaria)

                Image(systemName: "chevron.right")
                    .font(.system(size: 16, weight: .medium))
                    .foregroundStyle(Color.primaria)
            }
        }
        .padding(16)
        .frame(maxWidth: .infinity)
        .background(Color("cardRelatorios"))
        .clipShape(RoundedRectangle(cornerRadius: 10))
        .shadow(color: .black.opacity(0.07), radius: 7, x: 0, y: 3)
    }

}

#Preview {
    VStack(spacing: 16) {
        MesRelatorioCard(
            mes: "Março",
            quantidadeFaturas: 3,
            valorTotal: "R$ 1.980,40")
        
        MesRelatorioCard(
            mes: "Fevereiro",
            quantidadeFaturas: 2,
            valorTotal: "R$ 1.307,60")
    }
    .padding()
}

