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

    var onSelecionar: () -> Void = {}
    var onExcluir: () -> Void = {}

    /// Quanto o card se desloca para a esquerda enquanto o usuário arrasta.
    @State private var deslocamento: CGFloat = 0
    /// Indica se o card está parado com a lixeira visível.
    @State private var aberto = false
    /// Indica que houve um arrasto, para o toque de soltar não fechar o card.
    @State private var arrastou = false

    private let larguraLixeira: CGFloat = 80

    var body: some View {

        Button {
            // Ignora o "toque" gerado ao soltar o dedo depois de arrastar.
            if arrastou { return }

            if aberto {
                fechar()
            } else {
                onSelecionar()
            }
        } label: {

            HStack(alignment: .center) {

                VStack(alignment: .leading, spacing: 22) {

                    Text(mes)
                        .font(.codecExtraBold(size: 16))
                        .foregroundStyle(Color.titulosSubTitulos)

                    Text("\(quantidadeFaturas) faturas")
                        .font(.soraMedium(size: 12))
                        .foregroundStyle(.primaria)
                }

                Spacer()

                HStack(spacing: 10) {

                    Text(valorTotal)
                        .font(.soraBold(size: 12))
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
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .shadow(
            color: .black.opacity(0.07),
            radius: 7,
            x: 0,
            y: 3
        )
        .offset(x: deslocamento)
        .background(alignment: .trailing) {
            if deslocamento < 0 {
                botaoLixeira
            }
        }
        .simultaneousGesture(gestoDeslizar)
    }

    /// Botão da lixeira que fica por trás do card.
    private var botaoLixeira: some View {
        Button {
            fechar()
            onExcluir()
        } label: {
            Image(systemName: "trash")
                .font(.system(size: 18, weight: .semibold))
                .foregroundStyle(.white)
                .frame(width: larguraLixeira)
                .frame(maxHeight: .infinity)
                .background(Color.red)
                .clipShape(RoundedRectangle(cornerRadius: 10))
        }
        .buttonStyle(.plain)
        .accessibilityLabel("Excluir relatório")
    }

    /// Gesto de arrastar na horizontal para revelar a lixeira.
    private var gestoDeslizar: some Gesture {
        DragGesture(minimumDistance: 20)
            .onChanged { valor in
                // Ignora arrastos verticais para não atrapalhar a rolagem.
                guard abs(valor.translation.width) > abs(valor.translation.height) else { return }

                arrastou = true

                let base: CGFloat = aberto ? -larguraLixeira : 0
                deslocamento = min(0, max(-larguraLixeira, base + valor.translation.width))
            }
            .onEnded { _ in
                withAnimation(.easeOut(duration: 0.2)) {
                    aberto = deslocamento < -larguraLixeira / 3
                    deslocamento = aberto ? -larguraLixeira : 0
                }

                Task { @MainActor in
                    try? await Task.sleep(for: .milliseconds(200))
                    arrastou = false
                }
            }
    }

    private func fechar() {
        withAnimation(.easeOut(duration: 0.2)) {
            aberto = false
            deslocamento = 0
        }
    }
}

#Preview {

    VStack(spacing: 16) {

        MesRelatorioCard(
            mes: "Março",
            quantidadeFaturas: 3,
            valorTotal: "R$ 1.980,40"
        )

        MesRelatorioCard(
            mes: "Fevereiro",
            quantidadeFaturas: 2,
            valorTotal: "R$ 1.307,60"
        )
    }
    .padding()
}
