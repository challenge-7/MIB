//
//  GeradorLancamentosService.swift
//  MIB
//
//  Created by Gabriel Groppo on 03/12/26.
//

import Foundation

/// Responsável por categorizar as compras e transformar
/// movimentações identificadas em lançamentos temporários.
///
/// Utiliza Apple Intelligence exclusivamente para categorizar
/// as compras. Estornos e encargos seguem regras definidas.
@MainActor
struct GeradorLancamentosService {

    private let interpretador = InterpretadorFaturaService()

    /// Gera os lançamentos temporários de uma fatura processada.
    ///
    /// - Parameters:
    ///   - processamento: Resultado do processamento do PDF.
    ///   - nomeArquivo: Nome da fatura de origem.
    ///
    /// - Returns: Lançamentos temporários categorizados.
    /// - Throws: Erros de categorização ou resposta inválida da IA.
    func gerar(
        processamento: ResultadoProcessamentoFatura,
        nomeArquivo: String
    ) async throws -> [LancamentoTemporario] {

        let movimentacoes = processamento.movimentacoes

        // Apenas compras precisam de categorização com IA.
        let compras = movimentacoes
            .filter { $0.tipo == .compra }
            .map(\.candidato)

        print("===== INICIANDO CATEGORIZAÇÃO COM IA =====")
        print("Quantidade de compras: \(compras.count)")

        let categorias = try await interpretador.categorizar(
            compras
        )

        print("===== CATEGORIZAÇÃO COM IA CONCLUÍDA =====")
        print("Categorias recebidas: \(categorias.count)")

        guard categorias.count == compras.count else {
            throw ErroInterpretacao.respostaInvalida
        }

        var lancamentos: [LancamentoTemporario] = []
        var indiceCategoria = 0

        for movimentacao in movimentacoes {

            let candidato = movimentacao.candidato

            let tipo: String
            let categoria: String

            switch movimentacao.tipo {

            case .compra:
                tipo = "compra"
                categoria = categorias[indiceCategoria]
                indiceCategoria += 1

            case .estorno:
                tipo = "estorno"
                categoria = "Estornos"

            case .encargo:
                tipo = "encargo"
                categoria = "Outros"

            case .pagamento:
                continue
            }

            // Armazena valores absolutos.
            // O tipo do lançamento determina seu sinal no relatório.
            let valorAbsoluto = candidato.valor < .zero
                ? -candidato.valor
                : candidato.valor

            let valorCentavos = NSDecimalNumber(
                decimal: valorAbsoluto * 100
            ).intValue

            lancamentos.append(
                LancamentoTemporario(
                    data: candidato.data,
                    descricao: candidato.descricao,
                    valorCentavos: valorCentavos,
                    tipo: tipo,
                    categoria: categoria,
                    nomeArquivoOrigem: nomeArquivo
                )
            )
        }

        return lancamentos
    }
}
