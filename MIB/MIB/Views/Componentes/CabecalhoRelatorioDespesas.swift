//
//  CabecalhoRelatorioDespesas.swift
//  MIB
//
//  Created by Gabriel Groppo on 03/12/26.
//

import SwiftUI

/// Apresenta o cabeçalho da tela de relatório de despesas.
///
/// Exibe o título, o período de referência e, quando necessário,
/// uma observação indicando que o período é provisório.
///
/// Para relatórios salvos, também disponibiliza um menu
/// com as ações de edição e exclusão.
struct CabecalhoRelatorioDespesas: View {

    let periodo: String
    let periodoProvisorio: Bool
    let mostrarMenu: Bool

    var onEditar: () -> Void = {}
    var onExcluir: () -> Void = {}

    var body: some View {

        VStack(alignment: .leading, spacing: 0) {

            // MARK: - Navegação e ações

            HStack {

                BotaoVoltar()

                Spacer()

                if mostrarMenu {

                    Menu {

                        Button {
                            onEditar()
                        } label: {
                            Label(
                                "Editar relatório",
                                systemImage: "pencil"
                            )
                        }

                        Button(role: .destructive) {
                            onExcluir()
                        } label: {
                            Label(
                                "Excluir relatório",
                                systemImage: "trash"
                            )
                        }

                    } label: {

                        Image(systemName: "ellipsis")
                            .font(.system(size: 22, weight: .bold))
                            .foregroundStyle(.black)
                            .frame(width: 44, height: 44)
                            .background(
                                Circle()
                                    .fill(Color.botaoIcone)
                            )
                            .contentShape(Circle())
                    }
                }
            }
            .padding(.bottom, 16)

            // MARK: - Título

            Text("Relatório das despesas")
                .font(.codecExtraBold(size: 28))
                .foregroundStyle(Color("titulosSubTitulos"))
                .padding(.bottom, 12)

            // MARK: - Período de referência

            VStack(alignment: .leading, spacing: 12) {

                Text(periodo)
                    .font(.soraRegular(size: 18))
                    .foregroundStyle(Color("titulosSubTitulos"))

                if periodoProvisorio {

                    HStack(alignment: .top, spacing: 8) {

                        Image(systemName: "info.circle")
                            .font(.system(size: 16))

                        Text(
                            "Data não identificada em todas as faturas. " +
                            "Período provisório: \(periodo.capitalized), " +
                            "com base na data de criação do relatório."
                        )
                        .font(.soraRegular(size: 12))
                    }
                    .foregroundStyle(Color("titulosSubTitulos"))
                    .padding(12)
                    .frame(
                        maxWidth: .infinity,
                        alignment: .leading
                    )
                    .background(
                        Color("titulosSubTitulos").opacity(0.06)
                    )
                    .clipShape(
                        RoundedRectangle(cornerRadius: 10)
                    )
                }
            }
            .padding(.bottom, 32)
        }
    }
}
