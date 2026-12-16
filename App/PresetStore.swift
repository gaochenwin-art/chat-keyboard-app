import Foundation

/// 自定义记忆预设，UserDefaults 持久化（单 App，无 App Group 依赖）
final class PresetStore: ObservableObject {
    @Published var presets: [VibePreset] = [] { didSet { save() } }
    private let key = "vibelab.customPresets"

    init() {
        if let data = UserDefaults.standard.data(forKey: key),
           let list = try? JSONDecoder().decode([VibePreset].self, from: data) {
            presets = list
        }
    }

    func add(_ preset: VibePreset) { presets.append(preset) }
    func remove(_ preset: VibePreset) { presets.removeAll { $0.id == preset.id } }

    private func save() {
        if let data = try? JSONEncoder().encode(presets) {
            UserDefaults.standard.set(data, forKey: key)
        }
    }
}
