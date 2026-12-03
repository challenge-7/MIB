//
//  IdentificadorTotaisTests.swift
//  MIB
//
//  Created by Lucas on 30/11/26.
//

import Foundation
import Testing
@testable import MIB

/// Suíte de testes responsável por verificar a identificação de valores financeiros nas faturas.
///
/// A `IdentificadorTotaisTests` valida o comportamento do
/// `IdentificadorTotais`, verificando se os valores de IOF internacional
/// e os totais declarados são identificados corretamente.
///
/// Os testes contemplam:
///
/// - Identificação do valor do IOF internacional.
/// - Reconhecimento de valores com separadores de milhar.
/// - Tratamento de situações em que o IOF não é encontrado.
/// - Identificação do total declarado por descrições principais.
/// - Reconhecimento do rótulo alternativo `TOTAL A PAGAR`.
/// - Identificação do valor apresentado na linha seguinte ao título `VALOR TOTAL`.
/// - Tratamento de situações em que o total declarado não é encontrado.
///
/// A suíte utiliza o framework `Testing` para verificar os resultados
/// esperados por meio de asserções.
@Suite("IdentificadorTotais")
struct IdentificadorTotaisTests {

    // MARK: - Auxiliares

    /// Cria uma linha de página para utilização nos cenários de teste.
    ///
    /// O método constrói um objeto `LinhaPagina` utilizando
    /// o texto informado e um índice de página fixo.
    ///
    /// - Parameter texto: Conteúdo textual que será armazenado na linha.
    ///
    /// - Returns: Um objeto `LinhaPagina` preparado para os testes.
    private func linha(_ texto: String) -> LinhaPagina {

        LinhaPagina(pagina: 1, texto: texto)
    }

    /// Converte uma representação textual em um valor Decimal para os testes.
    ///
    /// A conversão utiliza a configuração regional `en_US_POSIX`
    /// para interpretar corretamente os valores decimais utilizados
    /// nas verificações.
    ///
    /// Caso a conversão não seja possível, registra uma falha por meio
    /// de `Issue.record` e retorna `.zero` como valor alternativo.
    ///
    /// - Parameter texto: Representação textual do valor que será convertido.
    ///
    /// - Returns: Valor convertido para `Decimal` ou `.zero`
    ///   quando a conversão não puder ser realizada.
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

    // MARK: - IOF internacional

    /// Verifica se o valor do IOF internacional é identificado corretamente.
    ///
    /// O teste fornece uma linha contendo a descrição
    /// `REPASSE DE IOF INTERNACIONAL` seguida de um valor monetário.
    ///
    /// Verifica se o método `identificarIOFInternacional`
    /// reconhece o valor informado e o converte corretamente para `Decimal`.
    ///
    /// O resultado esperado é `12.34`.
    @Test("Identifica valor do IOF internacional")
    func identificarIOFInternacional() {

        let resultado = IdentificadorTotais.identificarIOFInternacional([

            linha("REPASSE DE IOF INTERNACIONAL 12,34")
        ])

        #expect(resultado == decimal("12.34"))
    }

    /// Verifica se o identificador reconhece valores de IOF
    /// que apresentam separadores de milhar.
    ///
    /// O teste utiliza um valor monetário no formato brasileiro,
    /// contendo ponto como separador de milhares e vírgula como
    /// separador decimal.
    ///
    /// Verifica se o valor textual `1.234,56` é convertido
    /// corretamente para `Decimal`.
    ///
    /// O resultado esperado é `1234.56`.
    @Test("Reconhece IOF com separador de milhar")
    func identificarIOFComMilhar() {

        let resultado = IdentificadorTotais.identificarIOFInternacional([

            linha("REPASSE DE IOF INTERNACIONAL 1.234,56")
        ])

        #expect(resultado == decimal("1234.56"))
    }

    /// Verifica se o método retorna nil quando não existe
    /// uma identificação de IOF internacional.
    ///
    /// O teste fornece uma linha contendo uma compra internacional,
    /// sem a descrição utilizada para identificar o repasse de IOF.
    ///
    /// Verifica se o método não interpreta uma movimentação comum
    /// como valor de IOF internacional.
    @Test("Retorna nil quando não existe IOF internacional")
    func IOFInexistente() {

        let resultado = IdentificadorTotais.identificarIOFInternacional([

            linha("COMPRA INTERNACIONAL 100,00")
        ])

        #expect(resultado == nil)
    }

    // MARK: - Total declarado

    /// Verifica se o identificador reconhece o total declarado
    /// utilizando uma descrição principal.
    ///
    /// O teste utiliza o rótulo `TOTAL DOS LANÇAMENTOS ATUAIS`
    /// acompanhado de um valor monetário com símbolo `R$`
    /// e separador de milhar.
    ///
    /// Verifica se o valor identificado é convertido corretamente
    /// para `Decimal`.
    ///
    /// O resultado esperado é `1234.56`.
    @Test("Identifica total declarado principal")
    func identificarTotalPrincipal() {

        let resultado = IdentificadorTotais.identificarTotalDeclarado([

            linha("TOTAL DOS LANÇAMENTOS ATUAIS R$ 1.234,56")
        ])

        #expect(resultado == decimal("1234.56"))
    }

    /// Verifica se o identificador reconhece o total declarado
    /// utilizando o rótulo alternativo `TOTAL A PAGAR`.
    ///
    /// O teste fornece uma linha contendo a descrição alternativa
    /// e um valor monetário sem separador de milhar.
    ///
    /// Verifica se o método identifica e converte o valor informado
    /// quando não existe correspondência com os padrões principais.
    ///
    /// O resultado esperado é `987.65`.
    @Test("Identifica total a pagar pelo rótulo alternativo")
    func identificarTotalAlternativo() {

        let resultado = IdentificadorTotais.identificarTotalDeclarado([

            linha("TOTAL A PAGAR 987,65")
        ])

        #expect(resultado == decimal("987.65"))
    }

    /// Verifica se o identificador encontra o total declarado
    /// quando o título e o valor estão em linhas separadas.
    ///
    /// O teste fornece duas linhas:
    ///
    /// - A primeira contém o título `VALOR TOTAL`.
    /// - A segunda contém o valor monetário iniciado por `R$`.
    ///
    /// Verifica se o método identifica o título e consulta
    /// a linha seguinte para recuperar e converter o valor.
    ///
    /// O resultado esperado é `456.78`.
    @Test("Identifica valor total na linha seguinte")
    func identificarTotalNaLinhaSeguinte() {

        let resultado = IdentificadorTotais.identificarTotalDeclarado([

            linha("VALOR TOTAL"),
            linha("R$ 456,78")
        ])

        #expect(resultado == decimal("456.78"))
    }

    /// Verifica se o método retorna nil quando não encontra
    /// nenhuma descrição ou valor reconhecido como total declarado.
    ///
    /// O teste fornece uma linha contendo apenas a descrição
    /// de uma compra, sem os rótulos utilizados pelos padrões
    /// de identificação do total da fatura.
    ///
    /// Verifica se o método não interpreta o valor de uma compra
    /// como total declarado do documento.
    @Test("Retorna nil quando não encontra total declarado")
    func totalDeclaradoInexistente() {

        let resultado = IdentificadorTotais.identificarTotalDeclarado([

            linha("VALOR DA COMPRA 100,00")
        ])

        #expect(resultado == nil)
    }

}
