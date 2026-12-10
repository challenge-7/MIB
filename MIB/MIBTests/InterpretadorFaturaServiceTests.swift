//
//  InterpretadorFaturaServiceTests.swift
//  MIB
//
//  Created by Lucas on 30/11/26.
//

import Testing
@testable import MIB

/// Testes unitários do `InterpretadorFaturaService` e do `ErroInterpretacao`.
///
/// O serviço chama o modelo da Apple Intelligence diretamente, então estes
/// testes cobrem só o que não depende da resposta do modelo: as mensagens de
/// erro e o comportamento com lista vazia. A categorização em si não é testada
/// aqui, porque a resposta do modelo não é determinística.
///
/// A suíte roda em `@MainActor`, pois o serviço é `@MainActor`.
@MainActor
@Suite("InterpretadorFaturaService")
struct InterpretadorFaturaServiceTests {

    // MARK: - ErroInterpretacao

    /// O erro de modelo indisponível informa que a Apple Intelligence
    /// não está disponível no dispositivo.
    @Test("ErroInterpretacao: mensagem de modelo indisponível")
    func mensagemModeloIndisponivel() {
        let erro = ErroInterpretacao.modeloIndisponivel

        #expect(erro.errorDescription == """
    A Apple Intelligence não está disponível no momento.

    Verifique se o recurso está ativado em Ajustes > Apple Intelligence e Siri e se há atualizações do iOS disponíveis.
    """)
    }

    /// O erro de resposta inválida informa que as categorias retornadas
    /// pela Apple Intelligence são inconsistentes.
    @Test("ErroInterpretacao: mensagem de resposta inválida")
    func mensagemRespostaInvalida() {
        let erro = ErroInterpretacao.respostaInvalida

        #expect(erro.errorDescription == """
            A Apple Intelligence retornou informações inconsistentes.

            Tente gerar o relatório novamente.
            """)
    }

    // MARK: - categorizar

    /// Com lista vazia, o resultado depende do dispositivo:
    ///
    /// - Modelo disponível: retorna uma lista vazia.
    /// - Modelo indisponível (comum no simulador): lança
    ///   `ErroInterpretacao.modeloIndisponivel`.
    ///
    /// O teste passa nos dois cenários, desde que o comportamento
    /// seja o esperado para o cenário em que está rodando.
    @Test("categorizar: lista vazia respeita a disponibilidade do modelo")
    func categorizarListaVazia() async throws {
        let sut = InterpretadorFaturaService()

        do {
            let categorias = try await sut.categorizar([])

            #expect(sut.disponivel)
            #expect(categorias.isEmpty)

        } catch ErroInterpretacao.modeloIndisponivel {
            #expect(!sut.disponivel)
        }
    }
}
