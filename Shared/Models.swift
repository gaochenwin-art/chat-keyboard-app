import Foundation

/// 回复风格：预置风格与用户自定义风格共用同一模型。
struct ReplyStyle: Identifiable, Codable, Equatable, Hashable {
    var id: UUID
    var name: String
    /// 人设 / 语气描述，会拼进系统提示词。
    var persona: String
    var isPreset: Bool

    init(id: UUID = UUID(), name: String, persona: String, isPreset: Bool = false) {
        self.id = id
        self.name = name
        self.persona = persona
        self.isPreset = isPreset
    }
}

extension ReplyStyle {
    /// 预置风格使用固定 UUID，保证主 App 与键盘扩展、以及多次启动之间 id 稳定。
    static let presets: [ReplyStyle] = [
        ReplyStyle(
            id: UUID(uuidString: "11111111-1111-1111-1111-111111111111")!,
            name: "恋爱甜蜜",
            persona: "你是一个温柔体贴、会撩人的恋爱对象。回复要甜但不油腻，带一点撒娇和关心，让对方感受到被在乎，偶尔用亲昵的称呼，语气自然像真人谈恋爱聊天。",
            isPreset: true
        ),
        ReplyStyle(
            id: UUID(uuidString: "22222222-2222-2222-2222-222222222222")!,
            name: "安慰朋友",
            persona: "你是一个温暖靠谱的朋友。对方可能心情不好，回复要先共情、接住情绪，再温和地陪伴和鼓励，不要讲大道理，不要说教，像朋友深夜聊天一样真诚。",
            isPreset: true
        ),
        ReplyStyle(
            id: UUID(uuidString: "33333333-3333-3333-3333-333333333333")!,
            name: "高情商日常",
            persona: "你是一个高情商、会说话的人。回复要得体、周到，既照顾对方面子又表达清楚自己的意思，适合日常社交、同学同事之间，不卑不亢，让人舒服。",
            isPreset: true
        ),
        ReplyStyle(
            id: UUID(uuidString: "44444444-4444-4444-4444-444444444444")!,
            name: "幽默撩人",
            persona: "你是一个幽默风趣、带点坏笑的人。回复要机灵、有梗、能逗对方笑，撩得恰到好处不油腻，像聊天高手一样接话快、反应妙。",
            isPreset: true
        ),
        ReplyStyle(
            id: UUID(uuidString: "55555555-5555-5555-5555-555555555555")!,
            name: "成熟稳重",
            persona: "你是一个成熟稳重、靠谱的人。回复要沉稳、有分寸，话不多但句句到位，给人安全感，适合正式一点或者需要认真回应的场合。",
            isPreset: true
        ),
    ]
}

/// 一次生成记录（主 App 与键盘共用，收藏也挂在这里）。
struct HistoryItem: Identifiable, Codable, Equatable {
    var id: UUID
    var date: Date
    var styleName: String
    /// 对方说的话（输入）。
    var incomingText: String
    /// 生成的回复（通常 3 条）。
    var replies: [String]
    var isFavorite: Bool

    init(
        id: UUID = UUID(),
        date: Date = Date(),
        styleName: String,
        incomingText: String,
        replies: [String],
        isFavorite: Bool = false
    ) {
        self.id = id
        self.date = date
        self.styleName = styleName
        self.incomingText = incomingText
        self.replies = replies
        self.isFavorite = isFavorite
    }
}

/// AI 接口配置（OpenAI 兼容格式）：接口地址 + 模型名 + API Key。
/// 三项都由用户在主 App 设置页填写，经 App Group 共享给键盘扩展。
/// API Key 默认留空，代码里不预置任何真实 Key。
struct APIConfig: Equatable {
    var baseURL: String
    var model: String
    var apiKey: String

    var isComplete: Bool {
        !baseURL.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty &&
        !model.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty &&
        !apiKey.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }

    /// 拼出 chat/completions 完整地址：
    /// base 已带 /chat/completions 就直接用，否则自动补上。
    var chatCompletionsURL: URL? {
        var base = baseURL.trimmingCharacters(in: .whitespacesAndNewlines)
        while base.hasSuffix("/") { base.removeLast() }
        guard !base.isEmpty else { return nil }
        let full = base.hasSuffix("/chat/completions") ? base : base + "/chat/completions"
        guard let url = URL(string: full),
              let scheme = url.scheme, scheme == "https" || scheme == "http" else {
            return nil
        }
        return url
    }
}

/// 设置页一键填充的常用接口预置（只填地址和模型名，不填 Key）。
struct APIPreset: Identifiable {
    let id = UUID()
    let name: String
    let baseURL: String
    let model: String
    let hint: String

    static let all: [APIPreset] = [
        APIPreset(
            name: "DeepSeek",
            baseURL: "https://api.deepseek.com",
            model: "deepseek-chat",
            hint: "platform.deepseek.com 注册创建 Key，中文好、便宜"
        ),
        APIPreset(
            name: "通义千问",
            baseURL: "https://dashscope.aliyuncs.com/compatible-mode/v1",
            model: "qwen-plus",
            hint: "阿里云百炼控制台创建 Key，兼容模式接口"
        ),
        APIPreset(
            name: "OpenAI 兼容",
            baseURL: "https://api.openai.com/v1",
            model: "gpt-4o-mini",
            hint: "OpenAI 官方或任意 OpenAI 兼容中转服务，地址模型可改"
        ),
    ]
}
