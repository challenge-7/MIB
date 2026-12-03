//
//  IconeCategoria.swift
//  MIB
//
//  Created by Gabriel Groppo on 03/12/26.
//

import Foundation

/// Centraliza os SF Symbols utilizados pelas categorias de despesas.
///
/// Permite manter a identidade visual das categorias consistente
/// entre as telas de revisão e de relatório.
enum IconeCategoria {

    /// Retorna o nome do SF Symbol correspondente à categoria.
    ///
    /// - Parameter categoria: Nome da categoria financeira.
    /// - Returns: Nome do SF Symbol utilizado na interface.
    static func nome(para categoria: String) -> String {

        switch categoria {

        case "Alimentação":
            return "fork.knife"

        case "Transporte":
            return "car.fill"

        case "Moradia":
            return "house.fill"

        case "Saúde":
            return "cross.case.fill"

        case "Lazer":
            return "ticket.fill"

        case "Compras":
            return "bag.fill"

        case "Assinaturas":
            return "repeat.circle.fill"

        case "Educação":
            return "book.fill"

        case "Estornos":
            return "arrow.uturn.backward.circle.fill"
            
        case "Outros":
            return "globe"

        default:
            return "creditcard"
        }
    }
}
