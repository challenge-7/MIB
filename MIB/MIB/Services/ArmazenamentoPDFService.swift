//
//  ArmazenamentoPDFService.swift
//  MIB
//
//  Created by Gabriel Groppo on 30/11/26.
//
import Foundation

    /// Serviço responsável pela leitura local dos dados de arquivos PDF.
    ///
    /// O `ArmazenamentoPDFService` permite carregar o conteúdo de um arquivo
    /// a partir de sua URL, utilizando `Data` para representar os dados lidos.
    ///
    /// Quando o arquivo está protegido por acesso baseado em escopo de segurança,
    /// o serviço solicita temporariamente a permissão de acesso ao recurso
    /// e encerra esse acesso após a leitura.
enum ArmazenamentoPDFService {

    /// Lê os dados de um arquivo PDF localizado na URL informada.
    ///
    /// O método solicita acesso ao recurso utilizando
    /// `startAccessingSecurityScopedResource()`. Caso o acesso seja liberado,
    /// ele é encerrado automaticamente após a execução, por meio de `defer`.
    ///
    /// A leitura é realizada localmente, utilizando `Data(contentsOf:)`.
    ///
    /// - Parameter urlOriginal: URL do arquivo PDF que será lido.
    ///
    /// - Returns: Os dados binários do arquivo, representados por `Data`.
    ///
    /// - Throws: Um erro caso não seja possível ler o conteúdo do arquivo.
    ///
    /// - Important: Este método não valida se o conteúdo recebido é realmente
    ///   um PDF. Ele apenas lê os dados do arquivo informado.
    static func lerDadosPDF(de urlOriginal: URL) throws -> Data {

        let acessoLiberado = urlOriginal
            .startAccessingSecurityScopedResource()

        defer {
            if acessoLiberado {
                urlOriginal.stopAccessingSecurityScopedResource()
            }
        }

        return try Data(contentsOf: urlOriginal)
    }
}
