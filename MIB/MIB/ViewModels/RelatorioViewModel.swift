//
//  RelatorioViewModel.swift
//  MIB
//
//  Created by Gabriel Groppo on 28/11/26.
//

import Foundation
import SwiftData
import Combine

@MainActor
final class RelatorioViewModel: ObservableObject {

    @Published var mensagemErro: String?

    private let repository = RelatorioRepository()

    func excluir(
        _ relatorio: Relatorio,
        contexto: ModelContext
    ) -> Bool {

        do {
            try repository.excluir(
                relatorio,
                contexto: contexto
            )

            return true

        } catch {
            mensagemErro = """
            Não foi possível excluir o relatório:
            \(error.localizedDescription)
            """

            return false
        }
    }
}
