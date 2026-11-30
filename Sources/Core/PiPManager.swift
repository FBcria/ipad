import AVKit
import AVFoundation
import UIKit

/// Overlay real por cima de outros apps usando PiP com sample buffer.
final class PiPManager: NSObject, AVPictureInPictureControllerDelegate,
                        AVPictureInPictureSampleBufferPlaybackDelegate {

    static let shared = PiPManager()

    private let layer = AVSampleBufferDisplayLayer()
    private var controller: AVPictureInPictureController?
    private var renderer: OverlayRenderer?
    private var display: CADisplayLink?
    private var session: AVAudioSession?

    var onStart: (() -> Void)?
    var onStop: (() -> Void)?

    private override init() {
        super.init()
        layer.videoGravity = .resizeAspect
    }

    var isActive: Bool { controller?.isPictureInPictureActive ?? false }

    func prepare(in host: UIView) {
        guard controller == nil else { return }
        layer.frame = host.bounds
        host.layer.addSublayer(layer)

        let source = AVPictureInPictureController.ContentSource(
            sampleBufferDisplayLayer: layer, playbackDelegate: self)
        let c = AVPictureInPictureController(contentSource: source)
        c.delegate = self
        c.requiresLinearPlayback = true
        c.canStartPictureInPictureAutomaticallyFromInline = true
        controller = c

        // Sessão de áudio silenciosa: mantém o app vivo e o PiP elegível.
        let s = AVAudioSession.sharedInstance()
        try? s.setCategory(.playback, mode: .moviePlayback,
                           options: [.mixWithOthers, .allowBluetoothA2DP])
        try? s.setActive(true)
        session = s
    }

    func start() {
        guard let c = controller, !c.isPictureInPictureActive else { return }
        renderer = OverlayRenderer()
        let link = CADisplayLink(target: self, selector: #selector(pump))
        link.preferredFrameRateRange = CAFrameRateRange(minimum: 30, maximum: 60, preferred: 60)
        link.add(to: .main, forMode: .common)
        display = link
        c.startPictureInPicture()
    }

    func stop() {
        controller?.stopPictureInPicture()
    }

    @objc private func pump() {
        guard let renderer, let sb = renderer.render() else { return }
        if layer.status == .failed { layer.flush() }
        layer.enqueue(sb)
    }

    // MARK: - Delegate

    func pictureInPictureControllerDidStartPictureInPicture(_ c: AVPictureInPictureController) {
        onStart?()
    }

    func pictureInPictureControllerDidStopPictureInPicture(_ c: AVPictureInPictureController) {
        display?.invalidate(); display = nil; renderer = nil
        onStop?()
    }

    func pictureInPictureController(_ c: AVPictureInPictureController,
                                    failedToStartPictureInPictureWithError error: Error) {
        onStop?()
    }

    func pictureInPictureControllerTimeRangeForPlayback(
        _ c: AVPictureInPictureController) -> CMTimeRange {
        CMTimeRange(start: .negativeInfinity, duration: .positiveInfinity)
    }

    func pictureInPictureControllerIsPlaybackPaused(
        _ c: AVPictureInPictureController) -> Bool { false }

    func pictureInPictureController(_ c: AVPictureInPictureController, setPlaying playing: Bool) {}

    func pictureInPictureController(_ c: AVPictureInPictureController,
                                    skipByInterval interval: CMTime,
                                    completion: @escaping () -> Void) { completion() }
}
