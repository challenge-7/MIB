//
//  ClassificadorMovimentacoesTests.swift
//  MIB
//
//  Created by Lucas on 30/11/26.
//

import Foundation
import Testing
@testable import MIB

@Suite("ClassificadorMovimentacoes")
struct ClassificadorMovimentacoesTests {

    // MARK: - Auxiliares

    private func decimal(_ texto: String) -> Decimal {
        guard let valor = Decimal(
            string: texto,
            locale: Locale(identifier: "en_US_POSIX")
        ) else {
            Issue.record("Valor decimal inválido: \(texto)")
            return .zero
        }

        return valor
    }

    private func candidato(
        descricao: String,
        valor: String
    ) -> CandidatoLancamento {
        CandidatoLancamento(
            pagina: 1,
            data: "01/11",
            descricao: descricao,
            valor: decimal(valor)
        )
    }

    // MARK: - Classificação de estornos

    @Test("Classifica estornos pela descrição")
    func classificarEstornos() {
        let descricoes = [
            "ESTORNO DE COMPRA",
            "REEMBOLSO LOJA",
            "DEVOLUÇÃO DE PRODUTO"
        ]

        for descricao in descricoes {
            let resultado = ClassificadorMovimentacoes.identificarTipo(
                do: candidato(
                    descricao: descricao,
                    valor: "25.00"
                )
            )

            #expect(resultado == .estorno)
        }
    }

    @Test("Classifica valor negativo como estorno")
    func classificarValorNegativo() {
        let resultado = ClassificadorMovimentacoes.identificarTipo(
            do: candidato(
                descricao: "COMPRA LOJA",
                valor: "-25.00"
            )
        )

        #expect(resultado == .estorno)
    }

    // MARK: - Classificação de pagamentos

    @Test("Classifica pagamentos pela descrição")
    func classificarPagamentos() {
        let descricoes = [
            "PAGAMENTO VIA CONTA",
            "PAGAMENTO RECEBIDO",
            "PAGAMENTO DE FATURA",
            "PAGAMENTO EM 10/11"
        ]

        for descricao in descricoes {
            let resultado = ClassificadorMovimentacoes.identificarTipo(
                do: candidato(
                    descricao: descricao,
                    valor: "500.00"
                )
            )

            #expect(resultado == .pagamento)
        }
    }

    // MARK: - Classificação de encargos

    @Test("Classifica encargos financeiros")
    func classificarEncargos() {
        let descricoes = [
            "IOF INTERNACIONAL",
            "JUROS DO ROTATIVO",
            "MULTA POR ATRASO",
            "ENCARGO ROTATIVO"
        ]

        for descricao in descricoes {
            let resultado = ClassificadorMovimentacoes.identificarTipo(
                do: candidato(
                    descricao: descricao,
                    valor: "5.00"
                )
            )

            #expect(resultado == .encargo)
        }
    }

    // MARK: - Classificação de compras

    @Test("Classifica movimentação comum como compra")
    func classificarCompra() {
        let resultado = ClassificadorMovimentacoes.identificarTipo(
            do: candidato(
                descricao: "SUPERMERCADO",
                valor: "89.90"
            )
        )

        #expect(resultado == .compra)
    }
}
