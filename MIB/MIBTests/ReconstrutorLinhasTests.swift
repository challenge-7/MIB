//
//  ReconstrutorLinhasTests.swift
//  MIB
//
//  Created by Lucas on 30/11/26.
//

import CoreGraphics
import Testing
@testable import MIB

/// Testes unitários do `ReconstrutorLinhas`.
///
/// O `ReconstrutorLinhas` transforma os fragmentos de texto de uma página
/// (cada um com sua posição) em linhas de texto, na ordem de leitura.
///
/// Os fragmentos são criados direto nos testes por `fragmento(_:x:y:)`.
/// As coordenadas seguem o padrão do PDF:
/// a origem fica no canto inferior esquerdo, e um `y` maior está mais
/// acima na página.
///
/// Os testes cobrem:
///
/// - Agrupamento de fragmentos na mesma linha, com tolerância vertical.
/// - Ordem de leitura (de cima para baixo e da esquerda para a direita).
/// - Detecção de duas colunas, a partir da posição das datas.
@Suite("ReconstrutorLinhas")
struct ReconstrutorLinhasTests {

    // MARK: - Auxiliares

    /// Cria um fragmento de texto em uma posição da página.
    ///
    /// - Parameters:
    ///   - texto: Conteúdo do fragmento.
    ///   - x: Posição horizontal da borda esquerda.
    ///   - y: Posição vertical da borda de baixo.
    ///   - largura: Largura da caixa. O padrão é 40.
    ///   - altura: Altura da caixa. O padrão é 10.
    private func fragmento(
        _ texto: String,
        x: CGFloat,
        y: CGFloat,
        largura: CGFloat = 40,
        altura: CGFloat = 10
    ) -> FragmentoTexto {
        FragmentoTexto(
            texto: texto,
            caixa: CGRect(x: x, y: y, width: largura, height: altura)
        )
    }

    // MARK: - Uma coluna

    /// Sem fragmentos, não há linhas.
    @Test("reconstruir: lista vazia retorna lista vazia")
    func listaVazia() {
        #expect(ReconstrutorLinhas.reconstruir([], pagina: 0).isEmpty)
    }

    /// Fragmentos na mesma altura formam uma linha, ordenados da esquerda
    /// para a direita, mesmo quando chegam fora de ordem.
    @Test("reconstruir: junta fragmentos da mesma altura da esquerda para a direita")
    func juntaFragmentosDaMesmaLinha() {
        let fragmentos = [
            fragmento("50,00", x: 300, y: 700),
            fragmento("MERCADO", x: 100, y: 700),
            fragmento("10/03", x: 50, y: 700)
        ]

        let linhas = ReconstrutorLinhas.reconstruir(fragmentos, pagina: 0)

        #expect(linhas.map(\.texto) == ["10/03 MERCADO 50,00"])
    }

    /// As linhas saem de cima para baixo, mesmo quando os fragmentos
    /// chegam na ordem inversa.
    @Test("reconstruir: ordena as linhas de cima para baixo")
    func ordenaDeCimaParaBaixo() {
        let fragmentos = [
            fragmento("linha de baixo", x: 50, y: 680),
            fragmento("linha de cima", x: 50, y: 700)
        ]

        let linhas = ReconstrutorLinhas.reconstruir(fragmentos, pagina: 0)

        #expect(linhas.map(\.texto) == ["linha de cima", "linha de baixo"])
    }

    /// A tolerância vertical é metade da altura mediana dos fragmentos.
    ///
    /// Com altura 10, a tolerância é 5. Uma diferença de 2 na altura
    /// ainda é a mesma linha, e uma diferença de 8 já é outra linha.
    @Test("reconstruir: tolera pequenas diferenças de altura")
    func toleranciaVertical() {
        let mesmaLinha = ReconstrutorLinhas.reconstruir(
            [
                fragmento("A", x: 50, y: 702),
                fragmento("B", x: 100, y: 700)
            ],
            pagina: 0
        )

        let linhasSeparadas = ReconstrutorLinhas.reconstruir(
            [
                fragmento("A", x: 50, y: 708),
                fragmento("B", x: 100, y: 700)
            ],
            pagina: 0
        )

        #expect(mesmaLinha.map(\.texto) == ["A B"])
        #expect(linhasSeparadas.map(\.texto) == ["A", "B"])
    }

