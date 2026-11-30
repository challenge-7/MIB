//
//  ConciliadorFaturaService.swift
//  MIB
//
//  Created by Gabriel Groppo on 30/11/26.
//

import Foundation

enum ConciliadorFatura {

    static func calcularTotal(
        candidatos: [CandidatoLancamento],
        iofInternacional: Decimal
    ) -> Decimal {

        var total = iofInternacional

        for candidato in candidatos {

            let tipo = ClassificadorMovimentacoes.identificarTipo(
                do: candidato
            )

            switch tipo {

            case .compra, .encargo:
                total += candidato.valor

            case .estorno:
                let valorAbsoluto = candidato.valor < .zero
                    ? -candidato.valor
                    : candidato.valor

                total -= valorAbsoluto

            case .pagamento:
                continue
            }
        }

        return total
    }

    static func conciliar(
        candidatos: [CandidatoLancamento],
        iofInternacional: Decimal,
        totalDeclarado: Decimal
    ) -> Bool {

        let totalCalculado = calcularTotal(
            candidatos: candidatos,
            iofInternacional: iofInternacional
        )

        return totalCalculado == totalDeclarado
    }
}
