import Foundation
import UIKit
import Combine

/// 键盘面板的状态与逻辑。保持轻量：键盘扩展内存上限约 50MB，
/// 不要在这里加载大图、不要缓存大量数据。
/// 本类所有方法都在主线程调用（键盘控制器回调），网络返回后切回主线程更新 UI。
final class KeyboardViewModel: ObservableObject {
    @Published var clipboardText: String = ""
    @Published var styles: [ReplyStyle] = ReplyStyle.presets
    @Published var selectedStyle: ReplyStyle = ReplyStyle.presets[0]
    @Published var replies: [String] = []
    @Published var isLoading = false
    @Published var errorMessage: String?
    @Published var hasFullAccess = false
    @Published var isConfigured = false
    @Published var needsInputModeSwitchKey = true
    @Published var showConfig = false
    @Published var configBaseURL = SharedStore.defaultBaseURL
    @Published var configModel = SharedStore.defaultModel
    @Published var configAPIKey = ""

    /// 由 KeyboardViewController 注入的系统动作。
    var onInsertText: ((String) -> Void)?
    var onDeleteBackward: (() -> Void)?
    var onNextKeyboard: (() -> Void)?

    private let store = SharedStore.shared
    private let client = AIClient()

    /// 键盘每次弹出时调用：刷新共享数据、完全访问状态和剪贴板。
    /// 剪贴板只能在完全访问开启时读取；读取时机选在键盘出现和用户点刷新时，
    /// 避免频繁读取触发系统的粘贴提示。
    func refresh(fullAccess: Bool, needsSwitchKey: Bool) {
        hasFullAccess = fullAccess
        needsInputModeSwitchKey = needsSwitchKey
        store.reload()
        styles = store.allStyles
        isConfigured = store.isAPIConfigured
        configBaseURL = store.apiBaseURL
        configModel = store.apiModel
        configAPIKey = store.apiKey
        if !styles.contains(where: { $0.id == selectedStyle.id }) {
            selectedStyle = store.defaultStyle
        }
        readClipboard()
    }

    func readClipboard() {
        guard hasFullAccess else {
            clipboardText = ""
            return
        }
        let text = UIPasteboard.general.string?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        // 剪贴板没变化就不动，避免把已生成的回复刷掉。
        if text != clipboardText {
            clipboardText = text
            replies = []
            errorMessage = nil
        }
    }

    func generate() {
        guard !isLoading else { return }
        guard hasFullAccess else {
            errorMessage = "请先开启完全访问：设置 → 通用 → 键盘 → 回复键盘 → 允许完全访问。"
            return
        }
        guard isConfigured else {
            errorMessage = "AI 接口还没配置好，请打开「回复键盘」App，在设置里填好地址、模型和 Key。"
            return
        }
        guard !clipboardText.isEmpty else {
            errorMessage = "先长按复制对方说的话，再切到本键盘点生成。"
            return
        }

        isLoading = true
        errorMessage = nil
        let style = selectedStyle
        let incoming = clipboardText
        let config = store.apiConfig

        Task {
            do {
                let result = try await client.generateReplies(
                    config: config,
                    style: style,
                    incomingText: incoming
                )
                await MainActor.run {
                    isLoading = false
                    replies = result
                    store.addHistory(styleName: style.name, incomingText: incoming, replies: result)
                }
            } catch {
                await MainActor.run {
                    isLoading = false
                    errorMessage = error.localizedDescription
                }
            }
        }
    }

    /// 键盘内直接保存接口配置（自签丢 App Group 时的兜底：
    /// 配置存在键盘自己的容器里，不依赖主 App 共享）。
    func saveConfigFromKeyboard() {
        store.saveAPIConfig(baseURL: configBaseURL, model: configModel, apiKey: configAPIKey)
        isConfigured = store.isAPIConfigured
        if isConfigured {
            showConfig = false
            errorMessage = nil
        } else {
            errorMessage = "地址、模型和 Key 都要填好，Key 不能是空的。"
        }
    }

    /// 把剪贴板里的内容粘贴为 API Key（方便先在别处复制好 Key）。
    func pasteKeyFromClipboard() {
        if let text = UIPasteboard.general.string?.trimmingCharacters(in: .whitespacesAndNewlines), !text.isEmpty {
            configAPIKey = text
        }
    }

    func insert(_ reply: String) {
        onInsertText?(reply)
    }

    func deleteBackward() {
        onDeleteBackward?()
    }

    func nextKeyboard() {
        onNextKeyboard?()
    }
}
