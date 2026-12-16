import CoreHaptics
import Foundation

/// Core Haptics 引擎：按频率排 transient 事件循环播放；
/// 波浪模式用 continuous 事件 + intensity parameter curve；
/// 参数变化时重建 pattern（简单可靠，真机上无感延迟）。
final class HapticsEngine {
    private var engine: CHHapticEngine?
    private var player: CHHapticAdvancedPatternPlayer?
    private(set) var isPlaying = false
    /// 期望持续振动（后台被系统停掉后据此恢复续震）
    private(set) var desiredPlaying = false
    private var lastParams: (frequency: Double, intensity: Double, sharpness: Double, mode: VibeMode)?
    let supportsHaptics = CHHapticEngine.capabilitiesForHardware().supportsHaptics

    func prepare() {
        guard supportsHaptics, engine == nil else { return }
        do {
            let e = try CHHapticEngine()
            e.playsHapticsOnly = true
            e.resetHandler = { [weak self] in self?.recover() }
            e.stoppedHandler = { [weak self] _ in self?.recover() }
            try e.start()
            engine = e
        } catch {
            engine = nil
        }
    }

    func play(frequency: Double, intensity: Double, sharpness: Double, mode: VibeMode) {
        desiredPlaying = true
        lastParams = (frequency, intensity, sharpness, mode)
        prepare()
        guard let engine else { return }
        stopPlayer()
        do {
            let pattern = try makePattern(frequency: frequency, intensity: intensity,
                                          sharpness: sharpness, mode: mode)
            let p = try engine.makeAdvancedPlayer(with: pattern)
            p.loopEnabled = true
            p.loopEnd = patternDuration(frequency: frequency, mode: mode)
            try p.start(atTime: CHHapticTimeImmediate)
            player = p
            isPlaying = true
        } catch {
            isPlaying = false
        }
    }

    /// 播放中改参数：直接重建 pattern 续播
    func update(frequency: Double, intensity: Double, sharpness: Double, mode: VibeMode) {
        guard isPlaying else { return }
        play(frequency: frequency, intensity: intensity, sharpness: sharpness, mode: mode)
    }

    func stop() {
        desiredPlaying = false
        stopPlayer()
        isPlaying = false
    }

    /// 引擎被系统停止/重置后，若仍期望振动则重启续震
    private func recover() {
        guard desiredPlaying, let p = lastParams else { isPlaying = false; return }
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) { [weak self] in
            guard let self, self.desiredPlaying else { return }
            try? self.engine?.start()
            self.play(frequency: p.frequency, intensity: p.intensity, sharpness: p.sharpness, mode: p.mode)
        }
    }

    private func stopPlayer() {
        try? player?.stop(atTime: CHHapticTimeImmediate)
        player = nil
    }

    private func patternDuration(frequency: Double, mode: VibeMode) -> TimeInterval {
        switch mode {
        case .heartbeat: return 1.0
        case .wave: return 4.0
        case .continuous: return 2.0
        case .pulse: return 2.0
        }
    }

    private func makePattern(frequency: Double, intensity: Double,
                             sharpness: Double, mode: VibeMode) throws -> CHHapticPattern {
        let inten = Float(min(max(intensity / 100, 0), 1))
        let sharp = Float(min(max(sharpness, 0), 1))
        func params(_ i: Float, _ s: Float) -> [CHHapticEventParameter] {
            [CHHapticEventParameter(parameterID: .hapticIntensity, value: i),
             CHHapticEventParameter(parameterID: .hapticSharpness, value: s)]
        }
        var events: [CHHapticEvent] = []
        var curves: [CHHapticParameterCurve] = []

        if frequency > 50 {
            // 超高频：transient 排不下，自动切持续振动；
            // 频率越高强度映射越强、锐度越拉满，逼近手机极限手感
            let t = min(max((frequency - 50) / 120, 0), 1)  // 50→0, 170→1
            let mappedIntensity = min(1, inten * Float(0.7 + 0.3 * t) + Float(0.15 * t))
            let mappedSharpness = min(1, sharp + Float(0.4 * t))
            events.append(CHHapticEvent(eventType: .hapticContinuous,
                                        parameters: params(mappedIntensity, mappedSharpness),
                                        relativeTime: 0, duration: 2.0))
            return try CHHapticPattern(events: events, parameterCurves: curves)
        }
        switch mode {
        case .pulse:
            // 2 秒内按频率均匀排 transient，循环播放
            let count = max(1, Int((frequency * 2).rounded()))
            for i in 0..<count {
                let t = Double(i) / frequency
                events.append(CHHapticEvent(eventType: .hapticTransient,
                                            parameters: params(inten, sharp),
                                            relativeTime: t))
            }
        case .heartbeat:
            // 咚-咚 …… 每秒一组双响
            events.append(CHHapticEvent(eventType: .hapticTransient,
                                        parameters: params(inten, sharp), relativeTime: 0))
            events.append(CHHapticEvent(eventType: .hapticTransient,
                                        parameters: params(inten * 0.7, sharp), relativeTime: 0.18))
        case .continuous:
            events.append(CHHapticEvent(eventType: .hapticContinuous,
                                        parameters: params(inten, sharp),
                                        relativeTime: 0, duration: 2.0))
        case .wave:
            // 4 秒持续震，强度按正弦起伏
            events.append(CHHapticEvent(eventType: .hapticContinuous,
                                        parameters: params(inten, sharp),
                                        relativeTime: 0, duration: 4.0))
            var points: [CHHapticParameterCurve.ControlPoint] = []
            let steps = 16
            for i in 0...steps {
                let t = Double(i) / Double(steps) * 4.0
                let v = 0.15 + 0.85 * (0.5 + 0.5 * sin(Double(i) / Double(steps) * 2 * .pi - .pi / 2))
                points.append(.init(relativeTime: t, value: Float(v)))
            }
            curves.append(CHHapticParameterCurve(parameterID: .hapticIntensityControl,
                                                 controlPoints: points, relativeTime: 0))
        }
        return try CHHapticPattern(events: events, parameterCurves: curves)
    }
}
