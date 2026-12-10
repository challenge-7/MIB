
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
    /// O valor deve corresponder a uma das categorias definidas.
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

/// Erros que podem ocorrer durante a interpretação
/// das movimentações financeiras.
///
/// Implementa `LocalizedError` para apresentar mensagens
/// específicas sobre a disponibilidade da Apple Intelligence
/// e possíveis inconsistências na categorização.
enum ErroInterpretacao: LocalizedError {

    /// Apple Intelligence indisponível por motivo não especificado.
    case modeloIndisponivel

    /// Apple Intelligence desativada nas configurações.
    case inteligenciaDesativada

    /// Dispositivo incompatível com Apple Intelligence.
    case dispositivoIncompativel

    /// Modelo de linguagem ainda não preparado.
    case modeloNaoPreparado

    /// Resposta inválida ou inconsistente.
    case respostaInvalida

    /// Retorna uma mensagem específica para o usuário,
    /// de acordo com o problema identificado.
    var errorDescription: String? {

        switch self {

        case .modeloIndisponivel:
            return """
            A Apple Intelligence não está disponível no momento.

            Verifique se o recurso está ativado em Ajustes > Apple Intelligence e Siri e se há atualizações do iOS disponíveis.
            """

        case .inteligenciaDesativada:
            return """
            A Apple Intelligence está desativada.

            Acesse Ajustes > Apple Intelligence e Siri e ative o recurso para utilizar a análise automática das faturas.
            """

        case .dispositivoIncompativel:
            return """
            Este dispositivo não é compatível com a Apple Intelligence, necessária para gerar relatórios no MIB.

            Para utilizar a análise automática, é necessário um iPhone compatível com Apple Intelligence.
            """

        case .modeloNaoPreparado:
            return """
            A Apple Intelligence ainda não está pronta para utilização.

            Verifique se há atualizações do iOS disponíveis e mantenha o dispositivo conectado à internet e à energia para permitir o download dos modelos necessários.

            Depois, tente novamente.
            """

        case .respostaInvalida:
            return """
            A Apple Intelligence retornou informações inconsistentes.

            Tente gerar o relatório novamente.
            """
        }
    }
}

/// Serviço responsável pela interpretação e categorização
/// das despesas de uma fatura.
///
/// Utiliza o framework `FoundationModels` para classificar
/// estabelecimentos comerciais em categorias financeiras.
///
/// Também implementa um cache para evitar classificações
/// repetidas de descrições equivalentes e realiza
/// o tratamento de bloqueios de segurança do modelo.
@MainActor
struct InterpretadorFaturaService {

    /// Modelo de linguagem disponibilizado pelo Foundation Models.
    private let modelo = SystemLanguageModel.default

    /// Informa se o modelo de linguagem está disponível.
    ///
    /// - Returns: `true` quando o modelo está disponível.
    var disponivel: Bool {

        if case .available = modelo.availability {
            return true
        }

        return false
    }

    /// Classifica uma lista de lançamentos financeiros
    /// em categorias de despesas.
    ///
    /// O processamento:
    /// 1. Verifica a disponibilidade do modelo.
    /// 2. Normaliza as descrições dos estabelecimentos.
    /// 3. Reutiliza categorias de descrições equivalentes.
    /// 4. Envia os estabelecimentos ao Foundation Models.
    /// 5. Obtém respostas estruturadas com `CategoriaUnicaIA`.
    /// 6. Trata bloqueios de segurança utilizando "Outros".
    ///
    /// - Parameter candidatos: Lançamentos para categorizar.
    /// - Returns: Categorias na mesma ordem dos candidatos.
    /// - Throws: Erros de disponibilidade ou geração.
    ///
    /// - Important: A classificação utiliza a descrição
    ///   do estabelecimento, sem considerar o valor financeiro.
    func categorizar(
        _ candidatos: [CandidatoLancamento]
    ) async throws -> [String] {

        // MARK: - Verificação de disponibilidade
        
        guard !candidatos.isEmpty else {
            return []
        }
        
        switch modelo.availability {

        case .available:
            break

        case .unavailable(.appleIntelligenceNotEnabled):
            throw ErroInterpretacao.inteligenciaDesativada

        case .unavailable(.deviceNotEligible):
            throw ErroInterpretacao.dispositivoIncompativel

        case .unavailable(.modelNotReady):
            throw ErroInterpretacao.modeloNaoPreparado

        @unknown default:
            throw ErroInterpretacao.modeloIndisponivel
        }



        // MARK: - Instruções da Apple Intelligence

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

        // MARK: - Cache de categorias

        var categoriasPorDescricao: [String: String] = [:]
        var categorias: [String] = []

        for candidato in candidatos {

            let chave = candidato.descricao.normalizado
                .split(whereSeparator: \.isWhitespace)
                .joined(separator: " ")

            // Reutiliza uma categoria identificada anteriormente.
            if let categoria = categoriasPorDescricao[chave] {

                categorias.append(categoria)
                continue
            }

            // MARK: - Sessão do Foundation Models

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

                // MARK: - Tratamento de bloqueios de segurança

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

                // Utiliza Outros quando existe bloqueio de segurança.
                categoriasPorDescricao[chave] = "Outros"
                categorias.append("Outros")

                continue
            }

            // MARK: - Armazenamento da categoria

            let categoria = resposta.content.categoria

            categoriasPorDescricao[chave] = categoria
            categorias.append(categoria)
        }

        return categorias
    }
}
