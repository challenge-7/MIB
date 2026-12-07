
//
//  InterpretadorFaturaService.swift
//  MIB
//
//  Created by Gabriel Groppo on 25/11/26.
//

import Foundation
import FoundationModels

/// Modelo estruturado que representa a categoria identificada para uma despesa.
///
/// A estrutura utiliza `@Generable` para permitir que o Foundation Models
/// gere uma resposta estruturada contendo a categoria de uma movimentação.
///
/// O `@Guide(.anyOf)` restringe as respostas às categorias previamente
/// definidas, evitando a geração de categorias fora da classificação
/// estabelecida pelo aplicativo.
@Generable
struct CategoriaUnicaIA {

    /// Categoria financeira atribuída à despesa analisada.
    ///
    /// O valor deve corresponder a uma das seguintes categorias:
    ///
    /// - Alimentação
    /// - Transporte
    /// - Moradia
    /// - Saúde
    /// - Lazer
    /// - Assinaturas
    /// - Compras
    /// - Outros
    ///
    /// A restrição é definida pelo `@Guide(.anyOf)`,
    /// utilizado na geração estruturada do Foundation Models.
    @Guide(.anyOf([
        "Alimentação",
        "Transporte",
        "Moradia",
        "Saúde",
        "Lazer",
        "Assinaturas",
        "Compras",
        "Outros"
    ]))
    var categoria: String
}

/// Erros que podem ocorrer durante a interpretação das movimentações financeiras.
///
/// O `ErroInterpretacao` implementa `LocalizedError` para fornecer
/// mensagens descritivas sobre problemas encontrados durante
/// a disponibilidade do modelo ou a interpretação das categorias.
enum ErroInterpretacao: LocalizedError {

    /// Indica que o Apple Intelligence não está disponível no dispositivo.
    case modeloIndisponivel

    /// Indica uma situação de resposta inválida ou inconsistente.
    case respostaInvalida

    /// Retorna a descrição textual correspondente ao erro ocorrido.
    ///
    /// As mensagens são apresentadas conforme o caso identificado,
    /// permitindo informar ao usuário a causa da falha.
    ///
    /// - Returns: Uma mensagem localizada em português descrevendo o erro.
    var errorDescription: String? {

        switch self {

        case .modeloIndisponivel:
            return "A Apple Intelligence não está disponível neste dispositivo."

        case .respostaInvalida:
            return "A Apple Intelligence retornou categorias inconsistentes."
        }
    }
}

/// Serviço responsável pela interpretação e categorização das despesas de uma fatura.
///
/// O `InterpretadorFaturaService` utiliza o framework `FoundationModels`
/// para classificar estabelecimentos comerciais em categorias financeiras.
///
/// A classificação considera a descrição de cada lançamento e utiliza
/// instruções específicas para identificar a atividade comercial
/// do estabelecimento.
///
/// As categorias disponíveis são Alimentação, Transporte, Moradia,
/// Saúde, Lazer, Assinaturas, Compras e Outros.
///
/// O serviço também implementa um mecanismo de cache para evitar
/// classificações repetidas de descrições equivalentes, além de tratar
/// bloqueios de segurança retornados pelo modelo.
@MainActor
struct InterpretadorFaturaService {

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

