//
//  PreparadorFaturasService.swift
//  MIB
//
//  Created by Gabriel Groppo on 03/12/26.
//

import Foundation

/// Representa uma fatura preparada para análise,
/// acompanhada do resultado de seu processamento.
struct FaturaPreparada {

    var fatura: FaturaImportada
    let processamento: ResultadoProcessamentoFatura
}

/// Responsável por preparar PDFs para o fluxo de importação.
///
/// Realiza a leitura dos dados, a extração do texto
/// e o processamento inicial dos lançamentos.
struct PreparadorFaturasService {

    private let leitorPDF = LeitorPDFService()
    private let processador = ProcessadorFaturaService()

    /// Prepara um PDF selecionado pelo usuário.
    ///
    /// - Parameter url: URL do arquivo PDF.
    /// - Returns: Fatura importada e resultado do processamento.
    /// - Throws: Erros de leitura, extração ou processamento.
    func preparar(url: URL) throws -> FaturaPreparada {

        let dadosPDF = try ArmazenamentoPDFService
            .lerDadosPDF(de: url)

        return try preparar(
            dadosPDF: dadosPDF,
            nomeArquivo: url.lastPathComponent
        )
    }

    /// Prepara uma fatura já armazenada no SwiftData.
    ///
    /// Preserva seu identificador e banco reconhecido.
    ///
    /// - Parameter faturaPDF: Fatura salva anteriormente.
    /// - Returns: Fatura preparada para nova análise.
    /// - Throws: Erros de extração ou processamento.
    func preparar(faturaPDF: FaturaPDF) throws -> FaturaPreparada {

        var resultado = try preparar(
            dadosPDF: faturaPDF.dadosPDF,
            nomeArquivo: faturaPDF.nomeArquivo,
            idFaturaSalva: faturaPDF.id
        )

        resultado.fatura.banco = faturaPDF.banco

        return resultado
    }

    /// Executa a preparação compartilhada entre
    /// a importação e a edição de relatórios.
    private func preparar(
        dadosPDF: Data,
        nomeArquivo: String,
        idFaturaSalva: UUID? = nil
    ) throws -> FaturaPreparada {

        let texto = try leitorPDF.extrairTexto(
            de: dadosPDF
        )

        let processamento = try processador.processar(
            dadosPDF: dadosPDF
        )

        let fatura = FaturaImportada(
            nomeArquivo: nomeArquivo,
            textoExtraido: texto,
            dadosPDF: dadosPDF,
            idFaturaSalva: idFaturaSalva
        )

        return FaturaPreparada(
            fatura: fatura,
            processamento: processamento
        )
    }
}
