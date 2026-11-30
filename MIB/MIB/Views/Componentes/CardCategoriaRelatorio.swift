//
//  CardCategoriaRelatorio.swift
//  MIB
//
//  Created by Mariana Fracaroli Lopes on 30/11/26.
//

import SwiftUI

struct CardCategoriaRelatorio: View {

    let categoria: String
    let quantidadeFaturas: Int
    let valorTotal: String
    let nomeIcone: String

    struct Despesa: Identifiable {
        let id = UUID()
        let valor: String
        let banco: String
        let estabelecimento: String
        let data: String
    }

    let despesas: [Despesa]

    var body: some View {

        DisclosureGroup {

            VStack(spacing: 0) {

                ForEach(Array(despesas.enumerated()), id: \.element.id) { index, despesa in

                    VStack(spacing: 12) {

                    HStack(alignment: .center) {

                        Text(despesa.valor)
                            .font(.soraSemiBold(size: 24))
                            .foregroundStyle(.primaria)

                            Spacer()

                            Text(despesa.banco)
                                .font(.codecRegular(size: 12))
                                .foregroundStyle(.black)
                                .padding(.horizontal, 12)
                                .padding(.vertical, 6)
                                .background(Color.cardBancos)
                                .clipShape(RoundedRectangle(cornerRadius: 8))
                        }

                        HStack {

                            Text(despesa.estabelecimento)

                            Spacer()

                            Text(despesa.data)
                        }
                        .font(.soraRegular(size: 12))
                        .foregroundStyle(.importarPDF)
                    }
                    .padding(14)

                    if index < despesas.count - 1 {
                        Divider()
                            .padding(.horizontal, 14)
                    }
                }
            }
            .background(Color.cardRelatorios)

        } label: {

            HStack(spacing: 16) {

                Image(systemName: nomeIcone)
                    .font(.system(size: 30, weight: .semibold))
                    .foregroundStyle(.white)
                    .frame(width: 48)

                VStack(alignment: .leading, spacing: 8) {

                    Text(categoria)
                        .font(.codecBold(size: 16))
                        .foregroundStyle(.white)

                    Text("\(quantidadeFaturas) faturas")
                        .font(.soraRegular(size: 12))
                        .foregroundStyle(.white)
                }

                Spacer()

                Text(valorTotal)
                    .font(.soraSemiBold(size: 15))
                    .foregroundStyle(.white)
            }
            .padding(16)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(Color.categorias)
            .contentShape(Rectangle())
        }
        .tint(.white)
        .padding(.horizontal, 0)
        .background(Color.categorias)
        .clipShape(RoundedRectangle(cornerRadius: 16))
    }
}

#Preview {

    CardCategoriaRelatorio(
        categoria: "Alimentação",
        quantidadeFaturas: 2,
        valorTotal: "R$ 110,40",
        nomeIcone: "fork.knife",
        despesas: [
            .init(
                valor: "R$ 176,00",
                banco: "Banco do Brasil",
                estabelecimento: "Padaria Redenção",
                data: "12/01/2026"
            ),
            .init(
                valor: "R$ 1.376,00",
                banco: "Santander",
                estabelecimento: "Padaria Redenção",
                data: "12/01/2026"
            )
        ]
    )
    .padding()
}

