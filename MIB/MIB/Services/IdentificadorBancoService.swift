//
//  IdentificadorBancoService.swift
//  MIB
//
//  Created by Lucas on 02/12/26.
//

import Foundation
import FoundationModels
import PDFKit

/// Modelo estruturado que representa o resultado da análise visual de uma fatura.
///
/// A estrutura utiliza `@Generable` para permitir que o Foundation Models
/// gere uma resposta estruturada contendo o nome da instituição financeira
/// identificada visualmente no documento.
///
/// O modelo pode reconhecer bancos, fintechs e outras instituições financeiras.
/// Caso não seja possível identificar a instituição, a instrução orienta
/// o modelo a retornar "Não identificado".
@Generable
struct AnaliseVisualBanco {

    /// Nome da instituição financeira identificada durante a análise visual.
    ///
    /// A propriedade utiliza `@Guide` para orientar o modelo na geração
    /// do resultado, especificando quais informações devem ser identificadas
    /// e qual resposta utilizar quando não houver identificação.
    @Guide(description: """
    Nome da instituição financeira emissora identificada
    visualmente. Pode ser qualquer banco, fintech ou
    instituição financeira. Se não for possível identificar,
    retorne Não identificado.
    """)
    var nomeInstituicao: String
}

/// Erros que podem ocorrer durante o processo de identificação bancária.
///
/// O `ErroIdentificacaoBanco` implementa `LocalizedError` para fornecer
/// mensagens descritivas sobre as falhas encontradas durante a verificação
/// da disponibilidade do modelo, abertura do PDF e conversão da página
/// em imagem.
enum ErroIdentificacaoBanco: LocalizedError {

    /// Indica que o Apple Intelligence não está disponível no dispositivo.
    case modeloIndisponivel

    /// Indica que não foi possível abrir o arquivo PDF informado.
    case pdfInvalido

    /// Indica que o documento PDF não possui páginas disponíveis.
    case pdfSemPaginas

    /// Indica que não foi possível converter a página do PDF em imagem.
    case imagemIndisponivel

    /// Retorna a descrição textual correspondente ao erro ocorrido.
    ///
    /// As mensagens são apresentadas de acordo com o caso identificado,
    /// permitindo informar ao usuário a causa da falha.
    ///
    /// - Returns: Uma mensagem localizada em português descrevendo o erro.
    var errorDescription: String? {

        switch self {

        case .modeloIndisponivel:
            return "A Apple Intelligence não está disponível."

        case .pdfInvalido:
            return "Não foi possível abrir o PDF."

        case .pdfSemPaginas:
            return "O PDF não possui páginas."

        case .imagemIndisponivel:
            return "Não foi possível converter a página em imagem."
        }
    }
}

/// Serviço responsável pela identificação visual da instituição financeira emissora de uma fatura.
///
/// O `IdentificadorBancoService` utiliza o framework `FoundationModels`
/// para analisar visualmente a primeira página de um documento PDF.
///
/// O processamento envolve a abertura do arquivo com `PDFKit`,
/// a conversão da primeira página em imagem e o envio dessa imagem
/// como entrada estruturada para uma sessão do Foundation Models.
///
/// A identificação considera elementos visuais como logomarcas,
/// símbolos, tipografia e nomes de instituições financeiras.
///
/// O serviço também verifica a disponibilidade do modelo antes de iniciar
/// o processamento e utiliza gerenciamento de acesso baseado em escopo
/// de segurança para acessar arquivos selecionados pelo usuário.
@MainActor
struct IdentificadorBancoService {

    /// Modelo de linguagem disponibilizado pelo Foundation Models.
    ///
    /// A propriedade utiliza a configuração padrão de
    /// `SystemLanguageModel` para acessar o modelo disponível no dispositivo.
    private let modelo = SystemLanguageModel.default

    /// Informa se o modelo de linguagem está disponível para utilização.
    ///
    /// A propriedade consulta a disponibilidade do modelo por meio
    /// de `modelo.availability`.
    ///
    /// - Returns: `true` quando o modelo está disponível;
    ///   caso contrário, retorna `false`.
    var disponivel: Bool {

        if case .available = modelo.availability {
            return true
        }

        return false
    }

