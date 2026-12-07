import SwiftUI
import SwiftData

@main
struct MyApp: App {

    var body: some Scene {
        WindowGroup {
            SplashView()
        }
        .modelContainer(for: [
            Relatorio.self,
            Lancamento.self,
            FaturaPDF.self
        ])
    }
}
