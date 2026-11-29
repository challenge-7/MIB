//
//  ReconstrutorLinhasService.swift
//  MIB
//
//  Created by Gabriel Groppo on 27/11/26.
//

import Foundation
import CoreGraphics

enum ReconstrutorLinhas {

    // MARK: - Reconstrução das linhas

    static func reconstruir(
        _ fragmentos: [FragmentoTexto],
        pagina: Int
    ) -> [LinhaPagina] {

        guard !fragmentos.isEmpty else {
            return []
        }

        let padraoData = #"^\d{2}/\d{2}\b"#

        let posicoesDatas = fragmentos
            .filter {
                $0.texto.range(
                    of: padraoData,
                    options: .regularExpression
                ) != nil
            }
            .map(\.caixa.minX)
            .sorted()

        guard posicoesDatas.count >= 4 else {
            return reconstruirColuna(
                fragmentos,
                pagina: pagina
            )
        }

        var maiorEspaco: CGFloat = 0
        var inicioSegundaColuna: CGFloat = 0

        for indice in 1..<posicoesDatas.count {
            let espaco = posicoesDatas[indice]
                - posicoesDatas[indice - 1]

            if espaco > maiorEspaco {
                maiorEspaco = espaco
                inicioSegundaColuna = posicoesDatas[indice]
            }
        }

        let largura = fragmentos.map(\.caixa.maxX).max()!
            - fragmentos.map(\.caixa.minX).min()!

        guard maiorEspaco > largura * 0.20 else {
            return reconstruirColuna(
                fragmentos,
                pagina: pagina
            )
        }

        let centro = inicioSegundaColuna - 5

        let colunaEsquerda = fragmentos.filter {
            $0.caixa.minX < centro
        }

        let colunaDireita = fragmentos.filter {
            $0.caixa.minX >= centro
        }

        let linhasEsquerda = reconstruirColuna(
            colunaEsquerda,
            pagina: pagina
        )

        let linhasDireita = reconstruirColuna(
            colunaDireita,
            pagina: pagina
        )

        return linhasEsquerda + linhasDireita
    }

    // MARK: - Reconstrução de uma coluna

    private static func reconstruirColuna(
        _ fragmentos: [FragmentoTexto],
        pagina: Int
    ) -> [LinhaPagina] {

        guard !fragmentos.isEmpty else {
            return []
        }

        let alturas = fragmentos
            .map { $0.caixa.height }
            .sorted()

        let tolerancia = max(
            alturas[alturas.count / 2] * 0.5,
            0.001
        )

        let ordenados = fragmentos.sorted {
            $0.caixa.midY > $1.caixa.midY
        }

        var grupos: [[FragmentoTexto]] = []

        for fragmento in ordenados {

            if let referencia = grupos.last?.first,
               abs(
                   referencia.caixa.midY - fragmento.caixa.midY
               ) <= tolerancia {

                grupos[grupos.count - 1].append(fragmento)

            } else {
                grupos.append([fragmento])
            }
        }

        return grupos.map { grupo in

            let texto = grupo
                .sorted {
                    $0.caixa.minX < $1.caixa.minX
                }
                .map(\.texto)
                .joined(separator: " ")

            return LinhaPagina(
                pagina: pagina,
                texto: texto
            )
        }
    }
}
