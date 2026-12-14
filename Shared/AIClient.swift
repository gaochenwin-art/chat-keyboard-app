import Foundation

/// AI 客户端（OpenAI 兼容接口，不绑死任何一家）。
/// 接口地址、模型名、API Key 由用户在主 App 设置页配置，
/// 经 App Group 共享给键盘扩展；代码里不包含任何真实 Key，Key 默认留空。
struct AIClient {

    enum ClientError: LocalizedError {
        case missingAPIKey
        case invalidConfig
        case emptyInput
        case httpError(statusCode: Int, message: String)
        case invalidResponse
        case network(String)

        var errorDescription: String? {
            switch self {
            case .missingAPIKey:
                return "还没填 API Key，请打开「回复键盘」App 在设置里填一下。"
            case .invalidConfig:
                return "接口地址或模型名没填对，请打开「回复键盘」App 检查设置。"
            case .emptyInput:
                return "先复制对方说的话，再点生成。"
            case .httpError(let code, let message):
                if code == 401 {
                    return "API Key 不对（401），请检查设置里的 Key。"
                }
                if code == 402 {
                    return "接口余额不足（402），请充值后再试。"
                }
                if code == 404 {
                    return "接口地址或模型名不对（404），请检查设置里的地址和模型。"
                }
                return "请求失败（\(code)）：\(message)"
            case .invalidResponse:
                return "AI 返回的内容看不懂，再点一次生成试试。"
            case .network(let message):
                return "网络出错：\(message)"
            }
        }
    }

    private struct ChatRequest: Encodable {
        struct Message: Encodable {
            let role: String
            let content: String
        }
        let model: String
        let messages: [Message]
        let temperature: Double
        let maxTokens: Int
        let stream: Bool

        enum CodingKeys: String, CodingKey {
            case model, messages, temperature, stream
            case maxTokens = "max_tokens"
        }
    }

    private struct ChatResponse: Decodable {
        struct Choice: Decodable {
            struct Message: Decodable {
                let content: String
            }
            let message: Message
        }
        let choices: [Choice]
    }

    private struct ErrorResponse: Decodable {
        struct APIError: Decodable {
            let message: String
        }
        let error: APIError
    }

    /// 生成 3 条回复。config 为用户配置的接口地址 + 模型名 + API Key。
    func generateReplies(config: APIConfig, style: ReplyStyle, incomingText: String) async throws -> [String] {
        let key = config.apiKey.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !key.isEmpty else { throw ClientError.missingAPIKey }
        let model = config.model.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !model.isEmpty, let endpoint = config.chatCompletionsURL else {
            throw ClientError.invalidConfig
        }
        let text = incomingText.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !text.isEmpty else { throw ClientError.emptyInput }

        let body = ChatRequest(
            model: model,
            messages: [
                .init(role: "system", content: PromptBuilder.systemPrompt(for: style)),
                .init(role: "user", content: PromptBuilder.userPrompt(incomingText: text)),
            ],
            temperature: 0.9,
            maxTokens: 600,
            stream: false
        )

        var request = URLRequest(url: endpoint)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.setValue("Bearer \(key)", forHTTPHeaderField: "Authorization")
        request.httpBody = try JSONEncoder().encode(body)
        request.timeoutInterval = 30

        let data: Data
        let response: URLResponse
        do {
            (data, response) = try await URLSession.shared.data(for: request)
        } catch {
            throw ClientError.network(error.localizedDescription)
        }

        guard let http = response as? HTTPURLResponse else {
            throw ClientError.invalidResponse
        }
        guard http.statusCode == 200 else {
            let message = (try? JSONDecoder().decode(ErrorResponse.self, from: data))?.error.message
                ?? String(data: data, encoding: .utf8)
                ?? "未知错误"
            throw ClientError.httpError(statusCode: http.statusCode, message: message)
        }

        guard let decoded = try? JSONDecoder().decode(ChatResponse.self, from: data),
              let content = decoded.choices.first?.message.content else {
            throw ClientError.invalidResponse
        }

        let replies = PromptBuilder.parseReplies(from: content)
        guard !replies.isEmpty else { throw ClientError.invalidResponse }
        return replies
    }
}
