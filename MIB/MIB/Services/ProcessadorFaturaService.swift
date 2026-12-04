
//
//  ProcessadorFaturaService.swift
//  MIB
//
//  Created by Gabriel Groppo on 27/11/26.
//

import Foundation
import PDFKit

/// Representa uma movimentação financeira identificada durante o processamento da fatura.
///
/// A estrutura reúne os dados originais de um lançamento financeiro
/// e sua respectiva classificação, permitindo identificar a natureza
/// de cada movimentação presente no documento.
///
/// - Properties:
///   - candidato: Dados do lançamento financeiro, incluindo página,
///     data, descrição e valor.
///   - tipo: Classificação da movimentação, representada por `TipoLancamento`.
struct MovimentacaoIdentificada {

    /// Lançamento financeiro extraído do documento PDF.
    let candidato: CandidatoLancamento

    /// Tipo de movimentação financeira identificado.
    ///
    /// Pode representar uma compra, estorno, pagamento ou encargo.
    let tipo: TipoLancamento
}

/// Reúne os resultados obtidos durante o processamento de uma fatura.
///
/// A estrutura armazena as movimentações identificadas, os lançamentos
/// atuais, as parcelas futuras, os valores utilizados na conciliação
/// financeira e o período de referência identificado no documento.
///
/// É utilizada como modelo de retorno do `ProcessadorFaturaService`,
/// disponibilizando os resultados organizados para as próximas etapas
/// do aplicativo.
///
/// - Properties:
///   - movimentacoes: Movimentações financeiras identificadas e classificadas.
///   - candidatosAtuais: Lançamentos pertencentes à fatura atual.
///   - parcelasFuturas: Parcelas identificadas que são mantidas separadamente.
///   - iofInternacional: Valor acumulado do IOF internacional identificado.
///   - totalDeclarado: Total informado na fatura, quando identificado.
///   - totalCalculado: Total obtido pelo cálculo dos lançamentos atuais e do IOF.
///   - conciliada: Indica se o total calculado corresponde ao total declarado.
///   - periodoIdentificado: Mês e ano de referência identificados na fatura, quando disponíveis.
struct ResultadoProcessamentoFatura {

    /// Lista de movimentações financeiras identificadas e classificadas.
    ///
    /// Reúne os lançamentos atuais classificados pelo
    /// `ClassificadorMovimentacoes` e os encargos identificados separadamente,
    /// incluindo o IOF internacional quando aplicável.
    let movimentacoes: [MovimentacaoIdentificada]

    /// Lista de lançamentos financeiros pertencentes à fatura atual.
    ///
    /// Esses candidatos são utilizados no cálculo do total financeiro
    /// e na identificação dos tipos de movimentação.
    let candidatosAtuais: [CandidatoLancamento]

    /// Lista de parcelas futuras identificadas durante o processamento.
    ///
    /// Os lançamentos são armazenados separadamente dos candidatos atuais
    /// e não participam do cálculo da fatura atual realizado neste serviço.
    let parcelasFuturas: [CandidatoLancamento]

    /// Valor acumulado do IOF internacional identificado no documento.
    ///
    /// Considera os valores encontrados que não foram identificados
    /// como lançamentos de IOF entre os candidatos atuais da respectiva página.
    let iofInternacional: Decimal

    /// Valor total declarado na fatura.
    ///
    /// Representa o valor identificado pelo `IdentificadorTotais`.
    /// É opcional porque o serviço pode não encontrar um valor
    /// correspondente nos padrões utilizados para identificação.
    let totalDeclarado: Decimal?

    /// Valor total calculado a partir dos lançamentos da fatura atual.
    ///
    /// O cálculo considera o IOF internacional e os candidatos atuais,
    /// seguindo as regras estabelecidas pelo `ConciliadorFatura`.
    let totalCalculado: Decimal

    /// Indica se o total calculado corresponde ao total declarado.
    ///
    /// Retorna `true` quando a conciliação financeira é válida.
    /// Retorna `false` quando os valores são diferentes
    /// ou quando o total declarado não foi identificado.
    let conciliada: Bool

