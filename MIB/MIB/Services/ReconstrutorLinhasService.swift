//
//  ReconstrutorLinhasService.swift
//  MIB
//
//  Created by Gabriel Groppo on 27/11/26.
//

import Foundation
import CoreGraphics

/// Serviço responsável por reconstruir linhas de texto a partir de fragmentos digitais de um PDF.
///
/// O `ReconstrutorLinhas` organiza os fragmentos extraídos de uma página
/// considerando suas posições geométricas, permitindo reconstruir
/// a disposição textual original do documento.
///
/// O serviço identifica possíveis divisões entre colunas por meio
/// das posições horizontais dos fragmentos que começam com datas.
///
/// Quando identifica uma possível estrutura de duas colunas,
/// realiza a reconstrução de cada coluna separadamente.
///
/// Caso não identifique uma divisão suficientemente significativa,
/// utiliza a reconstrução de uma única coluna.
enum ReconstrutorLinhas {

    // MARK: - Reconstrução das linhas

    /// Reconstrói as linhas textuais de uma página a partir de seus fragmentos.
    ///
    /// O método analisa os fragmentos recebidos e procura identificar
    /// se o conteúdo da página está organizado em uma ou duas colunas.
    ///
    /// A identificação de duas colunas considera as posições horizontais
    /// dos fragmentos cujo texto começa com uma data no formato `dd/MM`.
    ///
    /// O processamento segue estas etapas:
    ///
    /// 1. Verifica se existem fragmentos disponíveis.
    /// 2. Identifica os fragmentos que começam com datas.
    /// 3. Obtém e ordena as posições horizontais dessas datas.
    /// 4. Procura o maior espaço entre posições consecutivas.
    /// 5. Verifica se existem pelo menos quatro posições de datas
    ///    para realizar a análise das colunas.
    /// 6. Compara o maior espaço identificado com 20% da largura
    ///    total ocupada pelos fragmentos.
    /// 7. Caso a separação seja significativa, divide os fragmentos
    ///    em duas colunas e reconstrói cada uma individualmente.
    /// 8. Caso contrário, utiliza a reconstrução de uma única coluna.
    ///
    /// - Parameters:
    ///   - fragmentos: Lista de fragmentos textuais extraídos da página,
    ///     contendo o texto e suas respectivas posições geométricas.
    ///   - pagina: Índice da página à qual os fragmentos pertencem.
    ///
    /// - Returns: Uma lista de objetos `LinhaPagina` contendo
    ///   as linhas reconstruídas e seus respectivos índices de página.
    ///
    /// - Important: A identificação de duas colunas utiliza uma heurística
    ///   baseada no espaçamento horizontal entre fragmentos iniciados por datas.
    ///   Quando não existem pelo menos quatro posições de datas
    ///   ou a separação não ultrapassa 20% da largura identificada,
    ///   o método utiliza a reconstrução de uma única coluna.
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

        
        // Verifica se o espaço entre as datas é significativo.
        guard maiorEspaco > largura * 0.20 else {
            return reconstruirColuna(
                fragmentos,
                pagina: pagina
            )
        }

        // Confirma que existem grupos de datas suficientes
        // nos dois lados da possível divisão de colunas.
        let quantidadeEsquerda = posicoesDatas.filter {
            $0 < inicioSegundaColuna
        }.count

        let quantidadeDireita = posicoesDatas.filter {
            $0 >= inicioSegundaColuna
        }.count

        // Evita dividir a página por causa de datas
        // isoladas presentes no cabeçalho da fatura.
        guard quantidadeEsquerda >= 3,
              quantidadeDireita >= 3 else {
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

    /// Agrupa fragmentos textuais que pertencem à mesma linha de uma coluna.
    ///
    /// O método utiliza as posições verticais dos fragmentos para identificar
    /// quais elementos pertencem à mesma linha.
    ///
    /// Inicialmente, calcula uma tolerância vertical com base na mediana
    /// das alturas dos fragmentos.
    ///
    /// Em seguida:
    ///
    /// 1. Ordena os fragmentos pela posição vertical, do maior para o menor
    ///    valor de `midY`.
    /// 2. Compara a posição vertical de cada fragmento com a posição
    ///    de referência do último grupo.
    /// 3. Adiciona o fragmento ao grupo atual quando a diferença vertical
    ///    está dentro da tolerância calculada.
    /// 4. Cria um novo grupo quando a diferença ultrapassa essa tolerância.
    /// 5. Ordena horizontalmente os fragmentos de cada grupo.
    /// 6. Junta os textos de cada grupo utilizando espaços como separadores.
    /// 7. Cria um objeto `LinhaPagina` para representar cada linha reconstruída.
    ///
    /// - Parameters:
    ///   - fragmentos: Lista de fragmentos textuais pertencentes à coluna
    ///     que será reconstruída.
    ///   - pagina: Índice da página à qual os fragmentos pertencem.
    ///
    /// - Returns: Uma lista de objetos `LinhaPagina`, contendo
    ///   os textos reconstruídos e seus respectivos índices de página.
    ///
    /// - Note: A tolerância vertical corresponde à metade da mediana
    ///   das alturas dos fragmentos, respeitando um valor mínimo de `0.001`.
    ///
    /// - Note: A posição vertical de referência utilizada na comparação
    ///   é a do primeiro fragmento do último grupo criado.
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
