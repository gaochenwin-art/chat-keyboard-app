import AVFoundation
import Foundation

/// 后台保活：循环播放接近无声的极低频音频，让系统把 App 当作正在播放音频而不挂起，
/// 从而振动在切后台/锁屏时有机会继续。停止振动或关开关即停。
final class BackgroundKeepAlive {
    private var audioEngine: AVAudioEngine?
    private var playerNode: AVAudioPlayerNode?
    private(set) var isRunning = false
    /// 外部期望状态：中断结束后据此恢复
    var desiredRunning = false
    private var observer: NSObjectProtocol?

    init() {
        observer = NotificationCenter.default.addObserver(
            forName: AVAudioSession.interruptionNotification, object: nil, queue: .main
        ) { [weak self] note in
            guard let self else { return }
            guard let raw = note.userInfo?[AVAudioSessionInterruptionTypeKey] as? UInt,
                  let type = AVAudioSession.InterruptionType(rawValue: raw) else { return }
            if type == .ended, self.desiredRunning {
                self.start()
            }
        }
    }

    func start() {
        desiredRunning = true
        guard !isRunning else { return }
        do {
            let session = AVAudioSession.sharedInstance()
            try session.setCategory(.playback, mode: .default, options: [.mixWithOthers])
            try session.setActive(true)

            let engine = AVAudioEngine()
            let node = AVAudioPlayerNode()
            engine.attach(node)
            let format = AVAudioFormat(standardFormatWithSampleRate: 44100, channels: 1)!
            engine.connect(node, to: engine.mainMixerNode, format: format)
            engine.mainMixerNode.outputVolume = 0.001

            // 1 秒 20Hz 正弦，振幅极低，接近无声
            let frames = AVAudioFrameCount(44100)
            guard let buffer = AVAudioPCMBuffer(pcmFormat: format, frameCapacity: frames),
                  let channel = buffer.floatChannelData?[0] else { return }
            buffer.frameLength = frames
            for i in 0..<Int(frames) {
                channel[i] = Float(sin(2 * Double.pi * 20 * Double(i) / 44100) * 0.001)
            }
            try engine.start()
            node.scheduleBuffer(buffer, at: nil, options: [.loops], completionHandler: nil)
            node.play()
            audioEngine = engine
            playerNode = node
            isRunning = true
        } catch {
            isRunning = false
        }
    }

    func stop() {
        desiredRunning = false
        playerNode?.stop()
        audioEngine?.stop()
        playerNode = nil
        audioEngine = nil
        isRunning = false
        try? AVAudioSession.sharedInstance().setActive(false, options: [.notifyOthersOnDeactivation])
    }
}
