//
//  LeitorPDFService.swift
//  MIB
//
//  Created by Gabriel Groppo on 25/11/26.
//

//
//  LeitorPDFService.swift
//  MIB
//
//  Created by Gabriel Groppo on 25/11/26.
//

import Foundation
import PDFKit

/// Erros que podem ocorrer durante a leitura e extração de conteúdo de arquivos PDF.
///
/// O `ErroLeituraPDF` implementa `LocalizedError` para fornecer mensagens
/// descritivas sobre falhas na abertura de documentos ou na extração
/// de conteúdo textual.
///
/// Os erros permitem identificar quando um documento não pode ser aberto
/// ou quando não existem informações textuais disponíveis para extração.
enum ErroLeituraPDF: LocalizedError {

    /// Indica que não foi possível abrir ou acessar o documento PDF.
    case documentoInvalido

    /// Indica que o documento não contém texto que possa ser extraído.
    case textoNaoEncontrado

    /// Retorna a descrição textual correspondente ao erro ocorrido.
    ///
    /// As mensagens são apresentadas de acordo com o caso identificado,
    /// permitindo informar ao usuário a causa da falha.
    ///
    /// - Returns: Uma mensagem localizada em português descrevendo o erro.
    var errorDescription: String? {

        switch self {

        case .documentoInvalido:
            return "Não foi possível abrir o arquivo PDF."

        case .textoNaoEncontrado:
            return "O PDF não contém texto que possa ser extraído."
        }
    }
}

/// Serviço responsável pela leitura de documentos PDF e extração de informações textuais.
///
/// O `LeitorPDFService` utiliza o framework `PDFKit` para abrir documentos
/// PDF, extrair seu conteúdo textual e identificar fragmentos digitais
/// presentes em páginas específicas.
///
/// O serviço disponibiliza operações de leitura por meio de URLs
/// e dados binários (`Data`), permitindo trabalhar tanto com arquivos
/// selecionados pelo usuário quanto com documentos já carregados em memória.
///
/// Também realiza a seleção de páginas relevantes com base em indicadores
/// relacionados a transações e lançamentos financeiros, reduzindo
/// a quantidade de informações desnecessárias nas etapas posteriores
/// do processamento.
///
/// Os fragmentos extraídos preservam suas posições geométricas
/// no documento, permitindo identificar a localização de cada trecho
/// de texto na página.
struct LeitorPDFService {

    // MARK: - Extração de texto

    /// Extrai o conteúdo textual de um documento PDF a partir de sua URL.
    ///
    /// O método solicita acesso ao arquivo por meio de
    /// `startAccessingSecurityScopedResource()`, permitindo a leitura
    /// de documentos protegidos por acesso baseado em escopo de segurança.
    ///
    /// Em seguida, utiliza `PDFDocument` para abrir o arquivo
    /// e encaminha o documento para a seleção das páginas relevantes.
    ///
    /// O conteúdo extraído é validado para verificar se existe
    /// texto disponível antes de ser retornado.
    ///
    /// - Parameter url: URL do arquivo PDF que será lido.
    ///
    /// - Returns: Conteúdo textual extraído das páginas selecionadas
    ///   do documento, representado por uma `String`.
    ///
    /// - Throws:
    ///   - `ErroLeituraPDF.documentoInvalido` quando não é possível
    ///     abrir o documento PDF.
    ///   - `ErroLeituraPDF.textoNaoEncontrado` quando não existe
    ///     conteúdo textual disponível para extração.
    ///
    /// - Important: O acesso ao recurso é encerrado automaticamente
    ///   por meio de `defer`, caso a solicitação de acesso tenha sido
    ///   concedida.
    func extrairTexto(de url: URL) throws -> String {

        let acessoAutorizado = url.startAccessingSecurityScopedResource()

        defer {
            if acessoAutorizado {
                url.stopAccessingSecurityScopedResource()
            }
        }

        guard let documento = PDFDocument(url: url) else {
            throw ErroLeituraPDF.documentoInvalido
        }

        let texto = selecionarPaginasRelevantes(
            documento: documento
        )

        guard !texto.trimmingCharacters(
            in: .whitespacesAndNewlines
        ).isEmpty else {
            throw ErroLeituraPDF.textoNaoEncontrado
        }

        return texto
    }

