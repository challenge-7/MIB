//
//  ImportacaoViewModelTests.swift
//  MIB
//
//  Created by Lucas on 30/11/26.
//

import Foundation
import Testing
@testable import MIB

/// Suíte de testes responsável por verificar o comportamento do modelo de importação de faturas.
///
/// A `ImportacaoViewModelTests` valida as funcionalidades do
/// `ImportacaoViewModel`, verificando o gerenciamento dos estados
/// de importação, análise, revisão e visualização dos relatórios.
///
/// Os testes contemplam:
///
/// - Estado inicial do modelo.
/// - Importação de arquivos PDF.
/// - Análise de faturas sem documentos disponíveis.
/// - Atualização das categorias e dos tipos de movimentação.
/// - Atualização do nome do relatório.
/// - Validação das condições para visualizar um relatório.
/// - Navegação entre as etapas de revisão e prévia.
/// - Descarte dos dados temporários.
/// - Mensagens de erro relacionadas aos relatórios.
///
/// A suíte utiliza o framework `Testing` para verificar os resultados
/// esperados das operações do modelo.
///
/// A anotação `@MainActor` garante que os testes sejam executados
/// no contexto do ator principal, respeitando o isolamento
/// de concorrência do modelo de importação.
@MainActor
@Suite("ImportacaoViewModel")
struct ImportacaoViewModelTests {

    // MARK: - Auxiliares

    /// Cria um lançamento temporário para utilização nos cenários de teste.
    ///
    /// O método constrói um objeto `LancamentoTemporario` com valores
    /// padrão para data, descrição, valor, tipo, categoria e arquivo de origem.
    ///
    /// Os parâmetros permitem personalizar a descrição, o tipo
    /// e a categoria do lançamento quando necessário.
    ///
    /// - Parameters:
    ///   - descricao: Descrição do lançamento. O valor padrão é `SUPERMERCADO`.
    ///   - tipo: Tipo da movimentação. O valor padrão é `compra`.
    ///   - categoria: Categoria financeira. O valor padrão é `Alimentação`.
    ///
    /// - Returns: Um objeto `LancamentoTemporario` preparado para os testes.
    private func criarLancamento(
        descricao: String = "SUPERMERCADO",
        tipo: String = "compra",
        categoria: String = "Alimentação"
    ) -> LancamentoTemporario {

        LancamentoTemporario(
            data: "10/11",
            descricao: descricao,
            valorCentavos: 15000,
            tipo: tipo,
            categoria: categoria,
            nomeArquivoOrigem: "fatura.pdf"
        )
    }

    /// Cria um relatório temporário para utilização nos cenários de teste.
    ///
    /// O método permite definir o nome do relatório e a lista
    /// de lançamentos associados.
    ///
    /// - Parameters:
    ///   - nome: Nome do relatório. O valor padrão é `Relatório de teste`.
    ///   - lancamentos: Lista de lançamentos temporários.
    ///     O valor padrão é uma lista vazia.
    ///
    /// - Returns: Um objeto `RelatorioTemporario` preparado para os testes.
    private func criarRelatorio(
        nome: String = "Relatório de teste",
        lancamentos: [LancamentoTemporario] = []
    ) -> RelatorioTemporario {

        RelatorioTemporario(
            nome: nome,
            lancamentos: lancamentos
        )
    }

    /// Compara duas etapas de relatório sem exigir que `EtapaRelatorio`
    /// implemente o protocolo `Equatable`.
    ///
    /// O método utiliza uma comparação por padrões para verificar
    /// se a etapa atual corresponde à etapa esperada.
    ///
    /// São consideradas as seguintes etapas:
    ///
    /// - `.importacao`
    /// - `.revisao`
    /// - `.previa`
    ///
    /// - Parameters:
    ///   - atual: Etapa atualmente apresentada pelo modelo.
    ///   - esperada: Etapa que deve ser comparada com a atual.
    ///
    /// - Returns: `true` quando as duas etapas correspondem;
    ///   caso contrário, retorna `false`.
    private func estaNaEtapa(
        _ atual: EtapaRelatorio,
        _ esperada: EtapaRelatorio
    ) -> Bool {

        switch (atual, esperada) {
        case (.importacao, .importacao),
             (.revisao, .revisao),
             (.previa, .previa):
            return true
        default:
            return false
        }
    }

    // MARK: - Estado inicial

