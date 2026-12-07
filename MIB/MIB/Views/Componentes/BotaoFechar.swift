//
//  BotaoFechar.swift
//  MIB
//
//  Created by Mariana Fracaroli Lopes on 02/12/26.
//

import SwiftUI

struct BotaoFechar: View {

    @Environment(\.dismiss) private var dismiss

    var body: some View {
        Button {
            dismiss()
        } label: {
            Image(systemName: "xmark")
                .font(.system(size: 20, weight: .semibold))
                .foregroundStyle(.black)
                .frame(width: 44, height: 44)
                .background(Color.botaoIcone)
                .clipShape(Circle())
        }
        .buttonStyle(.plain)
    }
}

#Preview {
    NavigationStack {
        BotaoFechar()
    }
}
