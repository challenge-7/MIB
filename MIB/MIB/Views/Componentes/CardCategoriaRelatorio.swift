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
    
    var percentual: Double? = nil
    var expandido: Bool = false
    var onSelecionar: () -> Void = {}
    
    private var percentualFormatado: String?{
        guard let percentual else {
            return nil
        }
        return "\(Int(percentual.rounded()))%"
    }

    private var titulo: String{
        if expandido, let percentualFormatado {
            return "\(categoria) (\(percentualFormatado))"
        }

        return categoria
    }
    //@State private var expandido = false

    var body: some View {

        VStack(spacing: 0) {

            // MARK: - Cabeçalho da categoria

//            Button {
//                withAnimation(.easeInOut(duration: 0.25)) {
//                    expandido.toggle()
//                }
//            } label: {
            // tirei pq o "withAnimation ja esta na relatorioDepesasView"
            
            Rectangle()
                .fill(IconeCategoria.cor(para: categoria))
                .frame(height: 10)
                
            Button(action: onSelecionar) {
                HStack(spacing: 16) {

                    Image(systemName: nomeIcone)
                        .font(.system(size: 30, weight: .semibold))
                        .frame(width: 32)

                    VStack(alignment: .leading, spacing: 6) {
                        Text(titulo)
                            .font(.body)
                            .fontWeight(.bold)
                            .foregroundStyle(.primary)

                        Text("Valor total: \(valorTotal)")
                            .font(.soraRegular(size: 12))
                            .foregroundStyle(.primary)
                    }

                    Spacer(minLength: 8)

                    // Chevron personalizado
//                    Image(systemName: "chevron.right")
//                        .font(.system(size: 16, weight: .semibold))
//                        .foregroundStyle(.white)
//                        .rotationEffect(
//                            .degrees(expandido ? 90 : 0)
//                        )
//                        .padding(.trailing, 8)
                    if !expandido, let percentualFormatado {
                        Text(percentualFormatado)
                            .font(.body)
                            .fontWeight(.bold)
                    }
                }
                .foregroundStyle(.primary)
                .padding(16)
                .frame(maxWidth: .infinity, alignment: .leading)
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityLabel(
                "\(categoria), valor total: \(valorTotal)"
            )
            .accessibilityHint(
                expandido
                    ? "Recolher despesas e mostrar todas as categorias"
                    : "Selecionar categoria e expandir despesas"
            )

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
                                    .foregroundStyle(.primary)

                                Spacer()

                                Text(despesa.banco)
                                    .font(.soraRegular(size: 11))
                                    .foregroundStyle(.black)
                                    .lineLimit(2)
                                    .minimumScaleFactor(0.8)
                                    .padding(.horizontal, 8)
                                    .padding(.vertical, 4)
                                    .background(Color.cardBancos)
                                    .clipShape(
                                        RoundedRectangle(cornerRadius: 6)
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
            }
        }
        .background(Color.cardRelatorios)
        .clipShape(RoundedRectangle(cornerRadius: 12))
        .shadow(
            color: .black.opacity(0.08),
            radius: 5,
            x: 0,
            y: 3
        )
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