    /// Período de referência identificado no documento PDF.
    ///
    /// Contém o mês e o ano identificados pelo `IdentificadorPeriodoFatura`.
    ///
    /// É opcional porque algumas faturas podem não apresentar
    /// explicitamente seu período de referência ou utilizar
    /// formatos ainda não reconhecidos pelo identificador.
    ///
    /// Quando o período não é encontrado, retorna `nil`.
    /// A definição de um período provisório é responsabilidade
    /// das etapas posteriores do aplicativo.
    let periodoIdentificado: PeriodoFatura?
}

/// Serviço responsável por coordenar o processamento de uma fatura PDF.
///
/// O `ProcessadorFaturaService` integra diferentes componentes do MIB
/// para extrair, organizar, identificar e calcular as movimentações
/// financeiras presentes em um documento.
///
/// O processamento utiliza o `PDFKit` para abrir o documento
/// e o `LeitorPDFService` para extrair os fragmentos textuais
/// de cada página.
///
/// Em seguida, utiliza serviços especializados para reconstruir linhas,
/// identificar lançamentos atuais, reconhecer parcelas futuras,
/// localizar o IOF internacional, identificar o período de referência,
/// identificar o total declarado e realizar a conciliação financeira.
///
/// Ao final, classifica as movimentações identificadas e retorna
/// um objeto `ResultadoProcessamentoFatura` com os dados organizados.
struct ProcessadorFaturaService {

    /// Serviço responsável pela extração dos fragmentos digitais do PDF.
    ///
    /// É utilizado durante o processamento de cada página
    /// para recuperar os textos e suas respectivas posições geométricas.
    private let leitor = LeitorPDFService()

