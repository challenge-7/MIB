//
//  DeslizarParaVoltar.swift
//  MIB
//
//  Created by Lucas on 09/12/26.
//

import SwiftUI

/// Permite voltar à tela anterior deslizando da borda esquerda para a direita,
/// mesmo com a barra de navegação escondida.
private struct DeslizarParaVoltar: ViewModifier {

    @Environment(\.dismiss) private var dismiss

    func body(content: Content) -> some View {
        content
            .overlay(alignment: .leading) {
                Color.clear
                    .frame(width: 20)
                    .contentShape(Rectangle())
                    .gesture(
                        DragGesture(minimumDistance: 20)
                            .onEnded { valor in
                                let horizontal = valor.translation.width > 80
                                let maisHorizontalQueVertical =
                                    abs(valor.translation.width) > abs(valor.translation.height)

                                if horizontal && maisHorizontalQueVertical {
                                    dismiss()
                                }
                            }
                    )
            }
    }
}

extension View {
    func deslizarParaVoltar() -> some View {
        modifier(DeslizarParaVoltar())
    }
}
