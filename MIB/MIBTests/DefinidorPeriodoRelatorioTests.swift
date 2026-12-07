//
//  DefinidorPeriodoRelatorioTests.swift
//  MIB
//
//  Created by Lucas on 07/12/26.
//


import Foundation
import Testing
@testable import MIB

@Suite("DefinidorPeriodoRelatorio")
@MainActor
struct DefinidorPeriodoRelatorioTests {

    // MARK: - Auxiliares

    /// Cria um resultado de processamento com período opcional.
    private func processamento(
        periodo: PeriodoFatura? = nil
    ) -> ResultadoProcessamentoFatura {
        ResultadoProcessamentoFatura(
            movimentacoes: [],
            candidatosAtuais: [],
            parcelasFuturas: [],
            iofInternacional: .zero,
            totalDeclarado: nil,
            totalCalculado: .zero,
            conciliada: true,
            periodoIdentificado: periodo
        )
    }

    /// Cria um relatório com período de referência definido.
    private func relatorio(
        mes: Int,
        ano: Int,
        provisorio: Bool = false
    ) -> Relatorio {
        let relatorio = Relatorio(
            nome: "Relatório de teste",
            lancamentos: [],
            faturasPDF: []
        )

        relatorio.mesReferencia = mes
        relatorio.anoReferencia = ano
        relatorio.periodoProvisorio = provisorio

        return relatorio
    }

    /// Verifica se a operação lança o erro de períodos divergentes.
    private func esperarPeriodosDivergentes(
        _ operacao: () throws -> PeriodoRelatorioDefinido
    ) {
        do {
            _ = try operacao()
            Issue.record("Era esperado ErroRelatorio.periodosDivergentes.")
        } catch let erro as ErroRelatorio {
            if case .periodosDivergentes = erro {
                return
            }

            Issue.record("Erro inesperado: \(erro.localizedDescription)")
        } catch {
            Issue.record("Erro inesperado: \(error.localizedDescription)")
        }
    }

    // MARK: - Período provisório

    @Test("Usa o mês e o ano atuais quando nenhum PDF possui período identificado")
    func usaPeriodoAtualQuandoNaoHaPeriodoIdentificado() throws {
        let agora = Date.now
        let componentes = Calendar.current.dateComponents(
            [.month, .year],
            from: agora
        )

        let resultado = try DefinidorPeriodoRelatorio.definir(
            processamentos: [processamento()],
            relatorioEmEdicao: nil
        )

        #expect(resultado.mes == componentes.month)
        #expect(resultado.ano == componentes.year)
        #expect(resultado.provisorio)
    }

    // MARK: - Períodos identificados

    @Test("Utiliza o período identificado no PDF")
    func utilizaPeriodoIdentificado() throws {
        let resultado = try DefinidorPeriodoRelatorio.definir(
            processamentos: [
                processamento(periodo: PeriodoFatura(mes: 5, ano: 2026))
            ],
            relatorioEmEdicao: nil
        )

        #expect(resultado.mes == 5)
        #expect(resultado.ano == 2026)
        #expect(!resultado.provisorio)
    }

    @Test("Considera definitivo o período quando todas as faturas o identificam")
    func periodoDefinitivoQuandoTodasAsFaturasIdentificam() throws {
        let periodo = PeriodoFatura(mes: 8, ano: 2026)

        let resultado = try DefinidorPeriodoRelatorio.definir(
            processamentos: [
                processamento(periodo: periodo),
                processamento(periodo: periodo)
            ],
            relatorioEmEdicao: nil
        )

        #expect(resultado.mes == 8)
        #expect(resultado.ano == 2026)
        #expect(!resultado.provisorio)
    }

    @Test("Marca o período como provisório quando nem todas as faturas o identificam")
    func periodoProvisorioQuandoIdentificacaoParcial() throws {
        let resultado = try DefinidorPeriodoRelatorio.definir(
            processamentos: [
                processamento(periodo: PeriodoFatura(mes: 3, ano: 2026)),
                processamento()
            ],
            relatorioEmEdicao: nil
        )

        #expect(resultado.mes == 3)
        #expect(resultado.ano == 2026)
        #expect(resultado.provisorio)
    }

