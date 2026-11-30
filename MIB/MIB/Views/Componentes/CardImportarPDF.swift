//
//  CardImportarPDF.swift
//  MIB
//
//  Created by Mariana Fracaroli Lopes on 27/11/26.
//

import SwiftUI

struct CardImportarPDF: View {

    var body: some View {

        HStack(spacing: 12) {

            Image(systemName: "square.and.arrow.down")
                .font(.system(size: 22, weight: .medium))

            Text("Importar novo PDF")
                .font(.system(size: 20, weight: .medium))
                .fontWeight(.semibold)
        }
        .foregroundStyle(Color("importarPDF"))
        .frame(maxWidth: .infinity)
        .frame(height: 90)
        .background(Color.clear)
        .overlay {
            RoundedRectangle(cornerRadius: 15)
                .stroke(Color("importarPDF"), style: StrokeStyle(lineWidth: 1.2, dash: [5, 5]))
        }
    }
}

#Preview {
    VStack(spacing: 30) {
        CardImportarPDF()
    }
    .padding()
}
