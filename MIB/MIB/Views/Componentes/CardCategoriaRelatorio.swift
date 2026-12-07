//
//  CardCategoriaRelatorio.swift
//  MIB
//
//  Created by Mariana Fracaroli Lopes on 30/11/26.
//


import SwiftUI

struct CardCategoriaRelatorio: View {

    let categoria: String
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

    @State private var expandido = false

    var body: some View {

        VStack(spacing: 0) {

            // MARK: - Cabeçalho da categoria

            Button {
                withAnimation(.easeInOut(duration: 0.25)) {
                    expandido.toggle()
                }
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

                        Text("Valor total: \(valorTotal)")
                            .font(.soraRegular(size: 12))
                            .foregroundStyle(.neutro)
                    }

                    Spacer(minLength: 8)

                    // Chevron personalizado
                    Image(systemName: "chevron.right")
                        .font(.system(size: 16, weight: .semibold))
                        .foregroundStyle(.white)
                        .rotationEffect(
                            .degrees(expandido ? 90 : 0)
                        )
                        .padding(.trailing, 8)
                }
                .padding(.leading, 16)
                .padding(.trailing, 16)
                .padding(.vertical, 16)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(Color.categorias)
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityLabel(
                "\(categoria), valor total: \(valorTotal)"
            )
            .accessibilityHint(
                expandido ? "Recolher despesas" : "Expandir despesas"
            )
            .accessibilityAddTraits(
                expandido ? [] : []
            )

            // MARK: - Despesas da categoria

            if expandido {

                VStack(spacing: 0) {

                    ForEach(
                        Array(despesas.enumerated()),
                        id: \.element.id
                    ) { index, despesa in

                        VStack(spacing: 12) {

                            HStack(alignment: .center) {

                                Text(despesa.valor)
                                    .font(.soraSemiBold(size: 24))
                                    .foregroundStyle(.primaria)

                                Spacer()

                                Text(despesa.banco)
                                    .font(.soraRegular(size: 11))
                                    .foregroundStyle(.black)
                                    .lineLimit(2)
                                    .minimumScaleFactor(0.8)
                                    .frame(width: 120, height: 22)
                                    .background(Color.cardBancos)
                                    .clipShape(
                                        RoundedRectangle(cornerRadius: 8)
                                    )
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
                .shadow(
                    color: .black.opacity(0.08),
                    radius: 8,
                    x: 0,
                    y: 3
                )
            }
        }
        .background(Color.categorias)
        .clipShape(RoundedRectangle(cornerRadius: 16))
    }
}

#Preview {
    CardCategoriaRelatorio(
        categoria: "Alimentação",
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