    /// Processa os dados de uma fatura PDF e identifica suas movimentações financeiras.
    ///
    /// O método recebe os dados binários do documento e executa
    /// as etapas necessárias para extrair e organizar as informações financeiras.
    ///
    /// O processamento segue esta sequência:
    ///
    /// 1. Abre o documento utilizando `PDFDocument(data:)`.
    /// 2. Percorre todas as páginas disponíveis no documento.
    /// 3. Extrai os fragmentos digitais de cada página por meio
    ///    do `LeitorPDFService`.
    /// 4. Reconstrói as linhas utilizando o `ReconstrutorLinhas`.
    /// 5. Reúne as linhas extraídas de todas as páginas.
    /// 6. Identifica os lançamentos atuais utilizando o
    ///    `SegmentadorLancamentos`.
    /// 7. Identifica e armazena separadamente as parcelas futuras.
    /// 8. Identifica o IOF internacional e verifica se ele já está
    ///    presente entre os lançamentos atuais da página.
    /// 9. Identifica o mês e o ano de referência da fatura
    ///    utilizando o `IdentificadorPeriodoFatura`.
    /// 10. Identifica o total declarado considerando as linhas
    ///     reunidas de todas as páginas.
    /// 11. Calcula o total financeiro utilizando o `ConciliadorFatura`.
    /// 12. Verifica se o total calculado corresponde ao total declarado.
    /// 13. Classifica os lançamentos atuais utilizando
    ///     o `ClassificadorMovimentacoes`.
    /// 14. Adiciona os encargos identificados separadamente
    ///     e organiza o resultado final.
    ///
    /// - Parameter dadosPDF: Dados binários do documento PDF que será processado.
    ///
    /// - Returns: Um objeto `ResultadoProcessamentoFatura` contendo
    ///   as movimentações identificadas, parcelas futuras, valores financeiros,
    ///   resultado da conciliação e período de referência, quando identificado.
    ///
    /// - Throws:
    ///   - `ErroLeituraPDF.documentoInvalido` quando não é possível
    ///     abrir o documento PDF.
    ///   - Erros propagados pela extração dos fragmentos digitais
    ///     durante o processamento das páginas.
    ///
    /// - Important: O cálculo financeiro considera os candidatos atuais
    ///   e o IOF internacional identificado. As parcelas futuras
    ///   são armazenadas separadamente.
    ///
    /// - Note: Quando o total declarado não é identificado,
    ///   a propriedade `conciliada` recebe `false`.
    ///
    /// - Note: Quando o período de referência não é identificado,
    ///   a propriedade `periodoIdentificado` recebe `nil`.
    ///   Este serviço não define automaticamente um período provisório.
    ///
    /// - Note: A extração utilizada neste método trabalha com fragmentos
    ///   digitais do PDF, sem executar diretamente um processo de OCR.
    func processar(dadosPDF: Data) throws -> ResultadoProcessamentoFatura {

        guard let documento = PDFDocument(data: dadosPDF) else {
            throw ErroLeituraPDF.documentoInvalido
        }

        var candidatosAtuais: [CandidatoLancamento] = []
        var parcelasFuturas: [CandidatoLancamento] = []
        var encargosSeparados: [MovimentacaoIdentificada] = []
        var linhasDaFatura: [LinhaPagina] = []

        var totalIOF = Decimal.zero

        for pagina in 0..<documento.pageCount {

            let fragmentos = try leitor.extrairFragmentosDigitais(
                de: dadosPDF,
                indicePagina: pagina
            )

            let linhas = ReconstrutorLinhas.reconstruir(
                fragmentos,
                pagina: pagina
            )

            // Reúne as linhas de todas as páginas

            linhasDaFatura.append(contentsOf: linhas)

            // Identifica os lançamentos atuais

            let lancamentosPagina = SegmentadorLancamentos
                .identificarLancamentosAtuais(linhas)

            candidatosAtuais.append(
                contentsOf: lancamentosPagina
            )

            // Identifica parcelas futuras

            parcelasFuturas.append(
                contentsOf: SegmentadorLancamentos
                    .identificarParcelasFuturas(linhas)
            )

            // Identifica IOF internacional separado

            if let iof = IdentificadorTotais
                .identificarIOFInternacional(linhas) {

                let iofJaIdentificado = lancamentosPagina.contains { candidato in

                    candidato.valor == iof &&
                    candidato.descricao.localizedCaseInsensitiveContains("IOF")
                }

                if !iofJaIdentificado {

                    totalIOF += iof

                    let candidatoIOF = CandidatoLancamento(
                        pagina: pagina,
                        data: "",
                        descricao: "IOF internacional",
                        valor: iof
                    )

                    encargosSeparados.append(
                        MovimentacaoIdentificada(
                            candidato: candidatoIOF,
                            tipo: .encargo
                        )
                    )
                }
            }
        }

        // Identifica o período de referência considerando todas as páginas

        let periodoIdentificado = IdentificadorPeriodoFatura.identificar(
            linhasDaFatura
        )
        if let periodo = periodoIdentificado {
            print("===== PERÍODO IDENTIFICADO =====")
            print("Mês: \(periodo.mes)")
            print("Ano: \(periodo.ano)")
        } else {
            print("===== PERÍODO NÃO IDENTIFICADO =====")
            print("Nenhuma referência de mês e ano encontrada na fatura.")
        }

        // Identifica o total considerando todas as páginas

        let totalDeclarado = IdentificadorTotais
            .identificarTotalDeclarado(linhasDaFatura)

        // Calcula o total dos lançamentos

        let totalCalculado = ConciliadorFatura.calcularTotal(
            candidatos: candidatosAtuais,
            iofInternacional: totalIOF
        )

        // Verifica a conciliação financeira

        let conciliada: Bool

        if let totalDeclarado {

            conciliada = ConciliadorFatura.conciliar(
                candidatos: candidatosAtuais,
                iofInternacional: totalIOF,
                totalDeclarado: totalDeclarado
            )

        } else {
            conciliada = false
        }

        // Classifica as movimentações

        var movimentacoes = candidatosAtuais.map { candidato in

            MovimentacaoIdentificada(
                candidato: candidato,
                tipo: ClassificadorMovimentacoes.identificarTipo(
                    do: candidato
                )
            )
        }

        movimentacoes.append(contentsOf: encargosSeparados)

        return ResultadoProcessamentoFatura(
            movimentacoes: movimentacoes,
            candidatosAtuais: candidatosAtuais,
            parcelasFuturas: parcelasFuturas,
            iofInternacional: totalIOF,
            totalDeclarado: totalDeclarado,
            totalCalculado: totalCalculado,
            conciliada: conciliada,
            periodoIdentificado: periodoIdentificado
        )
    }
}