    /// Com altura zero, a tolerância mínima (0,001) evita divisão incorreta:
    /// fragmentos exatamente na mesma altura continuam na mesma linha.
    @Test("reconstruir: altura zero usa a tolerância mínima")
    func alturaZero() {
        let fragmentos = [
            fragmento("B", x: 100, y: 500, altura: 0),
            fragmento("A", x: 50, y: 500, altura: 0)
        ]

        let linhas = ReconstrutorLinhas.reconstruir(fragmentos, pagina: 0)

        #expect(linhas.map(\.texto) == ["A B"])
    }

    /// O número da página informado é copiado para todas as linhas.
    @Test("reconstruir: repassa o número da página às linhas")
    func repassaPagina() {
        let fragmentos = [
            fragmento("linha 1", x: 50, y: 700),
            fragmento("linha 2", x: 50, y: 680)
        ]

        let linhas = ReconstrutorLinhas.reconstruir(fragmentos, pagina: 3)

        #expect(linhas.count == 2)
        #expect(linhas.allSatisfy { $0.pagina == 3 })
    }

    // MARK: - Duas colunas

    /// Com pelo menos 4 datas e um espaço grande entre elas, a página é
    /// tratada como duas colunas. A coluna da esquerda é lida inteira
    /// antes da coluna da direita.
    ///
    /// Sem a separação, as linhas de mesma altura das duas colunas
    /// se misturariam.
    @Test("reconstruir: separa duas colunas e lê a esquerda antes da direita")
    func duasColunas() {
        let fragmentos = [
            fragmento("10/03", x: 50, y: 700),
            fragmento("MERCADO", x: 100, y: 700),
            fragmento("11/03", x: 50, y: 680),
            fragmento("FARMACIA", x: 100, y: 680),
            fragmento("12/03", x: 350, y: 700),
            fragmento("PADARIA", x: 400, y: 700),
            fragmento("13/03", x: 350, y: 680),
            fragmento("LOJA", x: 400, y: 680)
        ]

        let linhas = ReconstrutorLinhas.reconstruir(fragmentos, pagina: 0)

        #expect(linhas.map(\.texto) == [
            "10/03 MERCADO",
            "11/03 FARMACIA",
            "12/03 PADARIA",
            "13/03 LOJA"
        ])
    }

    /// Com menos de 4 datas, a página é tratada como uma coluna só,
    /// mesmo com um espaço grande entre os fragmentos.
    @Test("reconstruir: menos de 4 datas não separa colunas")
    func poucasDatasNaoSeparaColunas() {
        let fragmentos = [
            fragmento("10/03", x: 50, y: 700),
            fragmento("MERCADO", x: 100, y: 700),
            fragmento("12/03", x: 350, y: 700),
            fragmento("PADARIA", x: 400, y: 700),
            fragmento("11/03", x: 50, y: 680)
        ]

        let linhas = ReconstrutorLinhas.reconstruir(fragmentos, pagina: 0)

        #expect(linhas.map(\.texto) == [
            "10/03 MERCADO 12/03 PADARIA",
            "11/03"
        ])
    }

    /// Com 4 datas, mas com um espaço de até 20% da largura da página
    /// entre elas, a página continua sendo uma coluna só.
    ///
    /// Aqui o maior espaço entre datas é 50, e 20% da largura (490) é 98.
    @Test("reconstruir: espaço pequeno entre datas não separa colunas")
    func espacoPequenoNaoSeparaColunas() {
        let fragmentos = [
            fragmento("10/03", x: 50, y: 700),
            fragmento("11/03", x: 50, y: 680),
            fragmento("12/03", x: 100, y: 700),
            fragmento("13/03", x: 100, y: 680),
            fragmento("TOTAL", x: 500, y: 660)
        ]

        let linhas = ReconstrutorLinhas.reconstruir(fragmentos, pagina: 0)

        #expect(linhas.map(\.texto) == [
            "10/03 12/03",
            "11/03 13/03",
            "TOTAL"
        ])
    }
}
