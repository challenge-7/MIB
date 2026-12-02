//
//  CardDespesa.swift
//  MIB
//
//  Created by Mariana Fracaroli Lopes on 30/11/26.
//

import SwiftUI

struct CardDespesa: View {

    let valor: String
    let estabelecimento: String
    let data: String
    let nomeIcone: String

    @Binding var categoria: String

    private let categorias = [
        "Alimentação",
        "Transporte",
        "Lazer",
        "Assinaturas",
        "Estornos",
        "Saúde",
        "Moradia",
        "Outros",
        "Compras"
    ]

    var body: some View {

        HStack(spacing: 12) {

            Image(systemName: nomeIcone)
                .font(.system(size: 26, weight: .semibold))
                .foregroundStyle(.white)
                .frame(width: 55, height: 55)
                .background(Color.categorias)
                .clipShape(Circle())

            VStack(alignment: .leading, spacing: 8) {

                Text(valor)
                    .font(.soraSemiBold(size: 16))
                    .foregroundStyle(.primaria)
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)

                Text(estabelecimento)
                    .font(.codecRegular(size: 12))
                    .foregroundStyle(.primaria)
                    .lineLimit(1)
            }

            Spacer(minLength: 4)

            VStack(alignment: .trailing, spacing: 10) {
                

                Menu {
                    ForEach(categorias, id: \.self) { item in
                        Button {
                            categoria = item
                        } label: {
                            Text(item)
                        }
                    }
                } label: {

                    HStack(spacing: 0) {

                        Text(categoria)
                            .font(.codecRegular(size: 12))
                            .lineLimit(1)
                            .minimumScaleFactor(0.75)
                            .frame(maxWidth: .infinity, alignment: .center)

                        Image(systemName: "chevron.down")
                            .font(.system(size: 12, weight: .medium))
                            .frame(width: 18)
                    }
                    .foregroundStyle(.black)
                    .padding(.horizontal, 8)
                    .frame(width: 124, height: 30)
                    .background(Color.pickerCategoria)
                    .clipShape(Capsule())
                }
                .buttonStyle(.plain)
                .fixedSize(horizontal: true, vertical: false)
                .layoutPriority(1)

                Text(data)
                    .font(.soraRegular(size: 11))
                    .foregroundStyle(.importarPDF)
                    .lineLimit(1)
            }
        }
        .padding(12)
        .frame(maxWidth: .infinity)
        .background(Color.cardRelatorios)
        .clipShape(RoundedRectangle(cornerRadius: 16))
        .shadow(color: .black.opacity(0.08), radius: 8, y: 3)
    }
}

#Preview {
    @Previewable @State var categoria = "Assinaturas"

    CardDespesa(
        valor: "R$ 1.890,60",
        estabelecimento: "Osnir",
        data: "04/01/2026",
        nomeIcone: "fork.knife",
        categoria: $categoria
    )
    .padding()
}
