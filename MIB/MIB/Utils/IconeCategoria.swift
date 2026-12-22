//
//  IconeCategoria.swift
//  MIB
//
//  Created by Gabriel Groppo on 03/12/26.
//

import Foundation
import SwiftUI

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
    
    static func cor(para caterogia: String) -> Color {
        switch caterogia {
        case "Alimentação":
            return .corAlimentacao
            
        case "Transporte":
            return .corTransporte
            
        case "Moradia":
            return .corMoradia
            
        case "Saúde":
            return .corSaude
            
        case "Lazer":
            return .corLazer
            
        case "Compras":
            return .corCompras
            
        case "Assinaturas":
            return .corAssinaturas
            
        case "Estornos":
            return .corEstornos
            
        case "Outros":
            return .corOutros
            
        default:
            return .corOutros
        }
    }
    
}
