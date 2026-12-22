//
//  RelatorioDespesasView.swift
//  MIB
//
//  Created by Mariana Fracaroli Lopes on 30/11/26.
//

import SwiftUI
import SwiftData

struct RelatorioDespesasView: View {

    @Environment(\.modelContext) private var contexto

    @ObservedObject var viewModel: ImportacaoViewModel
    @ObservedObject var relatorioViewModel: RelatorioViewModel
    
    var relatorioSalvo: Relatorio? = nil
    var onEditar: () -> Void = {}
    var onExcluir: () -> Void = {}
    
    var onSalvar: () -> Void = {}

    @State private var erroSalvamento: String?
    @State private var mostrarConfirmacaoExclusao = false
    @State private var categoriaSelecionada: String?
    
    private var dadoSelecionado: DadoGraficoCategoria?{
        relatorioViewModel.distribuicaoPorCategoria.first{
            $0.categoria == categoriaSelecionada
        }
    }
    
    private var categoriasVisiveis: [String] {
        let categorias = relatorioViewModel.comprasPorCategoria.keys.sorted()
        
        guard let categoriaSelecionada else{
            return categorias
        }
        return categorias.filter { $0 == categoriaSelecionada }
    }
    
    private var periodoFormatado: String {

        let mes = relatorioSalvo?.mesReferencia
            ?? viewModel.relatorioTemporario?.mesReferencia

        let ano = relatorioSalvo?.anoReferencia
            ?? viewModel.relatorioTemporario?.anoReferencia

        guard let mes, let ano,
              (1...12).contains(mes),
              ano > 0 else {
            return "PERÍODO NÃO IDENTIFICADO"
        }

        let formatador = DateFormatter()
        formatador.locale = Locale(identifier: "pt_BR")

        let nomeMes = formatador.monthSymbols[mes - 1]

        return "\(nomeMes.uppercased()) \(ano)"
    }
    private var periodoProvisorio: Bool {
        relatorioSalvo?.periodoProvisorio
            ?? viewModel.relatorioTemporario?.periodoProvisorio
            ?? false
    }

    var body: some View {

        ZStack {

            Color.fundo
                .ignoresSafeArea()

            VStack(spacing: 0) {
                
                ScrollView(showsIndicators: false) {
                    
                    VStack(alignment: .leading, spacing: 0) {
                        
                        
                        // MARK: - Cabeçalho

                        CabecalhoRelatorioDespesas(
                            periodo: periodoFormatado,
                            periodoProvisorio: periodoProvisorio,
                            mostrarMenu: relatorioSalvo != nil,
                            onEditar: onEditar,
                            onExcluir: {
                                mostrarConfirmacaoExclusao = true
                            }
                        )

                        
                        
                        // MARK: - Valor total
                        
                        CardValorTotalFatura(
                            valorTotal: formatarValor(
                                relatorioViewModel.totalFaturaCentavos
                            ),
                            quantidadeLancamentos: relatorioViewModel.lancamentos.count
                        )
                        .padding(.bottom, 24)
                        
                        if !relatorioViewModel.distribuicaoPorCategoria.isEmpty{
                            GraficoCategorias(
                                dados: relatorioViewModel.distribuicaoPorCategoria,
                                categoriaSelecionada: dadoSelecionado
                            )
                            .frame(height: 280)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 16)
                            .padding(.bottom, 16)
                        }
                        
                        // MARK: - Despesas por categoria
                        
                        Text("Despesas por categoria")
                            .font(.codecExtraBold(size: 20))
                            .foregroundStyle(Color("titulosSubTitulos"))
                            .padding(.bottom, 24)
                        
                        VStack(spacing: 20) {
                            
                            ForEach(categoriasVisiveis, id: \.self) { categoria in
                                
                                let despesas =
                                relatorioViewModel.comprasPorCategoria[categoria] ?? []
                                
                                let totalCategoria = despesas.reduce(0) { total, lancamento in

                                    if lancamento.tipo == "estorno" {
                                        return total - abs(lancamento.valorCentavos)
                                    }

                                    return total + lancamento.valorCentavos
                                }
                                
                                let dadoCategoria = relatorioViewModel.distribuicaoPorCategoria.first {
                                    $0.categoria == categoria
                                }
                                
                                CardCategoriaRelatorio(
                                    categoria: categoria,
                                    valorTotal: formatarValor(totalCategoria),
                                    nomeIcone: IconeCategoria.nome(para: categoria),
                                    despesas: despesas.map { lancamento in
                                        .init(
                                            valor: formatarValor(lancamento.valorCentavos),
                                            banco: nomeBanco(para: lancamento.nomeArquivoOrigem),
                                            estabelecimento: lancamento.descricao,
                                            data: formatarData(
                                                lancamento.data,
                                                mesReferencia: relatorioSalvo?.mesReferencia
                                                    ?? viewModel.relatorioTemporario?.mesReferencia,
                                                anoReferencia: relatorioSalvo?.anoReferencia
                                                    ?? viewModel.relatorioTemporario?.anoReferencia
                                            )
                                        )
                                    },
                                    percentual: dadoCategoria?.percentual,
                                    expandido: categoriaSelecionada == categoria,
                                    onSelecionar: {
                                        withAnimation(.easeInOut(duration: 0.25)) {
                                            categoriaSelecionada =
                                                categoriaSelecionada == categoria ? nil : categoria
                                        }
                                    }
                                )
                            }
                            
                            // MARK: - Encargos financeiros
                            
                            if categoriaSelecionada == nil {
                                CardEncargosRelatorio(
                                    encargos: relatorioViewModel.encargos,
                                    totalCentavos: relatorioViewModel.totalEncargosCentavos
                                )
                            }
                        }
                    }
                    .padding(.horizontal, 20)
                    .padding(.top, 24)
                    .padding(.bottom, 24)
                }
                
                // MARK: - Salvamento
                if relatorioSalvo == nil {
                    BotaoPrincipal(titulo: "Salvar relatório") {
                        
                        do {
                            
                            guard viewModel.etapa == .previa,
                                  viewModel.relatorioTemporario != nil else {
                                
                                erroSalvamento = "Não existe um relatório pronto para salvar."
                                return
                            }
                            
                            try viewModel.concluirRelatorio(
                                contexto: contexto
                            )
                            
                            onSalvar()
                            
                        } catch {
                            
                            erroSalvamento = error.localizedDescription
                        }
                    }
                    .padding(.horizontal, 40)
                    .padding(.top, 12)
                    .padding(.bottom, 15)
                }
            }
        }
        .toolbar(.hidden, for: .navigationBar)
        .deslizarParaVoltar()