    /// Classifica uma lista de lançamentos financeiros em categorias de despesas.
    ///
    /// O método utiliza o Foundation Models para analisar as descrições
    /// dos estabelecimentos e identificar suas respectivas categorias.
    ///
    /// O processamento segue estas etapas:
    ///
    /// 1. Verifica se o modelo de linguagem está disponível.
    /// 2. Verifica se existem lançamentos para categorizar.
    /// 3. Normaliza as descrições dos estabelecimentos para criar chaves
    ///    de identificação utilizadas pelo cache.
    /// 4. Reutiliza categorias já identificadas para descrições equivalentes.
    /// 5. Cria uma sessão do `LanguageModelSession` para cada descrição
    ///    ainda não classificada.
    /// 6. Envia a descrição do estabelecimento e as instruções de classificação
    ///    para o modelo.
    /// 7. Obtém a categoria gerada por meio da estrutura `CategoriaUnicaIA`.
    /// 8. Armazena o resultado no cache e adiciona a categoria à lista final.
    ///
    /// Caso ocorra um bloqueio de segurança (`guardrailViolation`),
    /// o lançamento recebe a categoria `Outros`.
    ///
    /// Outros erros durante a geração são propagados para quem chamou o método.
    ///
    /// - Parameter candidatos: Lista de lançamentos financeiros que serão
    ///   analisados e categorizados.
    ///
    /// - Returns: Uma lista de strings contendo as categorias identificadas,
    ///   mantendo a mesma ordem dos lançamentos recebidos.
    ///
    /// - Throws:
    ///   - `ErroInterpretacao.modeloIndisponivel` quando o modelo
    ///     não está disponível no dispositivo.
    ///   - Outros erros que possam ocorrer durante a geração da resposta
    ///     pelo Foundation Models.
    ///
    /// - Important: A classificação considera exclusivamente a descrição
    ///   do estabelecimento. O método não utiliza o valor financeiro
    ///   da movimentação para determinar sua categoria.
    ///
    /// - Note: Descrições normalizadas equivalentes compartilham o mesmo
    ///   resultado durante a execução do método, evitando classificações
    ///   repetidas para estabelecimentos com descrições equivalentes.
    func categorizar(
        _ candidatos: [CandidatoLancamento]
    ) async throws -> [String] {

        guard disponivel else {
            throw ErroInterpretacao.modeloIndisponivel
        }

        guard !candidatos.isEmpty else {
            return []
        }

        let instrucoes = """
        Você categoriza despesas de cartão de crédito no Brasil.

        Classifique cada estabelecimento em uma das categorias:

        Alimentação, Transporte, Moradia, Saúde,
        Lazer, Assinaturas, Compras ou Outros.

        CRITÉRIOS:

        Alimentação:

        Restaurantes, lanchonetes, supermercados, padarias,
        cafeterias, sorveterias e delivery de comida.

        Transporte:

        Ônibus, metrô, aplicativos de transporte, táxis,
        combustíveis, pedágios e estacionamentos.

        Moradia:

        Aluguel, condomínio e despesas residenciais.

        Saúde:

        Farmácias, hospitais, clínicas e serviços médicos.

        Lazer:

        Jogos digitais, cinema, shows e entretenimento avulso.

        Assinaturas:

        Streaming, mensalidades de academia e serviços
        claramente contratados de forma recorrente.

        Compras:

        Roupas, eletrônicos, acessórios e produtos físicos.

        Outros:

        Nomes pessoais, descrições desconhecidas ou
        estabelecimentos sem atividade comercial identificável.
        
        REGRA PARA DESCRIÇÕES COM NOMES DE PESSOAS:

        Quando a descrição de uma transação aparentar ser apenas
        o nome de uma pessoa física, sem indicação clara de um
        estabelecimento comercial, produto ou serviço, classifique
        a transação na categoria "Outros".

        Não tente deduzir a finalidade da transação com base
        no nome da pessoa.

        Exemplos:
        - "MARIANA FRACA" → Outros
        - "JOAO SILVA" → Outros
        - "MARIA OLIVEIRA" → Outros

        IMPORTANTE:
        Não aplique essa regra automaticamente a estabelecimentos
        que possuem nomes próprios.

        Exemplos:
        - "RESTAURANTE DONA MARIA" → Alimentação
        - "LOJA JOAO E MARIA" → Compras

        Quando não houver informações suficientes para determinar
        a finalidade de uma transação, utilize "Outros" em vez
        de escolher uma categoria por suposição.


        REGRAS:

        - Analise somente o estabelecimento informado.
        - Prefixos de pagamento não definem a categoria.
        - Parcelamento não significa assinatura.
        - Jogos comprados digitalmente são Lazer.
        - Delivery de comida é Alimentação.
        - Serviços de transporte coletivo são Transporte.
        - Mensalidades de academia são Assinaturas.
        - Não invente informações sobre estabelecimentos.
        - Se não houver evidências suficientes, use Outros.

        INTERPRETAÇÃO DE DESCRIÇÕES BANCÁRIAS:

        As descrições podem conter nomes abreviados,
        códigos de lojas, informações sobre parcelas,
        cidades e países.

        Esses elementos não determinam a categoria.

        Identifique primeiro o possível nome comercial
        do estabelecimento e sua atividade.

        O nome comercial pode estar abreviado ou
        concatenado com informações de localização.

        Ignore códigos de identificação e informações
        de parcelamento ao determinar a categoria,
        sem descartar partes relevantes do nome.

        Não invente estabelecimentos desconhecidos.
        """

        var categoriasPorDescricao: [String: String] = [:]

        var categorias: [String] = []

        for candidato in candidatos {

            let chave = candidato.descricao.normalizado
                .split(whereSeparator: \.isWhitespace)
                .joined(separator: " ")

            if let categoria = categoriasPorDescricao[chave] {

                categorias.append(categoria)
                continue
            }

            let sessao = LanguageModelSession(
                model: modelo,
                instructions: instrucoes
            )

            let resposta: LanguageModelSession.Response<CategoriaUnicaIA>

            do {

                resposta = try await sessao.respond(
                    to: """

                    Classifique a despesa de cartão de crédito
                    de acordo com a atividade do estabelecimento.

                    Exemplos de referência:

                    Steam (jogos digitais) = Lazer
                    Keeta (delivery de comida) = Alimentação
                    Mobifácil (passagens de ônibus) = Transporte
                    iFood (delivery de comida) = Alimentação
                    Netflix (streaming) = Assinaturas
                    Uber (corridas) = Transporte
                    Shopee (compras de produtos) = Compras

                    Considere a natureza da transação.

                    Parcelamento não significa assinatura.

                    Não invente a atividade de nomes desconhecidos.

                    Estabelecimento a classificar:

                    \(candidato.descricao)

                    """,
                    generating: CategoriaUnicaIA.self
                )

            } catch {

                let bloqueioSeguranca: Bool

                if #available(iOS 27.0, *) {

                    if case .guardrailViolation = error as? LanguageModelError {
                        bloqueioSeguranca = true
                    } else {
                        bloqueioSeguranca = false
                    }

                } else {

                    if case .guardrailViolation =
                        error as? LanguageModelSession.GenerationError {

                        bloqueioSeguranca = true

                    } else {
                        bloqueioSeguranca = false
                    }
                }

                guard bloqueioSeguranca else {
                    throw error
                }

                categoriasPorDescricao[chave] = "Outros"

                categorias.append("Outros")
                continue
            }

            let categoria = resposta.content.categoria

            categoriasPorDescricao[chave] = categoria

            categorias.append(categoria)
        }

        return categorias
    }
}
