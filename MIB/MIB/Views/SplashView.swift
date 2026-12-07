//
//  SplashView.swift
//  MIB
//
//  Created by Mariana Fracaroli Lopes on 07/12/26.
//

import SwiftUI
import AVFoundation
import Combine

struct SplashView: View {

    @Environment(\.colorScheme) private var colorScheme

    @State private var player: AVPlayer?
    @State private var terminou = false

    var body: some View {

        Group {
            if terminou {
                ContentView()
            } else if let player {
                SplashVideoPlayer(player: player)
                    .ignoresSafeArea()
            } else {
                Color(colorScheme == .dark ? "primaria" : "importarPDF")
                    .ignoresSafeArea()
            }
        }
        .onAppear {
            iniciarSplash()
        }
        .onReceive(NotificationCenter.default.publisher(for: .AVPlayerItemDidPlayToEndTime)) {
            notification in

            guard
                let item = notification.object as? AVPlayerItem, item === player?.currentItem
            else {
                return
            }

            player?.pause()
            terminou = true
        }
    }

    private func iniciarSplash() {

        let nomeVideo = colorScheme == .dark
            ? "SplashMIBEscuro"
            : "SplashMIBClaro"

        guard let url = Bundle.main.url(forResource: nomeVideo, withExtension: "mp4")
            else {
            terminou = true
            return
        }

        let item = AVPlayerItem(url: url)
        let novoPlayer = AVPlayer(playerItem: item)

        novoPlayer.isMuted = true
        novoPlayer.actionAtItemEnd = .pause

        player = novoPlayer
        novoPlayer.play()
    }
}

private struct SplashVideoPlayer: UIViewRepresentable {

    let player: AVPlayer

    func makeUIView(context: Context) -> PlayerView {

        let view = PlayerView()
        view.playerLayer.player = player
        view.playerLayer.videoGravity = .resizeAspect

        return view
    }

    func updateUIView(_ uiView: PlayerView, context: Context) {
        uiView.playerLayer.player = player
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

