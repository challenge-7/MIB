
//
//  InterpretadorFaturaService.swift
//  MIB
//
//  Created by Gabriel Groppo on 25/11/26.
//

import Foundation
import FoundationModels

@Generable
struct CategoriaUnicaIA {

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

enum ErroInterpretacao: LocalizedError {
    case modeloIndisponivel
    case respostaInvalida

    var errorDescription: String? {
        switch self {
        case .modeloIndisponivel:
            return "A Apple Intelligence não está disponível neste dispositivo."

        case .respostaInvalida:
            return "A Apple Intelligence retornou categorias inconsistentes."
        }
    }
}

@MainActor
struct InterpretadorFaturaService {

    private let modelo = SystemLanguageModel.default

    var disponivel: Bool {
        if case .available = modelo.availability {
            return true
        }

        return false
    }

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
