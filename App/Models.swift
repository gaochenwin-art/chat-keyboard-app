import Foundation

enum VibeMode: String, Codable, CaseIterable {
    case pulse      // 按频率一下一下震
    case heartbeat  // 心跳双响
    case wave       // 强度波浪起伏
    case continuous // 持续强震
}

struct VibePreset: Identifiable, Codable, Equatable {
    var id = UUID()
    var name: String
    var frequency: Double   // 次/秒 1...170
    var intensity: Double   // 0...100
    var sharpness: Double   // 0...1 柔和...清脆
    var mode: VibeMode = .pulse

    var summary: String { "\(Int(frequency))次/秒 · 强度\(Int(intensity))" }
}

extension VibePreset {
    static let builtins: [VibePreset] = [
        VibePreset(name: "轻敲", frequency: 3,  intensity: 35,  sharpness: 0.8,  mode: .pulse),
        VibePreset(name: "心跳", frequency: 1,  intensity: 80,  sharpness: 0.2,  mode: .heartbeat),
        VibePreset(name: "脉冲", frequency: 8,  intensity: 70,  sharpness: 0.75, mode: .pulse),
        VibePreset(name: "强震", frequency: 170, intensity: 100, sharpness: 0.5,  mode: .continuous),
        VibePreset(name: "波浪", frequency: 6,  intensity: 85,  sharpness: 0.3,  mode: .wave),
    ]
}

enum VibeDuration: String, CaseIterable, Identifiable {
    case forever = "一直震"
    case ten = "10秒"
    case thirty = "30秒"
    case minute = "1分钟"
    var id: String { rawValue }
    var seconds: TimeInterval? {
        switch self {
        case .forever: return nil
        case .ten: return 10
        case .thirty: return 30
        case .minute: return 60
        }
    }
}