    @Test("Aceita várias faturas com o mesmo período identificado")
    func aceitaPeriodosIdenticos() throws {
        let periodo = PeriodoFatura(mes: 11, ano: 2025)

        let resultado = try DefinidorPeriodoRelatorio.definir(
            processamentos: [
                processamento(periodo: periodo),
                processamento(periodo: periodo),
                processamento(periodo: periodo)
            ],
            relatorioEmEdicao: nil
        )

        #expect(resultado.mes == 11)
        #expect(resultado.ano == 2025)
        #expect(!resultado.provisorio)
    }

    @Test("Lança erro quando as faturas possuem períodos diferentes")
    func rejeitaPeriodosDivergentes() {
        let processamentos = [
            processamento(periodo: PeriodoFatura(mes: 4, ano: 2026)),
            processamento(periodo: PeriodoFatura(mes: 5, ano: 2026))
        ]

        esperarPeriodosDivergentes {
            try DefinidorPeriodoRelatorio.definir(
                processamentos: processamentos,
                relatorioEmEdicao: nil
            )
        }
    }

    // MARK: - Edição de relatório

    @Test("Preserva o período original durante a edição")
    func preservaPeriodoOriginalDuranteEdicao() throws {
        let periodo = PeriodoFatura(mes: 6, ano: 2026)
        let relatorioSalvo = relatorio(mes: 6, ano: 2026)

        let resultado = try DefinidorPeriodoRelatorio.definir(
            processamentos: [processamento(periodo: periodo)],
            relatorioEmEdicao: relatorioSalvo
        )

        #expect(resultado.mes == 6)
        #expect(resultado.ano == 2026)
        #expect(!resultado.provisorio)
    }

    @Test("Preserva a indicação provisória do relatório em edição")
    func preservaIndicacaoProvisoriaNaEdicao() throws {
        let periodo = PeriodoFatura(mes: 2, ano: 2026)
        let relatorioSalvo = relatorio(
            mes: 2,
            ano: 2026,
            provisorio: true
        )

        let resultado = try DefinidorPeriodoRelatorio.definir(
            processamentos: [processamento(periodo: periodo)],
            relatorioEmEdicao: relatorioSalvo
        )

        #expect(resultado.mes == 2)
        #expect(resultado.ano == 2026)
        #expect(resultado.provisorio)
    }

    @Test("Mantém o período salvo como provisório quando a nova fatura não identifica o período")
    func marcaPeriodoComoProvisorioNaEdicaoSemIdentificacao() throws {
        let relatorioSalvo = relatorio(mes: 7, ano: 2026)

        let resultado = try DefinidorPeriodoRelatorio.definir(
            processamentos: [processamento()],
            relatorioEmEdicao: relatorioSalvo
        )

        #expect(resultado.mes == 7)
        #expect(resultado.ano == 2026)
        #expect(resultado.provisorio)
    }

    @Test("Lança erro quando o período identificado diverge do relatório em edição")
    func rejeitaPeriodoDiferenteDoRelatorioEmEdicao() {
        let relatorioSalvo = relatorio(mes: 6, ano: 2026)
        let processamentos = [
            processamento(periodo: PeriodoFatura(mes: 7, ano: 2026))
        ]

        esperarPeriodosDivergentes {
            try DefinidorPeriodoRelatorio.definir(
                processamentos: processamentos,
                relatorioEmEdicao: relatorioSalvo
            )
        }
    }

    @Test("Ignora o período salvo quando ele é inválido")
    func ignoraPeriodoInvalidoDoRelatorio() throws {
        let relatorioSalvo = relatorio(mes: 13, ano: 2026)
        let periodo = PeriodoFatura(mes: 9, ano: 2026)

        let resultado = try DefinidorPeriodoRelatorio.definir(
            processamentos: [processamento(periodo: periodo)],
            relatorioEmEdicao: relatorioSalvo
        )

        #expect(resultado.mes == 9)
        #expect(resultado.ano == 2026)
        #expect(!resultado.provisorio)
    }
}
