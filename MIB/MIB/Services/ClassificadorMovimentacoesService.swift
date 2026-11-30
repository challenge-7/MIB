//
//  ClassificadorMovimentacoesService.swift
//  MIB
//
//  Created by Gabriel Groppo on 30/11/26.
//

import Foundation

enum ClassificadorMovimentacoes {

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
