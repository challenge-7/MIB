//
//  GraficoCategorias.swift
//  MIB
//
//  Created by Vitor Silva Souza on 21/12/26.
//

import SwiftUI
import Charts

struct GraficoCategorias: View {
    
    let dados: [DadoGraficoCategoria]
    var categoriaSelecionada: DadoGraficoCategoria? = nil
    
    var innerRadiusRatio: Double = 0.618
    var angularInset: Double = 2.0
    var cornerRadius: Double = 6.0
    
    private static let ordemCategorias: [String] = [
        "Alimentação", "Compras", "Estornos", "Lazer",
        "Moradia", "Outros", "Saúde", "Assinaturas", "Transporte"
    ]
    
    private var dadosOrdenados: [DadoGraficoCategoria] {
        dados.sorted { a, b in
            let iA = Self.ordemCategorias.firstIndex(of: a.categoria) ?? Self.ordemCategorias.count
            
            let iB = Self.ordemCategorias.firstIndex(of: b.categoria) ?? Self.ordemCategorias.count
            return iA < iB
        }
    }
    
    var body: some View {
        Chart(dadosOrdenados) { item in
            SectorMark(
                angle: .value("Valor", item.valorReais),
                innerRadius: .ratio(innerRadiusRatio),
                angularInset: angularInset
            )
            .cornerRadius(cornerRadius)
            .foregroundStyle(IconeCategoria.cor(para: item.categoria))
            .opacity(
                categoriaSelecionada == nil || categoriaSelecionada?.categoria == item.categoria
                ? 1.0 : 0.35
            )
        }
        .chartLegend(.hidden)
        .animation(.easeInOut(duration: 0.2), value: categoriaSelecionada)
        
        //centro do grafico
        .overlay {
            GeometryReader { geo in
                let innerDiameter = min(geo.size.width, geo.size.height) * innerRadiusRatio
                
                VStack(spacing: innerDiameter * 0.04) {
                    if let categoriaSelecionada {
                        Image(systemName: categoriaSelecionada.nomeIcone)
                            .font(.system(size: innerDiameter * 0.30, weight: .semibold))
                        
                        Text("\(Int(categoriaSelecionada.percentual.rounded()))%")
                            .font(.soraMedium(size: innerDiameter * 0.16))
                            .lineLimit(1)
                            .minimumScaleFactor(0.5)
                    }
                }
                .foregroundStyle(.titulosSubTitulos)
                .frame(width: innerDiameter * 0.85, height: innerDiameter * 0.85)
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .animation(.easeInOut(duration: 0.2), value: categoriaSelecionada)
            }
        }
        //
        
    }
}

#Preview {
    let exemplos: [(String, Int, Double)] = [
        ("Alimentação", 25000, 25),
        ("Moradia", 20000, 20),
        ("Compras", 14000, 14),
        ("Transporte", 11000, 11),
        ("Saúde", 9000, 9),
        ("Lazer", 7000, 7),
        ("Assinaturas", 6000, 6),
        ("Outros", 5000, 5),
        ("Estornos", 3000, 3)
    ]
    
    GraficoCategorias(
        dados: exemplos.map { categoria, valor, percentual in
            DadoGraficoCategoria(
                categoria: categoria,
                valorCentavos: valor,
                percentual: percentual,
                nomeIcone: IconeCategoria.nome(para: categoria)
            )
        }
    )
    .frame(width: 235, height: 235)
}
