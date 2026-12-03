//
//  ConciliadorFaturaService.swift
//  MIB
//
//  Created by Gabriel Groppo on 30/11/26.
//

import Foundation

/// Serviço responsável por calcular e conciliar os valores de uma fatura.
///
/// O `ConciliadorFatura` processa os lançamentos financeiros utilizando
/// o `ClassificadorMovimentacoes` para identificar compras, encargos,
/// estornos e pagamentos.
///
/// O cálculo considera o IOF internacional, soma os valores de compras
/// e encargos, subtrai os estornos e desconsidera os pagamentos.
///
/// Após calcular o total, permite verificar se o resultado corresponde
/// ao valor declarado na fatura.
enum ConciliadorFatura {

    /// Calcula o total das movimentações financeiras de uma fatura.
    ///
    /// O cálculo começa pelo valor do IOF internacional e percorre
    /// todos os lançamentos recebidos.
    ///
    /// Cada lançamento é classificado pelo `ClassificadorMovimentacoes`,
    /// seguindo estas regras:
    ///
    /// 1. **Compras:** adiciona o valor do lançamento ao total.
    /// 2. **Encargos:** adiciona o valor do lançamento ao total.
    /// 3. **Estornos:** subtrai o valor absoluto do lançamento do total,
    ///    independentemente de ele ser positivo ou negativo.
    /// 4. **Pagamentos:** são desconsiderados no cálculo.
    ///
    /// - Parameters:
    ///   - candidatos: Lista de lançamentos financeiros que serão processados.
    ///   - iofInternacional: Valor do IOF internacional que será incluído
    ///     no cálculo do total.
    ///
    /// - Returns: Valor total calculado da fatura, representado por `Decimal`.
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

    /// Verifica se o total calculado corresponde ao valor declarado na fatura.
    ///
    /// Primeiro, utiliza `calcularTotal(candidatos:iofInternacional:)`
    /// para obter o total das movimentações financeiras.
    ///
    /// Em seguida, compara o resultado com o valor declarado na fatura.
    /// A conciliação é considerada válida somente quando os dois valores
    /// são exatamente iguais.
    ///
    /// - Parameters:
    ///   - candidatos: Lista de lançamentos financeiros que serão utilizados
    ///     no cálculo.
    ///   - iofInternacional: Valor do IOF internacional considerado no cálculo.
    ///   - totalDeclarado: Valor total informado na fatura, utilizado
    ///     como referência para a comparação.
    ///
    /// - Returns: `true` quando o total calculado é igual ao total declarado;
    ///   caso contrário, retorna `false`.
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
