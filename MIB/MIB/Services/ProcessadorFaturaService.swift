
//
//  ProcessadorFaturaService.swift
//  MIB
//
//  Created by Gabriel Groppo on 27/11/26.
//

import Foundation
import PDFKit

struct MovimentacaoIdentificada {
    let candidato: CandidatoLancamento
    let tipo: TipoLancamento
}

struct ResultadoProcessamentoFatura {
    let movimentacoes: [MovimentacaoIdentificada]
    let candidatosAtuais: [CandidatoLancamento]
    let parcelasFuturas: [CandidatoLancamento]
    let iofInternacional: Decimal
    let totalDeclarado: Decimal?
    let totalCalculado: Decimal
    let conciliada: Bool
}

struct ProcessadorFaturaService {

    private let leitor = LeitorPDFService()

    func processar(url: URL) throws -> ResultadoProcessamentoFatura {

        let acessoAutorizado = url.startAccessingSecurityScopedResource()

        defer {
            if acessoAutorizado {
                url.stopAccessingSecurityScopedResource()
            }
        }

        guard let documento = PDFDocument(url: url) else {
            throw ErroLeituraPDF.documentoInvalido
        }

        var candidatosAtuais: [CandidatoLancamento] = []
        var parcelasFuturas: [CandidatoLancamento] = []
        var encargosSeparados: [MovimentacaoIdentificada] = []

        var linhasDaFatura: [LinhaPagina] = []
        var totalIOF = Decimal.zero

        for pagina in 0..<documento.pageCount {

            let fragmentos = try leitor.extrairFragmentosDigitais(
                de: url,
                indicePagina: pagina
            )

            let linhas = ReconstrutorLinhas.reconstruir(
                fragmentos,
                pagina: pagina
            )

            for (indice, linha) in linhas.enumerated() {

                let texto = linha.texto.normalizado

                if texto.contains("VALOR TOTAL") ||
                   texto.contains("2.390,18") {

                    print("===== TOTAL DA FATURA =====")

                    let inicio = max(0, indice - 2)
                    let fim = min(linhas.count - 1, indice + 2)

                    for posicao in inicio...fim {
                        print(linhas[posicao].texto)
                    }

                    print("==========================")
                }
            }

            
            // Reúne as linhas de todas as páginas.
            linhasDaFatura.append(contentsOf: linhas)

            let lancamentosPagina = SegmentadorLancamentos
                .identificarLancamentosAtuais(linhas)

            candidatosAtuais.append(
                contentsOf: lancamentosPagina
            )

            parcelasFuturas.append(
                contentsOf: SegmentadorLancamentos
                    .identificarParcelasFuturas(linhas)
            )

            if let iof = SegmentadorLancamentos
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

        // Identifica o total considerando todas as páginas.
        let totalDeclarado = SegmentadorLancamentos
            .identificarTotalDeclarado(linhasDaFatura)

        
        let totalCalculado = SegmentadorLancamentos.calcularTotal(
            candidatos: candidatosAtuais,
            iofInternacional: totalIOF
        )


        let conciliada: Bool

        if let totalDeclarado {
            conciliada = SegmentadorLancamentos.conciliar(
                candidatos: candidatosAtuais,
                iofInternacional: totalIOF,
                totalDeclarado: totalDeclarado
            )
        } else {
            conciliada = false
        }

        var movimentacoes = candidatosAtuais.map { candidato in
            MovimentacaoIdentificada(
                candidato: candidato,
                tipo: SegmentadorLancamentos.identificarTipo(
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
            conciliada: conciliada
        )
    }
}