    /// Extrai o conteúdo textual de um documento PDF a partir de seus dados binários.
    ///
    /// O método recebe o conteúdo do arquivo como `Data` e utiliza
    /// `PDFDocument(data:)` para realizar a abertura do documento em memória.
    ///
    /// Após a abertura, encaminha o PDF para a seleção das páginas relevantes,
    /// utilizando os mesmos critérios de identificação aplicados
    /// na extração por URL.
    ///
    /// O conteúdo obtido é validado para garantir que existam informações
    /// textuais antes de ser retornado.
    ///
    /// - Parameter dadosPDF: Dados binários do documento PDF que será lido.
    ///
    /// - Returns: Conteúdo textual extraído das páginas selecionadas
    ///   do documento, representado por uma `String`.
    ///
    /// - Throws:
    ///   - `ErroLeituraPDF.documentoInvalido` quando os dados não podem
    ///     ser interpretados como um documento PDF.
    ///   - `ErroLeituraPDF.textoNaoEncontrado` quando não existe
    ///     conteúdo textual disponível para extração.
    ///
    /// - Important: Este método recebe os dados do documento diretamente,
    ///   não realizando a solicitação de acesso a recursos por URL.
    func extrairTexto(de dadosPDF: Data) throws -> String {

        guard let documento = PDFDocument(data: dadosPDF) else {
            throw ErroLeituraPDF.documentoInvalido
        }

        let texto = selecionarPaginasRelevantes(
            documento: documento
        )

        guard !texto.trimmingCharacters(
            in: .whitespacesAndNewlines
        ).isEmpty else {
            throw ErroLeituraPDF.textoNaoEncontrado
        }

        return texto
    }

    // MARK: - Extração de fragmentos digitais

    /// Extrai os fragmentos textuais digitais de uma página de um arquivo PDF.
    ///
    /// O método abre o documento a partir de sua URL e seleciona
    /// o conteúdo textual presente na área completa da página informada.
    ///
    /// Os fragmentos são separados por linha utilizando
    /// `selectionsByLine()`.
    ///
    /// Para cada linha identificada, o método:
    ///
    /// 1. Obtém o conteúdo textual correspondente.
    /// 2. Remove espaços em branco e quebras de linha excedentes.
    /// 3. Descarta fragmentos sem conteúdo textual.
    /// 4. Recupera os limites geométricos da linha na página.
    /// 5. Constrói um objeto `FragmentoTexto` com o conteúdo
    ///    e sua respectiva posição.
    ///
    /// - Parameters:
    ///   - url: URL do documento PDF que será analisado.
    ///   - indicePagina: Índice da página da qual os fragmentos
    ///     serão extraídos.
    ///
    /// - Returns: Uma lista de objetos `FragmentoTexto` contendo
    ///   os textos identificados e suas respectivas posições geométricas.
    ///
    /// - Throws: `ErroLeituraPDF.documentoInvalido` quando não é possível
    ///   abrir o documento ou localizar a página solicitada.
    ///
    /// - Important: Caso a página não possua uma seleção textual disponível,
    ///   o método retorna uma lista vazia. O acesso ao arquivo é encerrado
    ///   automaticamente quando a leitura é finalizada.
    func extrairFragmentosDigitais(
        de url: URL,
        indicePagina: Int
    ) throws -> [FragmentoTexto] {

        let acessoAutorizado = url.startAccessingSecurityScopedResource()

        defer {
            if acessoAutorizado {
                url.stopAccessingSecurityScopedResource()
            }
        }

        guard let documento = PDFDocument(url: url),
              let pagina = documento.page(at: indicePagina) else {

            throw ErroLeituraPDF.documentoInvalido
        }

        let area = pagina.bounds(for: .mediaBox)

        guard let selecao = pagina.selection(for: area) else {
            return []
        }

        return selecao.selectionsByLine().compactMap { linha in

            guard let texto = linha.string?
                .trimmingCharacters(in: .whitespacesAndNewlines),
                  !texto.isEmpty else {

                return nil
            }

            return FragmentoTexto(
                texto: texto,
                caixa: linha.bounds(for: pagina)
            )
        }
    }

