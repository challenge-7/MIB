//
//  ClassificadorMovimentacoesService.swift
//  MIB
//
//  Created by Gabriel Groppo on 30/11/26.
//

import Foundation

/// Serviço responsável por identificar e classificar o tipo de uma movimentação financeira.
///
/// O `ClassificadorMovimentacoes` analisa a descrição e o valor de um lançamento
/// para determinar sua categoria.
///
/// A classificação considera palavras-chave presentes na descrição e o sinal
/// do valor da movimentação, permitindo identificar compras, estornos,
/// pagamentos e encargos financeiros.
enum ClassificadorMovimentacoes {

    /// Identifica o tipo de uma movimentação financeira.
    ///
    /// A classificação é realizada seguindo uma ordem de prioridade:
    ///
    /// 1. Identifica estornos por palavras-chave como `ESTORNO`, `REEMBOLSO`
    ///    e `DEVOLUCAO`.
    /// 2. Identifica pagamentos por expressões como `PAGAMENTO VIA CONTA`,
    ///    `PAGAMENTO RECEBIDO` e `PAGAMENTO DE FATURA`.
    /// 3. Identifica valores negativos como estornos.
    /// 4. Identifica encargos por palavras-chave como `IOF`, `JUROS`,
    ///    `MULTA` e `ROTATIVO`.
    /// 5. Classifica os lançamentos restantes como compras.
    ///
    /// A descrição é normalizada antes da análise para facilitar a identificação
    /// das palavras-chave.
    ///
    /// - Parameter candidato: Lançamento financeiro que terá seu tipo identificado.
    ///
    /// - Returns: Um valor de `TipoLancamento` correspondente à classificação
    ///   identificada: `.estorno`, `.pagamento`, `.encargo` ou `.compra`.
    ///
    /// - Important: A ordem das verificações influencia o resultado.
    ///   Quando mais de uma condição é atendida, a primeira regra correspondente
    ///   determina a classificação final.
    static func identificarTipo(
        do candidato: CandidatoLancamento
    ) -> TipoLancamento {

        let descricao = candidato.descricao.normalizado

        if descricao.contains("ESTORNO") ||
           descricao.contains("REEMBOLSO") ||
           descricao.contains("DEVOLUCAO") {

            return .estorno
        }

        if descricao.contains("PAGAMENTO VIA CONTA") ||
           descricao.contains("PAGAMENTO RECEBIDO") ||
           descricao.contains("PAGAMENTO DE FATURA") ||
           descricao.hasPrefix("PAGAMENTO EM ") {

            return .pagamento
        }

        if candidato.valor < .zero {
            return .estorno
        }

        if descricao.contains("IOF") ||
           descricao.contains("JUROS") ||
           descricao.contains("MULTA") ||
           descricao.contains("ROTATIVO") {

            return .encargo
        }

        return .compra
    }
}