    /// Verifica se o modelo de importação inicia com seus valores padrão.
    ///
    /// O teste cria uma instância do `ImportacaoViewModel` e verifica
    /// se suas propriedades estão configuradas corretamente antes
    /// de qualquer operação de importação.
    ///
    /// São verificadas:
    ///
    /// - Lista de faturas inicialmente vazia.
    /// - Ausência de relatório temporário.
    /// - Etapa inicial de importação.
    /// - Estado de processamento desativado.
    /// - Progresso inicial igual a zero.
    /// - Mensagem inicial de orientação ao usuário.
    /// - Ausência de erro de salvamento.
    @Test("Inicia com estado padrão")
    func estadoInicial() {

        let sut = ImportacaoViewModel()

        #expect(sut.faturas.isEmpty)
        #expect(sut.relatorioTemporario == nil)
        #expect(estaNaEtapa(sut.etapa, .importacao))
        #expect(!sut.processando)
        #expect(sut.progresso == 0)
        #expect(sut.mensagem == "Selecione suas faturas.")
        #expect(sut.erroSalvamento == nil)
    }

    // MARK: - Importação de PDFs

    /// Verifica o comportamento da importação quando nenhum arquivo é selecionado.
    ///
    /// O teste chama `importarPDFs` com uma lista vazia e verifica
    /// se o modelo mantém a lista de faturas vazia e apresenta
    /// a mensagem correspondente à ausência de documentos selecionados.
    @Test("Importação sem arquivos selecionados")
    func importarListaVazia() {

        let sut = ImportacaoViewModel()

        sut.importarPDFs([])

        #expect(sut.faturas.isEmpty)
        #expect(sut.mensagem == "Nenhum PDF foi selecionado.")
    }

    /// Verifica o tratamento de erros durante a importação
    /// de um arquivo PDF inexistente.
    ///
    /// O teste fornece uma URL correspondente a um caminho
    /// de arquivo inexistente e verifica se a importação
    /// não adiciona faturas e apresenta uma mensagem de erro.
    ///
    /// A mensagem retornada deve começar com
    /// `Erro na importação:`.
    @Test("Importação de arquivo inexistente apresenta erro")
    func importarArquivoInexistente() {

        let sut = ImportacaoViewModel()

        let url = URL(
            fileURLWithPath: "/caminho/inexistente/fatura.pdf"
        )

        sut.importarPDFs([url])

        #expect(sut.faturas.isEmpty)
        #expect(sut.mensagem.hasPrefix("Erro na importação:"))
    }

    // MARK: - Análise das faturas