    /// Extrai os fragmentos textuais digitais de uma página a partir dos dados do PDF.
    ///
    /// O método recebe os dados binários do documento e utiliza
    /// `PDFDocument(data:)` para abrir o arquivo em memória.
    ///
    /// Em seguida, localiza a página solicitada e seleciona
    /// sua área completa para identificar os fragmentos textuais.
    ///
    /// Os fragmentos são separados por linha utilizando
    /// `selectionsByLine()`.
    ///
    /// Para cada linha identificada, o método:
    ///
    /// 1. Obtém o conteúdo textual correspondente.
    /// 2. Remove espaços em branco e quebras de linha excedentes.
    /// 3. Descarta fragmentos sem conteúdo textual.
    /// 4. Recupera os limites geométricos da linha na página.
    /// 5. Constrói um objeto `FragmentoTexto` com o texto
    ///    e sua respectiva posição.
    ///
    /// - Parameters:
    ///   - dadosPDF: Dados binários do documento PDF que será analisado.
    ///   - indicePagina: Índice da página da qual os fragmentos
    ///     serão extraídos.
    ///
    /// - Returns: Uma lista de objetos `FragmentoTexto` contendo
    ///   os textos identificados e suas respectivas posições geométricas.
    ///
    /// - Throws: `ErroLeituraPDF.documentoInvalido` quando não é possível
    ///   interpretar os dados como PDF ou localizar a página solicitada.
    ///
    /// - Important: Caso a página não possua uma seleção textual disponível,
    ///   o método retorna uma lista vazia. Os dados são recebidos diretamente
    ///   em memória, sem necessidade de solicitar acesso a uma URL.
    func extrairFragmentosDigitais(
        de dadosPDF: Data,
        indicePagina: Int
    ) throws -> [FragmentoTexto] {

        guard let documento = PDFDocument(data: dadosPDF),
              let pagina = documento.page(at: indicePagina) else {

            throw ErroLeituraPDF.documentoInvalido
        }

        let area = pagina.bounds(for: .mediaBox)

        guard let selecao = pagina.selection(for: area) else {
            return []
        }

        return selecao.selectionsByLine().compactMap { linha in

            guard let texto = linha.string?
                .trimmingCharacters(in: .whitespacesAndNewlines),
                  !texto.isEmpty else {

                return nil
            }

            return FragmentoTexto(
                texto: texto,
                caixa: linha.bounds(for: pagina)
            )
        }
    }

    // MARK: - Seleção de páginas relevantes

    /// Seleciona e reúne as páginas do PDF que apresentam informações relevantes
    /// para a identificação de transações financeiras.
    ///
    /// O método percorre todas as páginas do documento e procura indicadores
    /// textuais relacionados a movimentações e despesas, como:
    ///
    /// - TRANSAÇÕES
    /// - TRANSACOES
    /// - LANÇAMENTOS
    /// - LANCAMENTOS
    /// - SUAS COMPRAS
    /// - DESPESAS
    /// - DETALHAMENTO DE COMPRAS
    ///
    /// A verificação é realizada convertendo o conteúdo de cada página
    /// para letras maiúsculas antes da comparação.
    ///
    /// Quando uma página contém pelo menos um dos indicadores,
    /// seu conteúdo textual é adicionado ao resultado.
    ///
    /// Caso nenhuma página apresente os indicadores definidos,
    /// o método retorna o texto completo do documento.
    ///
    /// - Parameter documento: Documento PDF aberto por meio do PDFKit.
    ///
    /// - Returns: Texto reunido das páginas identificadas como relevantes.
    ///   Caso nenhum indicador seja encontrado, retorna o texto completo
    ///   disponível no documento ou uma string vazia.
    ///
    /// - Note: Este método é privado e utilizado internamente
    ///   pelos métodos de extração de texto.
    private func selecionarPaginasRelevantes(
        documento: PDFDocument
    ) -> String {

        let indicadores = [
            "TRANSAÇÕES",
            "TRANSACOES",
            "LANÇAMENTOS",
            "LANCAMENTOS",
            "SUAS COMPRAS",
            "DESPESAS",
            "DETALHAMENTO DE COMPRAS"
        ]

        var paginasRelevantes: [String] = []

        for indice in 0..<documento.pageCount {

            guard let pagina = documento.page(at: indice),
                  let texto = pagina.string else {

                continue
            }

            let textoMaiusculo = texto.uppercased()

            let contemTransacoes = indicadores.contains {
                textoMaiusculo.contains($0)
            }

            if contemTransacoes {
                paginasRelevantes.append(texto)
            }
        }

        guard !paginasRelevantes.isEmpty else {
            return documento.string ?? ""
        }

        return paginasRelevantes.joined(separator: "\n")
    }
}