    /// Identifica visualmente a instituição financeira emissora de uma fatura PDF.
    ///
    /// O método executa as seguintes etapas:
    ///
    /// 1. Verifica se o Foundation Models está disponível no dispositivo.
    /// 2. Solicita acesso ao arquivo PDF por meio de
    ///    `startAccessingSecurityScopedResource()`.
    /// 3. Abre o documento utilizando `PDFDocument`.
    /// 4. Obtém a primeira página do documento.
    /// 5. Converte a página em uma imagem com largura de 1600 pontos,
    ///    preservando sua proporção original.
    /// 6. Cria uma sessão do `LanguageModelSession` com instruções
    ///    específicas para reconhecimento visual de instituições financeiras.
    /// 7. Envia a imagem como anexo para análise do modelo.
    /// 8. Retorna o nome da instituição identificado, removendo
    ///    espaços em branco e quebras de linha excedentes.
    ///
    /// A análise prioriza a identificação de logomarcas e símbolos visuais,
    /// utilizando o nome escrito na imagem como confirmação.
    ///
    /// - Parameter pdfURL: URL do arquivo PDF que contém a fatura
    ///   a ser analisada.
    ///
    /// - Returns: Nome da instituição financeira identificada visualmente,
    ///   representado por uma `String`.
    ///
    /// - Throws:
    ///   - `ErroIdentificacaoBanco.modeloIndisponivel` quando o modelo
    ///     não está disponível no dispositivo.
    ///   - `ErroIdentificacaoBanco.pdfInvalido` quando não é possível
    ///     abrir o documento PDF.
    ///   - `ErroIdentificacaoBanco.pdfSemPaginas` quando o documento
    ///     não possui uma primeira página disponível.
    ///   - `ErroIdentificacaoBanco.imagemIndisponivel` quando não é possível
    ///     obter as dimensões ou converter a página em imagem.
    ///   - Outros erros que possam ser lançados durante a resposta
    ///     do Foundation Models.
    ///
    /// - Important: A análise utiliza exclusivamente a primeira página
    ///   do documento PDF. A identificação depende da capacidade do modelo
    ///   de reconhecer os elementos visuais presentes na imagem.
    func identificarBanco(
        no pdfURL: URL
    ) async throws -> String {

        guard disponivel else {
            throw ErroIdentificacaoBanco.modeloIndisponivel
        }

        // Acessa o arquivo selecionado pelo usuário.

        let acessoConcedido =
            pdfURL.startAccessingSecurityScopedResource()

        defer {
            if acessoConcedido {
                pdfURL.stopAccessingSecurityScopedResource()
            }
        }

        // Abre o documento.

        guard let documento = PDFDocument(url: pdfURL) else {
            throw ErroIdentificacaoBanco.pdfInvalido
        }

        guard let primeiraPagina = documento.page(at: 0) else {
            throw ErroIdentificacaoBanco.pdfSemPaginas
        }

        // Converte a primeira página em imagem.

        let dimensoes = primeiraPagina.bounds(for: .mediaBox)

        guard dimensoes.width > 0,
              dimensoes.height > 0 else {
            throw ErroIdentificacaoBanco.imagemIndisponivel
        }

        let larguraImagem: CGFloat = 1600

        let proporcao = dimensoes.height / dimensoes.width

        let tamanhoImagem = CGSize(
            width: larguraImagem,
            height: larguraImagem * proporcao
        )

        let imagem = primeiraPagina.thumbnail(
            of: tamanhoImagem,
            for: .mediaBox
        )

        guard let imagemCG = imagem.cgImage else {
            throw ErroIdentificacaoBanco.imagemIndisponivel
        }

        // Análise de imagem com Apple Intelligence.

        let instrucoes = """
        Você é um especialista em reconhecimento visual
        de instituições financeiras.

        Sua tarefa é identificar a instituição emissora
        de uma fatura de cartão de crédito brasileira.

        PRIORIDADE DA ANÁLISE:

        1. Identifique visualmente a logomarca da instituição.
        2. Observe símbolos, desenhos, cores e tipografia.
        3. Utilize o nome escrito na logo como confirmação.
        4. Considere qualquer instituição financeira,
           mesmo que não seja uma instituição conhecida previamente.

        REGRAS IMPORTANTES:

        - Não utilize uma lista fechada de bancos.
        - Não confunda Visa, Mastercard ou outras bandeiras
          com a instituição emissora.
        - Não confunda logos de estabelecimentos comerciais
          com a logo do banco.
        - Não considere cores isoladamente como prova suficiente.
        - Não invente o nome da instituição.
        - Caso não consiga identificar a logo, retorne
          "Não identificado".
        """

        let sessao = LanguageModelSession(
            model: modelo,
            instructions: instrucoes
        )

        let resposta = try await sessao.respond(
            generating: AnaliseVisualBanco.self
        ) {
            """
            Analise visualmente a primeira página desta
            fatura de cartão de crédito.

            Identifique a instituição financeira emissora
            do documento e retorne apenas o nome dela.
            """

            Attachment(imagemCG)
        }

        return resposta.content.nomeInstituicao
            .trimmingCharacters(in: .whitespacesAndNewlines)
    }
}
