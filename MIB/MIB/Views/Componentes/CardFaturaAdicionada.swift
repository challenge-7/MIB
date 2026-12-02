//
//  CardFaturaAdicionada.swift
//  MIB
//
//  Created by Mariana Fracaroli Lopes on 29/11/26.
//

import SwiftUI

struct CardFaturaAdicionada: View {

    let arquivos: [String]

    var body: some View {

        VStack(alignment: .leading, spacing: 22) {

            Text("Fatura adicionada")
                .font(.codecExtraBold(size: 16))
                .foregroundStyle(.primary)

            VStack(spacing: 22) {

                ForEach(arquivos, id: \.self) { arquivo in

                    HStack(spacing: 14) {

                        Image(systemName: "doc.fill")
                            .font(.system(size: 30, weight: .regular))
                            .foregroundStyle(.primary)

                        VStack(alignment: .leading, spacing: 8) {

                            Text(arquivo)
                                .font(.codecBold(size: 16))
                                .foregroundStyle(.primary)
                                .lineLimit(1)

                            Text("PDF | Documento selecionado")
                                .font(.codecRegular(size: 14))
                                .foregroundStyle(.secondary)
                                .lineLimit(1)
                        }

                        Spacer(minLength: 4)

                        Image(systemName: "trash.fill")
                            .font(.system(size: 16, weight: .bold))
                            .foregroundStyle(.red)
                    }
                }
            }
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color.faturaAdicionada)
        .cornerRadius(10)
        .overlay {
            RoundedRectangle(cornerRadius: 10)
                .stroke(Color.tracadoFatura, lineWidth: 0.5)
        }
    }
}

#Preview {
    VStack(spacing: 20) {

        CardFaturaAdicionada(
            arquivos: [
                "Fatura_Novembro.PDF",
                "Fatura_Dezembro.PDF"
            ]
        )

        CardFaturaAdicionada(
            arquivos: [
                "Fatura_Janeiro.PDF"
            ]
        )
    }
    .padding()
}

