//
//  CarregamentoView.swift
//  MIB
//

import SwiftUI
import AVFoundation

struct CarregamentoView: View {

    @Environment(\.colorScheme) private var colorScheme

    private var nomeVideo: String {
        colorScheme == .dark
            ? "CarregamentoMIBEscuro"
            : "CarregamentoMIBClaro"
    }

    var body: some View {
        VideoLoopView(nomeVideo: nomeVideo)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .background(colorScheme == .dark ? .black : .white)
            .ignoresSafeArea()
    }
}

private struct VideoLoopView: UIViewRepresentable {

    let nomeVideo: String

    func makeUIView(context: Context) -> PlayerView {
        let view = PlayerView()
        view.playerLayer.videoGravity = .resizeAspectFill
        context.coordinator.tocarVideo(nomeVideo, na: view.playerLayer)
        return view
    }

    func updateUIView(_ uiView: PlayerView, context: Context) {
        if context.coordinator.nomeVideoAtual != nomeVideo {
            context.coordinator.tocarVideo(nomeVideo, na: uiView.playerLayer)
        }
    }

    static func dismantleUIView(
        _ uiView: PlayerView,
        coordinator: Coordinator
    ) {
        coordinator.player?.pause()
        coordinator.looper?.disableLooping()
        uiView.playerLayer.player = nil
    }

    func makeCoordinator() -> Coordinator {
        Coordinator()
    }

    final class Coordinator {

        var player: AVQueuePlayer?
        var looper: AVPlayerLooper?
        var nomeVideoAtual: String?

        func tocarVideo(_ nome: String, na playerLayer: AVPlayerLayer) {
            guard let url = Bundle.main.url(
                forResource: nome,
                withExtension: "mp4"
            ) else {
                print("Vídeo não encontrado no app: \(nome).mp4")
                return
            }

            player?.pause()
            looper?.disableLooping()

            let novoPlayer = AVQueuePlayer()
            novoPlayer.isMuted = true

            let novoLooper = AVPlayerLooper(
                player: novoPlayer,
                templateItem: AVPlayerItem(url: url)
            )

            player = novoPlayer
            looper = novoLooper
            nomeVideoAtual = nome
            playerLayer.player = novoPlayer
            novoPlayer.play()
        }
    }
}

private final class PlayerView: UIView {

    override class var layerClass: AnyClass {
        AVPlayerLayer.self
    }

    var playerLayer: AVPlayerLayer {
        layer as! AVPlayerLayer
    }
}

#Preview {
    CarregamentoView()
}
