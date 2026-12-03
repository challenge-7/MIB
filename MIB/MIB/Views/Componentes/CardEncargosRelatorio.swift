//
//  CardEncargosRelatorio.swift
//  MIB
//
//  Created by Gabriel Groppo on 03/12/26.
//


import SwiftUI

struct CardEncargosRelatorio: View {

    let encargos: [LancamentoTemporario]
    let totalCentavos: Int

    var body: some View {

        if !encargos.isEmpty {

            VStack(alignment: .leading, spacing: 16) {

                HStack {

                    Text("Encargos da fatura")
                        .font(.codecExtraBold(size: 20))
                        .foregroundStyle(Color("titulosSubTitulos"))

                    Spacer()

                    Text(formatarValor(totalCentavos))
                        .font(.soraSemiBold(size: 16))
                }

                Text(
                    "Cobranças adicionais do banco, como juros, multas e impostos. Não representam compras realizadas por você."
                )
                .font(.soraRegular(size: 12))
                .foregroundStyle(.secondary)

                Divider()

                ForEach(encargos) { encargo in

                    HStack(spacing: 12) {

                        Text(encargo.descricao)
                            .font(.soraRegular(size: 12))

                        Spacer(minLength: 8)

                        Text(formatarValor(encargo.valorCentavos))
                            .font(.soraSemiBold(size: 12))
                    }
                }
            }
            .padding(16)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(Color.cardRelatorios)
            .clipShape(RoundedRectangle(cornerRadius: 16))
            .padding(.top, 12)
        }
    }

    private func formatarValor(_ valorCentavos: Int) -> String {
        (Double(valorCentavos) / 100)
            .formatted(
                .currency(code: "BRL")
                    .locale(Locale(identifier: "pt_BR"))
            )
    }
}