    /// Verifica o comportamento da análise quando não existem faturas importadas.
    ///
    /// O teste executa o método assíncrono `analisarFaturas`
    /// em uma instância sem documentos disponíveis.
    ///
    /// Verifica se o modelo:
    ///
    /// - Não inicia o processamento.
    /// - Apresenta uma mensagem solicitando uma fatura válida.
    /// - Mantém o progresso em zero.
    /// - Não cria um relatório temporário.
    @Test("Análise sem faturas solicita uma importação válida")
    func analisarSemFaturas() async {

        let sut = ImportacaoViewModel()

        await sut.analisarFaturas()

        #expect(!sut.processando)
        #expect(
            sut.mensagem == "Selecione pelo menos uma fatura válida."
        )
        #expect(sut.progresso == 0)
        #expect(sut.relatorioTemporario == nil)
    }

    // MARK: - Atualização de categorias

    /// Verifica se a categoria de um lançamento pode ser atualizada.
    ///
    /// O teste cria um relatório temporário contendo um lançamento
    /// e utiliza `atualizarCategoria` para modificar sua categoria.
    ///
    /// Verifica se o modelo localiza o lançamento pelo identificador
    /// informado e atualiza sua categoria para o novo valor.
    @Test("Atualiza categoria de um lançamento")
    func atualizarCategoria() {

        let sut = ImportacaoViewModel()
        let lancamento = criarLancamento()

        sut.relatorioTemporario = criarRelatorio(
            lancamentos: [lancamento]
        )

        sut.atualizarCategoria(
            id: lancamento.id,
            categoria: "Mercado"
        )

        #expect(
            sut.relatorioTemporario?.lancamentos.first?.categoria
                == "Mercado"
        )
    }

    /// Verifica se uma atualização de categoria não modifica
    /// lançamentos quando o identificador informado não existe.
    ///
    /// O teste cria um relatório com um lançamento e solicita
    /// uma atualização utilizando um identificador UUID diferente.
    ///
    /// Verifica se a categoria original permanece inalterada.
    @Test("Não altera categoria quando o ID não existe")
    func atualizarCategoriaIDInexistente() {

        let sut = ImportacaoViewModel()
        let lancamento = criarLancamento()

        sut.relatorioTemporario = criarRelatorio(
            lancamentos: [lancamento]
        )

        sut.atualizarCategoria(
            id: UUID(),
            categoria: "Transporte"
        )

        #expect(
            sut.relatorioTemporario?.lancamentos.first?.categoria
                == "Alimentação"
        )
    }

    // MARK: - Atualização de tipos

    /// Verifica se a alteração do tipo de um lançamento para estorno
    /// também atualiza sua categoria para `Estornos`.
    ///
    /// O teste cria um lançamento e utiliza `atualizarTipo`
    /// para modificar sua classificação para `estorno`.
    ///
    /// Verifica se:
    ///
    /// - O tipo do lançamento é atualizado para `estorno`.
    /// - A categoria associada é definida como `Estornos`.
    @Test("Alterar tipo para estorno define categoria Estornos")
    func atualizarTipoParaEstorno() {

        let sut = ImportacaoViewModel()
        let lancamento = criarLancamento()

        sut.relatorioTemporario = criarRelatorio(
            lancamentos: [lancamento]
        )

        sut.atualizarTipo(
            id: lancamento.id,
            tipo: "estorno"
        )

        #expect(
            sut.relatorioTemporario?.lancamentos.first?.tipo
                == "estorno"
        )

        #expect(
            sut.relatorioTemporario?.lancamentos.first?.categoria
                == "Estornos"
        )
    }

    /// Verifica se a categoria de um lançamento é redefinida
    /// quando um estorno é alterado para outro tipo de movimentação.
    ///
    /// O teste começa com um lançamento classificado como estorno
    /// e associado à categoria `Estornos`.
    ///
    /// Em seguida, altera o tipo para `compra` e verifica se:
    ///
    /// - O tipo do lançamento passa a ser `compra`.
    /// - A categoria é redefinida para `Outros`.
    @Test("Alterar estorno para outro tipo redefine categoria para Outros")
    func atualizarTipoRemoveCategoriaDeEstorno() {

        let sut = ImportacaoViewModel()
        let lancamento = criarLancamento(
            tipo: "estorno",
            categoria: "Estornos"
        )

        sut.relatorioTemporario = criarRelatorio(
            lancamentos: [lancamento]
        )

        sut.atualizarTipo(
            id: lancamento.id,
            tipo: "compra"
        )

        #expect(
            sut.relatorioTemporario?.lancamentos.first?.tipo
                == "compra"
        )

        #expect(
            sut.relatorioTemporario?.lancamentos.first?.categoria
                == "Outros"
        )
    }

    /// Verifica se uma categoria personalizada é preservada
    /// durante a alteração do tipo de uma movimentação.
    ///
    /// O teste cria um lançamento associado à categoria `Transporte`
    /// e altera seu tipo para `encargo`.
    ///
    /// Verifica se a categoria personalizada permanece inalterada
    /// após a atualização do tipo.
    @Test("Preserva categoria personalizada ao alterar tipo")
    func atualizarTipoPreservaCategoria() {

        let sut = ImportacaoViewModel()
        let lancamento = criarLancamento(
            categoria: "Transporte"
        )

        sut.relatorioTemporario = criarRelatorio(
            lancamentos: [lancamento]
        )

        sut.atualizarTipo(
            id: lancamento.id,
            tipo: "encargo"
        )

        #expect(
            sut.relatorioTemporario?.lancamentos.first?.categoria
                == "Transporte"
        )
    }

    // MARK: - Atualização do relatório

    /// Verifica se o nome do relatório temporário pode ser atualizado.
    ///
    /// O teste cria um relatório temporário e utiliza
    /// `atualizarNome` para modificar seu nome.
    ///
    /// Verifica se o novo nome é armazenado corretamente
    /// na propriedade `relatorioTemporario`.
    @Test("Atualiza nome do relatório")
    func atualizarNome() {

        let sut = ImportacaoViewModel()

        sut.relatorioTemporario = criarRelatorio()

        sut.atualizarNome("Relatório novembro")

        #expect(
            sut.relatorioTemporario?.nome == "Relatório novembro"
        )
    }

    // MARK: - Visualização do relatório

    /// Verifica se a visualização do relatório é impedida
    /// quando o nome está vazio.
    ///
    /// O teste cria um relatório temporário sem nome
    /// e solicita sua visualização.
    ///
    /// Verifica se o modelo permanece na etapa de importação
    /// e apresenta uma mensagem solicitando o preenchimento do nome.
    @Test("Não permite visualizar relatório sem nome")
    func visualizarRelatorioSemNome() {

        let sut = ImportacaoViewModel()

        sut.relatorioTemporario = criarRelatorio(nome: "")

        sut.visualizarRelatorio()

        #expect(estaNaEtapa(sut.etapa, .importacao))
        #expect(
            sut.mensagem == "Informe um nome para o relatório."
        )
    }

    /// Verifica se a visualização do relatório é impedida
    /// quando o nome contém somente espaços em branco.
    ///
    /// O teste utiliza diferentes entradas contendo espaços
    /// para verificar a validação do nome do relatório.
    ///
    /// Os valores são fornecidos por meio de `arguments`,
    /// permitindo executar o cenário para cada entrada definida.
    ///
    /// Verifica se o modelo permanece na etapa de importação
    /// e apresenta a mensagem correspondente à ausência
    /// de um nome válido.
    ///
    /// - Parameter nome: Nome do relatório utilizado no cenário de teste.
    @Test(
        "Não permite visualizar relatório com nome contendo apenas espaços",
        arguments: ["   ", "        "]
    )
    func visualizarRelatorioNomeComEspacos(nome: String) {

        let sut = ImportacaoViewModel()

        sut.relatorioTemporario = criarRelatorio(nome: nome)

        sut.visualizarRelatorio()

        #expect(estaNaEtapa(sut.etapa, .importacao))
        #expect(
            sut.mensagem == "Informe um nome para o relatório."
        )
    }

    /// Verifica se a visualização é permitida quando o relatório
    /// possui um nome válido.
    ///
    /// O teste cria um relatório temporário com o nome padrão
    /// e solicita sua visualização.
    ///
    /// Verifica se o modelo avança para a etapa de prévia do relatório.
    @Test("Permite visualizar relatório com nome válido")
    func visualizarRelatorioValido() {

        let sut = ImportacaoViewModel()

        sut.relatorioTemporario = criarRelatorio()

        sut.visualizarRelatorio()

        #expect(estaNaEtapa(sut.etapa, .previa))
    }

    /// Verifica o retorno da etapa de prévia para a etapa de revisão.
    ///
    /// O teste cria um relatório temporário, solicita sua visualização
    /// e executa `voltarParaRevisao`.
    ///
    /// Verifica se o modelo retorna corretamente para a etapa de revisão.
    @Test("Retorna da prévia para a revisão")
    func voltarParaRevisao() {

        let sut = ImportacaoViewModel()

        sut.relatorioTemporario = criarRelatorio()

        sut.visualizarRelatorio()
        sut.voltarParaRevisao()

        #expect(estaNaEtapa(sut.etapa, .revisao))
    }

    // MARK: - Descarte

    /// Verifica se o descarte do relatório limpa os dados temporários
    /// e retorna o modelo ao estado inicial de importação.
    ///
    /// O teste cria um relatório com um lançamento,
    /// percorre as etapas de visualização e revisão
    /// e executa o método `descartar`.
    ///
    /// Verifica se:
    ///
    /// - A lista de faturas é esvaziada.
    /// - O relatório temporário é removido.
    /// - A etapa retorna para importação.
    /// - O progresso é redefinido para zero.
    /// - A mensagem inicial é restaurada.
    @Test("Descartar limpa os dados temporários")
    func descartar() {

        let sut = ImportacaoViewModel()
        let lancamento = criarLancamento()

        sut.relatorioTemporario = criarRelatorio(
            lancamentos: [lancamento]
        )

        sut.visualizarRelatorio()
        sut.voltarParaRevisao()
        sut.descartar()

        #expect(sut.faturas.isEmpty)
        #expect(sut.relatorioTemporario == nil)
        #expect(estaNaEtapa(sut.etapa, .importacao))
        #expect(sut.progresso == 0)
        #expect(sut.mensagem == "Selecione suas faturas.")
    }

    // MARK: - ErroRelatorio

    /// Verifica a mensagem apresentada pelo erro de valor financeiro inválido.
    ///
    /// O teste cria um erro `ErroRelatorio.valorInvalido`
    /// utilizando a descrição de um estabelecimento e um valor textual inválido.
    ///
    /// Verifica se a propriedade `errorDescription` retorna
    /// a mensagem correspondente ao estabelecimento e ao valor informado.
    @Test("ErroRelatorio apresenta mensagem de valor inválido")
    func mensagemValorInvalido() {

        let erro = ErroRelatorio.valorInvalido(
            "SUPERMERCADO",
            "abc"
        )

        #expect(
            erro.errorDescription
                == "Valor inválido em SUPERMERCADO: abc"
        )
    }

    /// Verifica a mensagem apresentada quando uma fatura
    /// não está financeiramente conciliada.
    ///
    /// O teste cria um erro `ErroRelatorio.faturaNaoConciliada`
    /// utilizando o nome de um arquivo PDF.
    ///
    /// Verifica se a propriedade `errorDescription` retorna
    /// a mensagem informando que a fatura apresenta divergências
    /// financeiras e precisa ser revisada.
    @Test("ErroRelatorio apresenta mensagem de fatura não conciliada")
    func mensagemFaturaNaoConciliada() {

        let erro = ErroRelatorio.faturaNaoConciliada(
            "fatura.pdf"
        )

        #expect(
            erro.errorDescription
                == "A fatura fatura.pdf apresenta divergências financeiras e precisa ser revisada."
        )
    }
}
