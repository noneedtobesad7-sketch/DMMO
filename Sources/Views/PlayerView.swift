import AVFoundation
import AVKit
import Combine
import Foundation
import SwiftUI
import UIKit

/// 仅用于演示控件的播放器，固定播放 Apple 公共示例 HLS 流。
final class SamplePlayerModel: ObservableObject {
    let player: AVPlayer

    @Published var currentTime: Double = 0
    @Published var duration: Double = 0
    @Published var isPlaying = false

    private var timeObserver: Any?
    private var cancellables = Set<AnyCancellable>()

    init(url: URL) {
        player = AVPlayer(url: url)
    }

    func start() {
        guard let item = player.currentItem else { return }

        item.publisher(for: \.status)
            .receive(on: DispatchQueue.main)
            .sink { [weak self] status in
                guard let self = self, status == .readyToPlay else { return }
                let seconds = item.duration.seconds
                if seconds.isFinite && seconds > 0 {
                    self.duration = seconds
                }
            }
            .store(in: &cancellables)

        timeObserver = player.addPeriodicTimeObserver(
            forInterval: CMTime(seconds: 0.5, preferredTimescale: 600),
            queue: .main
        ) { [weak self] time in
            let seconds = time.seconds
            if seconds.isFinite {
                self?.currentTime = max(0, seconds)
            }
        }

        player.play()
        isPlaying = true
    }

    func stop() {
        player.pause()
        isPlaying = false

        if let observer = timeObserver {
            player.removeTimeObserver(observer)
            timeObserver = nil
        }

        cancellables.removeAll()
    }

    func togglePlayback() {
        if isPlaying {
            player.pause()
        } else {
            if duration > 0 && currentTime >= duration - 0.2 {
                player.seek(to: .zero)
                currentTime = 0
            }
            player.play()
        }
        isPlaying.toggle()
    }

    func seek(to time: Double) {
        let newValue = min(max(time, 0), max(duration, 0))
        currentTime = newValue
        player.seek(to: CMTime(seconds: newValue, preferredTimescale: 600))
    }

    func seek(by delta: Double) {
        seek(to: currentTime + delta)
    }
}

final class PlayerContainerView: UIView {
    override class var layerClass: AnyClass {
        AVPlayerLayer.self
    }

    var playerLayer: AVPlayerLayer {
        layer as! AVPlayerLayer
    }
}

struct PlayerLayerView: UIViewRepresentable {
    let player: AVPlayer

    func makeUIView(context: Context) -> PlayerContainerView {
        let view = PlayerContainerView()
        view.backgroundColor = .black
        view.playerLayer.player = player
        view.playerLayer.videoGravity = .resizeAspect
        return view
    }

    func updateUIView(_ uiView: PlayerContainerView, context: Context) {
        uiView.playerLayer.player = player
    }
}

struct PlayerView: View {
    let selection: PlaybackSelection

    @Environment(\.dismiss) private var dismiss
    @StateObject private var model: SamplePlayerModel

    init(selection: PlaybackSelection) {
        self.selection = selection
        let url = URL(
            string: "https://devstreaming-cdn.apple.com/videos/streaming/examples/bipbop_16x9/bipbop_16x9_variant.m3u8"
        )!
        _model = StateObject(wrappedValue: SamplePlayerModel(url: url))
    }

    var body: some View {
        ZStack {
            Color.black
                .ignoresSafeArea()

            PlayerLayerView(player: model.player)
                .ignoresSafeArea()

            VStack(spacing: 0) {
                topBar

                Spacer()

                controls
            }
            .padding(.bottom, 16)
        }
        .persistentSystemOverlays(.hidden)
        .preferredColorScheme(.dark)
        .onAppear {
            model.start()
        }
        .onDisappear {
            model.stop()
        }
    }

    private var topBar: some View {
        HStack(spacing: 12) {
            Button {
                dismiss()
            } label: {
                Image(systemName: "arrow.left")
                    .font(.system(size: 20, weight: .semibold))
                    .foregroundStyle(.white)
            }
            .buttonStyle(.plain)
            .accessibilityLabel(L10n.t("返回"))

            Spacer(minLength: 4)

            VStack(spacing: 2) {
                Text(selection.item.title)
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundStyle(.white)
                    .lineLimit(1)

                Text(L10n.t("原型 · 示例视频"))
                    .font(.system(size: 10, weight: .medium))
                    .foregroundStyle(.white.opacity(0.65))
            }

            Spacer(minLength: 4)

            Button {
                // 占位：后续版本加入投屏。
            } label: {
                Image(systemName: "airplayvideo")
                    .font(.system(size: 20, weight: .semibold))
                    .foregroundStyle(.white)
            }
            .buttonStyle(.plain)
            .accessibilityLabel(L10n.t("投屏（尚不可用）"))
        }
        .padding(.horizontal, 16)
        .padding(.top, 8)
    }

    private var controls: some View {
        VStack(spacing: 12) {
            HStack(spacing: 10) {
                Text(formatTime(model.currentTime))
                    .font(.system(size: 12, weight: .medium))
                    .foregroundStyle(.white)
                    .monospacedDigit()

                Slider(
                    value: Binding(
                        get: { model.currentTime },
                        set: { model.seek(to: $0) }
                    ),
                    in: 0...max(model.duration, 1)
                )
                .tint(.white)
                .accessibilityLabel(L10n.t("播放进度"))

                Text(formatTime(model.duration))
                    .font(.system(size: 12, weight: .medium))
                    .foregroundStyle(.white)
                    .monospacedDigit()
            }
            .padding(.horizontal, 16)

            HStack(spacing: 0) {
                Button {
                    model.seek(by: -10)
                } label: {
                    Image(systemName: "gobackward.10")
                        .font(.system(size: 22))
                        .foregroundStyle(.white)
                }
                .buttonStyle(.plain)
                .accessibilityLabel(L10n.t("后退 10 秒"))

                Spacer()

                Button {
                    model.togglePlayback()
                } label: {
                    Image(systemName: model.isPlaying ? "pause.fill" : "play.fill")
                        .font(.system(size: 30))
                        .foregroundStyle(.white)
                }
                .buttonStyle(.plain)
                .accessibilityLabel(model.isPlaying ? L10n.t("暂停") : L10n.t("播放"))

                Spacer()

                Button {
                    model.seek(by: 10)
                } label: {
                    Image(systemName: "goforward.10")
                        .font(.system(size: 22))
                        .foregroundStyle(.white)
                }
                .buttonStyle(.plain)
                .accessibilityLabel(L10n.t("快进 10 秒"))

                Spacer()

                Button {
                    // 占位：后续版本加入播放器设置。
                } label: {
                    Image(systemName: "gearshape.fill")
                        .font(.system(size: 22))
                        .foregroundStyle(.white)
                }
                .buttonStyle(.plain)
                .accessibilityLabel(L10n.t("播放器设置（尚不可用）"))
            }
            .padding(.horizontal, 24)
        }
    }

    private func formatTime(_ value: Double) -> String {
        guard value.isFinite && value >= 0 else { return "00:00" }
        let total = Int(value)
        let minutes = total / 60
        let seconds = total % 60
        return String(format: "%02d:%02d", minutes, seconds)
    }
}
