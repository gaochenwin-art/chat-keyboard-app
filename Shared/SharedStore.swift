import Foundation
import Combine

/// 主 App 与键盘扩展共享的数据层。
/// 通过 App Group 的 UserDefaults suite 共享：API Key、风格、历史、默认风格。
/// 注意：自签时若签名工具没有保留 App Group 权限，suite 会返回 nil，
/// 这里自动回退到 standard，保证 App 本身能跑（但主 App 与键盘之间不共享）。
final class SharedStore: ObservableObject {
    static let shared = SharedStore()
    static let appGroupID = "group.com.open.chatkeyboard"

    private let defaults: UserDefaults
    /// 是否成功拿到 App Group 共享容器（设置页可提示用户）。
    let isAppGroupAvailable: Bool

    private enum Key {
        static let apiKey = "apiKey"
        static let apiBaseURL = "apiBaseURL"
        static let apiModel = "apiModel"
        static let customStyles = "customStyles"
        static let history = "history"
        static let defaultStyleID = "defaultStyleID"
    }

    /// 默认接口地址与模型（DeepSeek），Key 默认留空由用户自己填。
    static let defaultBaseURL = "https://api.deepseek.com"
    static let defaultModel = "deepseek-chat"

    @Published var apiKey: String = ""
    @Published var apiBaseURL: String = SharedStore.defaultBaseURL
    @Published var apiModel: String = SharedStore.defaultModel
    @Published var customStyles: [ReplyStyle] = []
    @Published var history: [HistoryItem] = []
    @Published var defaultStyleID: UUID?

    private init() {
        // 用共享容器目录是否存在来判断 App Group 权限是否真的保留下来，
        // 比只看 suite 是否为 nil 可靠（自签丢权限时 suite 可能非 nil 但不共享）。
        let containerAvailable = FileManager.default
            .containerURL(forSecurityApplicationGroupIdentifier: SharedStore.appGroupID) != nil
        if containerAvailable, let suite = UserDefaults(suiteName: SharedStore.appGroupID) {
            defaults = suite
            isAppGroupAvailable = true
        } else {
            defaults = .standard
            isAppGroupAvailable = false
        }
        reload()
    }

    /// 全部风格 = 预置 + 自定义。
    var allStyles: [ReplyStyle] {
        ReplyStyle.presets + customStyles
    }

    var defaultStyle: ReplyStyle {
        if let id = defaultStyleID, let found = allStyles.first(where: { $0.id == id }) {
            return found
        }
        return ReplyStyle.presets[0]
    }

    var hasAPIKey: Bool {
        !apiKey.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }

    /// 当前接口配置三件套（地址 + 模型 + Key）。
    var apiConfig: APIConfig {
        APIConfig(baseURL: apiBaseURL, model: apiModel, apiKey: apiKey)
    }

    var isAPIConfigured: Bool {
        apiConfig.isComplete && apiConfig.chatCompletionsURL != nil
    }

    /// 从共享容器重新读取（键盘每次弹出时调用，拿到主 App 最新设置）。
    func reload() {
        apiKey = defaults.string(forKey: Key.apiKey) ?? ""
        apiBaseURL = defaults.string(forKey: Key.apiBaseURL) ?? SharedStore.defaultBaseURL
        apiModel = defaults.string(forKey: Key.apiModel) ?? SharedStore.defaultModel
        customStyles = decode([ReplyStyle].self, forKey: Key.customStyles) ?? []
        history = decode([HistoryItem].self, forKey: Key.history) ?? []
        if let raw = defaults.string(forKey: Key.defaultStyleID) {
            defaultStyleID = UUID(uuidString: raw)
        } else {
            defaultStyleID = nil
        }
    }

    // MARK: - API Key / 默认风格

    func saveAPIKey(_ key: String) {
        apiKey = key.trimmingCharacters(in: .whitespacesAndNewlines)
        defaults.set(apiKey, forKey: Key.apiKey)
    }

    /// 保存接口配置三件套（设置页调用，键盘扩展从共享容器读取）。
    func saveAPIConfig(baseURL: String, model: String, apiKey key: String) {
        apiBaseURL = baseURL.trimmingCharacters(in: .whitespacesAndNewlines)
        apiModel = model.trimmingCharacters(in: .whitespacesAndNewlines)
        apiKey = key.trimmingCharacters(in: .whitespacesAndNewlines)
        defaults.set(apiBaseURL, forKey: Key.apiBaseURL)
        defaults.set(apiModel, forKey: Key.apiModel)
        defaults.set(apiKey, forKey: Key.apiKey)
    }

    func saveDefaultStyle(_ style: ReplyStyle) {
        defaultStyleID = style.id
        defaults.set(style.id.uuidString, forKey: Key.defaultStyleID)
    }

    // MARK: - 自定义风格 CRUD

    func addStyle(name: String, persona: String) {
        let style = ReplyStyle(name: name, persona: persona, isPreset: false)
        customStyles.append(style)
        persistCustomStyles()
    }

    func updateStyle(_ style: ReplyStyle) {
        guard !style.isPreset,
              let index = customStyles.firstIndex(where: { $0.id == style.id }) else { return }
        customStyles[index] = style
        persistCustomStyles()
    }

    func deleteStyle(_ style: ReplyStyle) {
        guard !style.isPreset else { return }
        customStyles.removeAll { $0.id == style.id }
        persistCustomStyles()
    }

    private func persistCustomStyles() {
        encode(customStyles, forKey: Key.customStyles)
    }

    // MARK: - 历史 / 收藏

    func addHistory(styleName: String, incomingText: String, replies: [String]) {
        let item = HistoryItem(styleName: styleName, incomingText: incomingText, replies: replies)
        history.insert(item, at: 0)
        // 只保留最近 200 条，避免共享容器膨胀（键盘扩展内存有限）。
        if history.count > 200 {
            history = Array(history.prefix(200))
        }
        persistHistory()
    }

    func toggleFavorite(_ item: HistoryItem) {
        guard let index = history.firstIndex(where: { $0.id == item.id }) else { return }
        history[index].isFavorite.toggle()
        persistHistory()
    }

    func deleteHistory(_ item: HistoryItem) {
        history.removeAll { $0.id == item.id }
        persistHistory()
    }

    func clearHistory() {
        history = []
        persistHistory()
    }

    private func persistHistory() {
        encode(history, forKey: Key.history)
    }

    // MARK: - 编解码

    private func encode<T: Encodable>(_ value: T, forKey key: String) {
        if let data = try? JSONEncoder().encode(value) {
            defaults.set(data, forKey: key)
        }
    }

    private func decode<T: Decodable>(_ type: T.Type, forKey key: String) -> T? {
        guard let data = defaults.data(forKey: key) else { return nil }
        return try? JSONDecoder().decode(type, from: data)
    }
}