        // MARK: - Carregamento dos dados
        .onAppear {

            if let relatorioSalvo {

                // Converte os lançamentos persistidos para o modelo
                // utilizado na apresentação das despesas.
                let lancamentos = relatorioSalvo.lancamentos.map { item in

                    LancamentoTemporario(
                        data: item.data,
                        descricao: item.descricao,
                        valorCentavos: item.valorCentavos,
                        tipo: item.tipo,
                        categoria: item.categoria,
                        nomeArquivoOrigem: item.nomeArquivoOrigem
                    )
                }

                relatorioViewModel.carregarLancamentos(lancamentos)

            } else if let relatorio = viewModel.relatorioTemporario {

                // Mantém o fluxo original da prévia.
                relatorioViewModel.carregarLancamentos(
                    relatorio.lancamentos
                )
            }
        }


        // MARK: - Tratamento de erros

        .alert(
            "Erro ao salvar relatório",
            isPresented: Binding(
                get: {
                    erroSalvamento != nil
                },
                set: { apresentado in
                    if !apresentado {
                        erroSalvamento = nil
                    }
                }
            )
        ) {

            Button("OK", role: .cancel) {
                erroSalvamento = nil
            }

        } message: {

            Text(erroSalvamento ?? "")
        }
        .alert(
            "Excluir relatório?",
            isPresented: $mostrarConfirmacaoExclusao
        ) {
            Button("Cancelar", role: .cancel) {}

            Button("Excluir", role: .destructive) {
                onExcluir()
            }

        } message: {
            Text(
                "Esta ação excluirá permanentemente o relatório e suas faturas. Não será possível desfazê-la."
            )
        }
    }
    
    // MARK: - Identificação do banco

    private func nomeBanco(para nomeArquivo: String) -> String {

        if let relatorioSalvo,
           let fatura = relatorioSalvo.faturasPDF.first(where: {
               $0.nomeArquivo == nomeArquivo
           }) {
            return fatura.banco
        }

        if let fatura = viewModel.faturas.first(where: {
            $0.nomeArquivo == nomeArquivo
        }) {
            return fatura.banco
        }

        return "Não identificado"
    }

    // MARK: - Formatação

    private func formatarValor(_ valorCentavos: Int) -> String {

        (Double(valorCentavos) / 100)
            .formatted(
                .currency(code: "BRL")
                    .locale(Locale(identifier: "pt_BR"))
            )
    }
    
    /// Formata a data do lançamento para o padrão dd/MM/yyyy.
    ///
    /// Utiliza o ano de referência do relatório e considera
    /// lançamentos do ano anterior em faturas de janeiro.
    private func formatarData(
        _ data: String,
        mesReferencia: Int?,
        anoReferencia: Int?
    ) -> String {

        let partes = data.split(separator: "/")

        // Mantém datas que já possuem o ano.
        guard partes.count == 2,
              let mes = Int(partes[1]),
              let anoReferencia,
              (1...12).contains(mes) else {
            return data
        }

        var ano = anoReferencia

        // Uma fatura de janeiro pode conter compras
        // realizadas em dezembro do ano anterior.
        if let mesReferencia,
           mes > mesReferencia {
            ano -= 1
        }

        return "\(data)/\(ano)"
    }

}

#Preview {

    NavigationStack {

        RelatorioDespesasView(
            viewModel: ImportacaoViewModel(),
            relatorioViewModel: RelatorioViewModel()
        )
    }
}
